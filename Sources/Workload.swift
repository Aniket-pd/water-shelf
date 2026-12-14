import Foundation

struct Workload {
  struct Record {
    let id: String
    let date: Date
    let usage: TurnUsage?
    let reference: Double?
    let pending: Bool
    var factor: Double? {
      guard let reference else { return nil }
      if let usage { return Double(usage.tokens.active) / reference }
      return pending ? 0 : nil
    }
  }
  var enabled = false
  var byDay: [Date: [Record]] = [:]
  var weighted: [String: Record] = [:]
  var offsets: [Date: Double] = [:]
  static let minimum = 20

  init() {}
  init(snapshot: Snapshot, usage: [String: TurnUsage], calendar: Calendar = .current) {
    enabled = true
    var groups: [Date: [String]] = [:]
    for (id, date) in snapshot.turnDates {
      groups[calendar.startOfDay(for: date), default: []].append(id)
    }
    var history: [(day: Date, tokens: Int, count: Int)] = []
    for day in groups.keys.sorted() {
      let from = calendar.date(byAdding: .day, value: -30, to: day)!
      history.removeAll { $0.day < from }
      let count = history.reduce(0) { $0 + $1.count }
      let tokens = history.reduce(0) { $0 + $1.tokens }
      let baseline = count >= Self.minimum && tokens > 0 ? Double(tokens) / Double(count) : nil
      var total = 0
      var n = 0
      for id in groups[day] ?? [] {
        guard let date = snapshot.turnDates[id] else { continue }
        let reporting = snapshot.runningDates[id] != nil
        let r = Record(
          id: id, date: date, usage: usage[id], reference: baseline, pending: reporting)
        byDay[day, default: []].append(r)
        if let f = r.factor {
          weighted[id] = r
          offsets[day, default: 0] += f - 1
        }
        if let data = usage[id], !reporting {
          total += data.tokens.active
          n += 1
        }
      }
      if n > 0 { history.append((day, total, n)) }
    }
  }
  func records(_ day: Date, rolling: Bool, calendar: Calendar = .current) -> [Record] {
    if !rolling { return byDay[calendar.startOfDay(for: day)] ?? [] }
    let start = day.addingTimeInterval(-86400)
    return byDay.filter { $0.key >= calendar.startOfDay(for: start) && $0.key <= day }
      .values.flatMap { $0 }.filter { $0.date > start && $0.date <= day }
  }
  func offset(day: Date, rolling: Bool, calendar: Calendar = .current) -> Double {
    guard enabled else { return 0 }
    if !rolling { return offsets[calendar.startOfDay(for: day)] ?? 0 }
    return records(day, rolling: true, calendar: calendar).reduce(0) { $0 + (($1.factor ?? 1) - 1) }
  }
}
