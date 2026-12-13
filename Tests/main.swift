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
