import Foundation

// Cache reads and writes describe the input. Reasoning is part of output.
struct TokenCounts: Equatable {
  var input = 0, cached = 0, written = 0, output = 0, reasoning = 0, requests = 0
  var active: Int { input - cached + output }
  static func + (a: Self, b: Self) -> Self {
    Self(
      input: a.input + b.input, cached: a.cached + b.cached, written: a.written + b.written,
      output: a.output + b.output, reasoning: a.reasoning + b.reasoning,
      requests: a.requests + b.requests)
  }
}

struct TurnUsage: Equatable {
  var models: [String: TokenCounts] = [:]
  var tokens: TokenCounts { models.values.reduce(TokenCounts(), +) }
  mutating func merge(_ other: TurnUsage) { models.merge(other.models, uniquingKeysWith: +) }
}

private struct UsageEvent: Decodable {
  struct Numbers: Decodable {
    let input_tokens, cached_input_tokens, output_tokens, total_tokens: Int
    let reasoning_output_tokens, cache_write_input_tokens: Int?
    var counts: TokenCounts? {
      let r = reasoning_output_tokens ?? 0
      let w = cache_write_input_tokens ?? 0
      guard input_tokens >= 0, input_tokens <= 1_000_000_000, output_tokens >= 0,
        output_tokens <= 1_000_000_000, cached_input_tokens >= 0,
        cached_input_tokens <= input_tokens,
        w >= 0, w <= input_tokens, r >= 0, r <= output_tokens,
        total_tokens == input_tokens + output_tokens
      else { return nil }
      return TokenCounts(
        input: input_tokens, cached: cached_input_tokens, written: w, output: output_tokens,
        reasoning: r, requests: 1)
    }
  }
  struct Info: Decodable {
    let total_token_usage, last_token_usage: Numbers?
  }
  struct Payload: Decodable {
    let type, turn_id, model: String?
    let info: Info?
  }
  let type: String
  let payload: Payload
}

// Incremental scan of local rollouts. Message rows are skipped before JSON decoding.
// Keep only counters, a model identifier, turn IDs and a read cursor in memory.
struct RolloutCursor {
  var usage: [String: TurnUsage] = [:]
  private var offset: UInt64 = 0
  private var active: String?
  private var model = "Unknown"
  private var cumulative: Int?
  private var previousSize: UInt64?
  private var fileNumber: UInt64?
  private var modified: Date?
  private let decoder = JSONDecoder()

  mutating func consume(_ line: Data) {
    let header = String(decoding: line.prefix(200), as: UTF8.self)
    if header.contains("\"type\":\"task_complete\"") || header.contains("\"type\":\"turn_aborted\"")
    {
      active = nil
      return
    }
    guard
      header.contains("\"type\":\"turn_context\"") || header.contains("\"type\":\"task_started\"")
        || header.contains("\"type\":\"token_count\"")
    else { return }
    guard let event = try? decoder.decode(UsageEvent.self, from: line) else { return }
    let p = event.payload
    if event.type == "turn_context" {
      if let id = p.turn_id { active = id }
      if let name = p.model,
        name.range(of: "^[A-Za-z0-9._:/-]{1,80}$", options: .regularExpression) != nil
      {
        model = name
      }
      return
    }
    guard event.type == "event_msg" else { return }
    if p.type == "task_started" {
      active = p.turn_id
      model = "Unknown"
      return
    }
    guard p.type == "token_count", let info = p.info,
      let total = info.total_token_usage?.total_tokens, total > 0, cumulative != total
    else { return }
    let before = cumulative
    cumulative = total
    guard let id = p.turn_id ?? active, let last = info.last_token_usage,
      let counts = last.counts, last.total_tokens > 0, last.total_tokens <= total
    else { return }
    // A repeated absolute snapshot is not a new request. If a counter resets, use
    // only the explicitly reported increment, never the whole thread total.
    if let before, total > before && total - before < last.total_tokens { return }
    let prior = usage[id]?.models[model] ?? TokenCounts()
    usage[id, default: TurnUsage()].models[model] = prior + counts
  }

  mutating func refresh(_ url: URL) throws -> Bool {
    let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
    guard attributes[.type] as? FileAttributeType == .typeRegular,
      let size = (attributes[.size] as? NSNumber)?.uint64Value
    else { return false }
    let number = (attributes[.systemFileNumber] as? NSNumber)?.uint64Value
    let mtime = attributes[.modificationDate] as? Date
    if previousSize == size && number == fileNumber && mtime == modified { return false }
    if fileNumber != number || size <= (previousSize ?? 0) { self = RolloutCursor() }
    let file = try FileHandle(forReadingFrom: url)
    defer { try? file.close() }
    try file.seek(toOffset: offset)
    var read = offset
    var carry = Data()
    var skipping = false
    let oldTotal = cumulative
    let oldOffset = offset
    while read < size {
      // Bound Foundation temporaries even when indexing a long session for the first time.
      let advanced = try autoreleasepool { () throws -> Bool in
        guard let bytes = try file.read(upToCount: Int(min(256 * 1024, size - read))),
          !bytes.isEmpty
        else { return false }
        var start = 0
        while start < bytes.count {
          let stop = bytes[start...].firstIndex(of: 10) ?? bytes.endIndex
          if !skipping {
            if carry.count + stop - start > 128 * 1024 {
              skipping = true
            } else if carry.isEmpty && stop < bytes.endIndex {
              consume(bytes[start..<stop])
            } else {
              carry.append(bytes[start..<stop])
            }
          }
          if stop < bytes.endIndex {
            if !skipping && !carry.isEmpty { consume(carry) }
            skipping = false
            carry.removeAll(keepingCapacity: true)
            offset = read + UInt64(stop + 1)
          }
          start = stop + 1
        }
        read += UInt64(bytes.count)
        return true
      }
      if !advanced { break }
    }
    previousSize = size
    fileNumber = number
    modified = mtime
    return oldOffset == 0 || oldTotal != cumulative
  }
}

final class UsageReader {
  let root: URL
  private var files: [URL: RolloutCursor] = [:]
  private var paths: [String: URL] = [:]
  private var lastScan = Date.distantPast
  private var threadList = Set<String>()
  private var previous = Workload()
  private var previousDates: [String: Date] = [:], previousRunning = Set<String>()
  private var timezone = TimeZone.current

  init(root: URL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".codex"))
  { self.root = root }
  func read(_ snapshot: Snapshot, now: Date = Date()) -> Workload {
    var changed = false
    if threadList != snapshot.threads || now.timeIntervalSince(lastScan) > 60 {
      paths.removeAll()
      for folder in ["sessions", "archived_sessions"] {
        let base = root.appendingPathComponent(folder)
        guard
          let iter = FileManager.default.enumerator(
            at: base, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
        else { continue }
        for case let url as URL in iter
        where url.pathExtension == "jsonl" && url.lastPathComponent.hasPrefix("rollout-") {
          let id = String(url.deletingPathExtension().lastPathComponent.suffix(36))
          guard snapshot.threads.contains(id),
            url.resolvingSymlinksInPath().path.hasPrefix(base.path + "/")
          else { continue }
          paths[id] = url
        }
      }
      lastScan = now
      threadList = snapshot.threads
      let keep = Set(paths.values)
      for url in files.keys where !keep.contains(url) {
        files.removeValue(forKey: url)
        changed = true
      }
    }
    for url in paths.values {
      do { if try files[url, default: RolloutCursor()].refresh(url) { changed = true } } catch {
        if files.removeValue(forKey: url) != nil { changed = true }
      }
    }
    if !changed && previousDates == snapshot.turnDates && previousRunning == snapshot.running
      && timezone == .current
    {
      return previous
    }
    var byID: [String: TurnUsage] = [:]
    for file in files.values {
      for (id, record) in file.usage where snapshot.turnDates[id] != nil {
        // Forked sessions can carry the same turn. Never add two copies.
        if record.tokens.requests > (byID[id]?.tokens.requests ?? 0) { byID[id] = record }
      }
    }
    previousDates = snapshot.turnDates
    previousRunning = snapshot.running
    timezone = .current
    previous = Workload(snapshot: snapshot, usage: byID)
    return previous
  }
}
