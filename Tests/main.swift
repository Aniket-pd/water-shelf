import Foundation
import SQLite3

let temp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
var db: OpaquePointer?
defer {
  sqlite3_close(db)
  try? FileManager.default.removeItem(at: temp)
}
precondition(sqlite3_open(temp.path, &db) == SQLITE_OK)
func execute(_ q: String) { precondition(sqlite3_exec(db, q, nil, nil, nil) == SQLITE_OK) }
let now = Date(timeIntervalSince1970: 1_800_000_000)
let time = Int(now.timeIntervalSince1970)
let midnight = Int(Calendar.current.startOfDay(for: now).timeIntervalSince1970)
execute(
  """
  CREATE TABLE thread_turns(turn_id TEXT,root_turn_id TEXT,first_user_item_id TEXT,started_at INTEGER,completed_at INTEGER,status TEXT);
  INSERT INTO thread_turns VALUES
   ('a','a','msg',\(time-86400),\(time-86000),'completed'),
   ('b',NULL,'msg',\(midnight-1),\(midnight+11),'completed'),
   ('c','c','msg',\(midnight),\(midnight+60),'completed'),
   ('c','c','msg',\(midnight),\(midnight+60),'completed'),
   ('d','c','msg',\(time-3),NULL,'inProgress'),
   ('e','e',NULL,\(time-3),NULL,'inProgress'),
   ('f','f','msg',\(time),NULL,'inProgress');
  """)
let reader = History(path: temp.path)
let data = reader.read(now: now)
precondition(data.error == nil && data.running == ["f"])
precondition(data.count(on: now) == 2 && data.count(on: now, rolling: true) == 3)
precondition(data.dates.count == 4)
execute("UPDATE thread_turns SET status='completed', completed_at=\(time+2) WHERE turn_id='f'")
let new = reader.read(now: now.addingTimeInterval(3))
precondition(new.running.isEmpty && new.dates.count == 4)
precondition(
  Water.grid.volume(17) == 187 && Water.noDams.volume(17) == 96.9
    && Water.onsite.volume(17) == 16.49)
precondition(
  Vessel.forAmount(5) == .spoon && Vessel.forAmount(251) == .bottle
    && Vessel.forAmount(1234) == .jug)
precondition(History(path: temp.path + "-missing").read().error != nil)
print(
  "Passed • midnight, 24 hours, de-duplication, subagents, completion, missing database, water rates and vessels"
)

// Integrate the drawn slices independently of the inversion algorithm.
for vessel in Vessel.allCases {
  let shape = vessel.shape
  var previous = Double(shape.bottom)
  for step in 0...100 {
    let fraction = Double(step) / 100
    let y = shape.surface(vessel.capacity * fraction)
    precondition(y <= previous && y >= Double(shape.rim))
    previous = y
    var visible = 0.0
    for j in shape.rim..<shape.bottom {
      let filled = min(1, max(0, Double(j + 1) - y))
      visible += filled * pow(Double(shape.widths[j] - 1), 2)
    }
    precondition(abs(visible / shape.total - fraction) < 0.000001)
  }
  precondition(shape.surface(vessel.capacity * 2) == Double(shape.rim))
}
precondition(Vessel.bottle.shape.surface(250) > Double(Vessel.bottle.shape.height) / 2)
precondition(Vessel.forAmount(11) == .vial)
var live = PourState()
live.observe(data, now: now)
func estimate(_ seconds: Double, _ rate: Water = .grid) -> Double {
  live.estimate(count: 2, water: rate, day: now, now: now.addingTimeInterval(seconds))
}
precondition(estimate(0) == 11 && estimate(1) > 11 && estimate(2) > estimate(1))
let before = estimate(3)
live.observe(new, now: now.addingTimeInterval(3))
precondition(before == estimate(3) && estimate(4) > before && estimate(4) < 22)
for water in Water.allCases { precondition(estimate(5, water) == water.volume(2)) }
var rapid = PourState()
rapid.observe(Snapshot(), now: now)
rapid.observe(new, now: now.addingTimeInterval(3))
precondition(rapid.estimate(count: 2, water: .grid, day: now, now: now.addingTimeInterval(3)) == 11)
precondition(rapid.estimate(count: 2, water: .grid, day: now, now: now.addingTimeInterval(5)) == 22)
let nextDay = Calendar.current.date(byAdding: .day, value: 1, to: now)!
let parallel = Snapshot(dates: [now, now], runningDates: ["a": now, "b": now], latest: "a")
live.observe(parallel, now: now)
precondition(estimate(0) == 0 && estimate(3600) < 22)
precondition(live.estimate(count: 1, water: .grid, day: nextDay, now: nextDay) == 11)
precondition(
  live.estimate(
    count: 1, water: .grid, day: now.addingTimeInterval(86400), rolling: true, now: nextDay) == 11)
print(
  "Passed • calibrated volume, gradual pour, partial pixels, rapid and simultaneous tasks, rollover"
)

// Usage events are intentionally synthetic. No account or real session folder is needed.
let logs = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
let folder = logs.appendingPathComponent("sessions/2026/01/01")
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: logs) }
let thread = UUID().uuidString
let rollout = folder.appendingPathComponent("rollout-example-\(thread).jsonl")
func event(_ p: String) -> String { "{\"type\":\"event_msg\",\"payload\":{" + p + "}}\n" }
func model(_ id: String, _ model: String) -> String {
  "{\"type\":\"turn_context\",\"payload\":{\"turn_id\":\"\(id)\",\"model\":\"\(model)\"}}\n"
}
func usageEvent(_ total: Int, cached: Int = 80) -> String {
  event(
    """
    "type":"token_count","info":{"total_token_usage":{"input_tokens":\(total-20),"cached_input_tokens":80,"output_tokens":20,"total_tokens":\(total)},"last_token_usage":{"input_tokens":100,"cached_input_tokens":\(cached),"cache_write_input_tokens":5,"output_tokens":20,"reasoning_output_tokens":12,"total_tokens":120}}
    """)
}
let sampleID = "current"
let readUsage = UsageReader(root: logs)
let day = Calendar.current.startOfDay(for: now)
let priorDay = Calendar.current.date(byAdding: .day, value: -1, to: day)!
var sample = Snapshot()
sample.threads.insert(thread)
var events = ""
for i in 1...20 {
  let id = "previous-\(i)"
  sample.turnDates[id] = priorDay
  events += model(id, "small") + usageEvent(i * 120)
}
sample.turnDates[sampleID] = now
sample.latest = sampleID
sample.runningDates[sampleID] = now
let base = 20 * 120
events += model(sampleID, "large") + usageEvent(base)
events +=
  "{\"type\":\"response_item\",\"payload\":{\"text\":\"" + String(repeating: "x", count: 320000)
  + "\"}}\n"
events += usageEvent(base + 120) + usageEvent(base + 120) + model(sampleID, "small")
let last = usageEvent(base + 240)
events += String(last.prefix(50))
try events.write(to: rollout, atomically: true, encoding: .utf8)
let first = readUsage.read(sample, now: now)
precondition(first.weighted[sampleID]?.reference == 40)
precondition(first.weighted[sampleID]?.usage?.tokens.active == 40)
let out = try FileHandle(forWritingTo: rollout)
try out.seekToEnd()
try out.write(
  contentsOf: Data((String(last.dropFirst(50)) + usageEvent(base + 360, cached: 101)).utf8))
try out.close()
let second = readUsage.read(sample, now: now)
let actual = second.weighted[sampleID]!.usage!
precondition(
  actual.tokens
    == TokenCounts(input: 200, cached: 160, written: 10, output: 40, reasoning: 24, requests: 2))
precondition(actual.models["large"]?.active == 40 && actual.models["small"]?.active == 40)
precondition(second.offset(day: now, rolling: false) == 1)
var animation = PourState()
animation.observe(sample, now: now)
animation.update(first, now: now)
animation.update(second, now: now)
func calibrated(_ t: Double) -> Double {
  animation.estimate(count: 1, water: .grid, day: now, now: now.addingTimeInterval(t))
}
precondition(
  calibrated(0) == 11 && calibrated(0.55) > 11 && calibrated(1.5) == 22 && calibrated(60) == 22)
sample.turnDates.removeValue(forKey: "previous-1")
precondition(readUsage.read(sample, now: now).weighted.isEmpty)
try FileManager.default.removeItem(at: rollout)
precondition(readUsage.read(sample, now: now).records(now, rolling: false).first?.usage == nil)
print(
  "Passed • duplicate snapshots, split writes, missing logs, multiple models, cache reads/writes, reasoning, baseline and live estimates"
)

// Keep docs/calculation.md examples reproducible against the actual estimator.
func checkGuideExamples() {
  let calendar = Calendar.current
  let anchor = calendar.startOfDay(for: Date(timeIntervalSince1970: 1_798_000_000))
  let cutoff = calendar.date(byAdding: .day, value: -30, to: anchor)!
  var sample = Snapshot()
  var usage: [String: TurnUsage] = [:]
  func add(_ id: String, _ date: Date, _ tokens: TokenCounts) {
    sample.turnDates[id] = date
    usage[id] = TurnUsage(models: ["example": tokens])
  }
  for i in 0..<100 { add("prior-\(i)", cutoff, TokenCounts(input: 4_000, requests: 1)) }
  add("too-old", cutoff.addingTimeInterval(-1), TokenCounts(input: 50_000, requests: 1))
  add(
    "half", anchor,
    TokenCounts(input: 10_000, cached: 8_500, output: 500, reasoning: 200, requests: 1))
  var pours = PourState()
  let first = Workload(snapshot: sample, usage: usage)
  precondition(first.weighted["half"]?.reference == 4_000)
  precondition(first.weighted["half"]?.usage?.tokens.active == 2_000)
  pours.update(first, now: anchor)
  precondition(pours.estimate(count: 1, water: .grid, day: anchor, now: anchor) == 5.5)
  precondition(pours.estimate(count: 1, water: .onsite, day: anchor, now: anchor) == 0.485)
  add("double", anchor, TokenCounts(input: 8_000, requests: 1))
  sample.turnDates["missing"] = anchor
  pours.update(Workload(snapshot: sample, usage: usage), now: anchor)
  precondition(
    pours.estimate(count: 3, water: .grid, day: anchor, now: anchor.addingTimeInterval(2)) == 38.5)
  precondition(Water.grid.volume(3) == 33)
  let bottle = Water.grid.volume(25)
  precondition(bottle == 275 && Vessel.forAmount(bottle) == .bottle)
  precondition(Vessel.comparison(bottle) == "55% of a 500 mL water bottle")
}
checkGuideExamples()
print("Passed • calculation guide examples and 30-day cutoff")
