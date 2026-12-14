import Foundation
import SQLite3

enum Water: Int, CaseIterable {
  case onsite, grid, noDams
  var rate: Double { [0.97, 11, 5.7][rawValue] }
  var label: String { ["Cooling on site", "US grid", "US grid excl. hydro"][rawValue] }
  var name: String {
    ["Data center cooling", "US electricity generation", "US electricity without hydropower"][
      rawValue]
  }
  func volume(_ n: Int) -> Double { (rate * Double(n) * 100).rounded() / 100 }
}

func decimal(_ v: Double, _ places: Int = 1) -> String {
  var s = String(format: "%.*f", places, v)
  if s.contains(".") {
    while s.last == "0" { s.removeLast() }
    if s.last == "." { s.removeLast() }
  }
  return s
}
func ml(_ v: Double) -> String {
  v >= 1000 ? decimal(v / 1000, 2) + " L" : decimal(v, 2) + " mL"
}

enum Vessel: Int, CaseIterable {
  case spoon, vial, shot, teacup, glass, bottle, flask, jug, pail, tank
  var capacity: Double { [5, 15, 60, 150, 250, 500, 1000, 2000, 10000, 50000][rawValue] }
  var description: String {
    [
      "teaspoon", "measuring tube", "small measuring cup", "teacup", "drinking glass",
      "water bottle", "litre bottle",
      "pitcher", "bucket", "tank",
    ][rawValue]
  }
  static func forAmount(_ v: Double) -> Self { allCases.first { $0.capacity >= v } ?? .tank }
  static func display(volume: Double, count: Int, water: Water) -> Self {
    // Start the first pour in a vessel large enough to receive the whole dose.
    forAmount(count <= 1 ? max(water.rate, volume) : volume)
  }
  static func comparison(_ v: Double, in kind: Vessel? = nil) -> String {
    if v == 0 { return "No prompts recorded" }
    let unit = kind ?? forAmount(v)
    if v > unit.capacity { return "About \(decimal(v / 1000)) litre bottles" }
    let fraction = v >= unit.capacity ? 100 : min(99, Int((v / unit.capacity * 100).rounded()))
    return "\(fraction)% of a \(ml(unit.capacity)) \(unit.description)"
  }
}

struct Snapshot {
  var dates: [Date] = []
  var turnDates: [String: Date] = [:]
  var threads = Set<String>()
  var runningDates: [String: Date] = [:]
  var running: Set<String> { Set(runningDates.keys) }
  var latest: String?
  var error: String?
  func count(on date: Date, rolling: Bool = false, calendar: Calendar = .current) -> Int {
    let start = rolling ? date.addingTimeInterval(-86400) : calendar.startOfDay(for: date)
    let end = rolling ? date : calendar.date(byAdding: .day, value: 1, to: start)!
    return dates.lazy.filter { rolling ? $0 > start && $0 <= end : $0 >= start && $0 < end }.count
  }
}

// Only turn metadata is selected here. UsageReader handles the optional usage records.
final class History {
  private let path: String
  private var db: OpaquePointer?
  private var priorVersion: Int64 = -1
  private var refreshed = Date.distantPast
  private var prior = Snapshot()
  init(
    path: String = FileManager.default.homeDirectoryForCurrentUser
      .appendingPathComponent(".codex/thread_history_1.sqlite").path
  ) { self.path = path }
  deinit { sqlite3_close(db) }
  func read(now: Date = Date()) -> Snapshot {
    if db == nil {
      guard sqlite3_open_v2(path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
        sqlite3_close(db)
        db = nil
        return Snapshot(error: "Codex history unavailable")
      }
      sqlite3_busy_timeout(db, 250)
    }
    var version: OpaquePointer?
    sqlite3_prepare_v2(db, "PRAGMA data_version", -1, &version, nil)
    let v = sqlite3_step(version) == SQLITE_ROW ? sqlite3_column_int64(version, 0) : -1
    sqlite3_finalize(version)
    if v >= 0 && v == priorVersion && now.timeIntervalSince(refreshed) < 60 { return prior }
    var stmt: OpaquePointer?
    defer { sqlite3_finalize(stmt) }
    let hasThreads =
      sqlite3_table_column_metadata(db, nil, "thread_turns", "thread_id", nil, nil, nil, nil, nil)
      == SQLITE_OK
    let sql = """
      SELECT turn_id, coalesce(started_at,completed_at), status, \(hasThreads ? "thread_id" : "NULL")
      FROM thread_turns
      WHERE first_user_item_id IS NOT NULL AND (root_turn_id IS NULL OR root_turn_id=turn_id)
        AND coalesce(started_at,completed_at) IS NOT NULL
      ORDER BY 2 DESC, status='inProgress' ASC
      """
    guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
      return Snapshot(error: "Couldn’t read the Codex turn index")
    }
    var data = Snapshot()
    var seen = Set<String>()
    var code = sqlite3_step(stmt)
    while code == SQLITE_ROW {
      let id = String(cString: sqlite3_column_text(stmt, 0))
      let date = Date(timeIntervalSince1970: sqlite3_column_double(stmt, 1))
      if date <= now && seen.insert(id).inserted {
        data.dates.append(date)
        data.turnDates[id] = date
        if let thread = sqlite3_column_text(stmt, 3) {
          data.threads.insert(String(cString: thread))
        }
        if data.latest == nil { data.latest = id }
        if now.timeIntervalSince(date) < 86400
          && String(cString: sqlite3_column_text(stmt, 2)) == "inProgress"
        {
          data.runningDates[id] = date
        }
      }
      code = sqlite3_step(stmt)
    }
    guard code == SQLITE_DONE else { return Snapshot(error: "Waiting for Codex history") }
    refreshed = now
    prior = data
    priorVersion = v
    return data
  }
}
