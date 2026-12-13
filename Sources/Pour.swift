import Foundation

/// The database reports turn boundaries, not water measurements or a percent complete.
/// Animate only the estimate already assigned to each prompt. Never bill elapsed time.
struct PourState {
  private struct Pour {
    let timestamp: Date
    let began: Date
    var ended: Date?

    func fraction(at now: Date) -> Double {
      let t = max(0, (ended ?? now).timeIntervalSince(began))
      // Two time scales give quick feedback, leave movement on long jobs, and
      // reserve at least 10% for the final splash even after a very long turn.
      let during = 0.62 * t / (t + 5) + 0.28 * t / (t + 60)
      guard let ended else { return during }
      let u = min(1, max(0, now.timeIntervalSince(ended) / PourState.settling))
      return during + (1 - during) * u * u * (3 - 2 * u)
    }
  }
  static let settling = 1.4
  static func preview(at seconds: Double) -> Double {
    let start = Date(timeIntervalSinceReferenceDate: 0)
    return Pour(
      timestamp: start, began: start, ended: seconds < 4 ? nil : start.addingTimeInterval(4)
    )
    .fraction(at: start.addingTimeInterval(seconds))
  }
  private var streams: [String: Pour] = [:]
  private var previousLatest: String?
  private var initialized = false

  mutating func observe(_ snapshot: Snapshot, now: Date) {
    guard snapshot.error == nil else { return }
    for id in streams.keys where snapshot.runningDates[id] == nil && streams[id]?.ended == nil {
      streams[id]?.ended = now
    }
    for (id, timestamp) in snapshot.runningDates where streams[id] == nil {
      streams[id] = Pour(timestamp: timestamp, began: initialized ? now : timestamp)
    }
    // A short request can start and finish between two index polls.
    if initialized, let latest = snapshot.latest, latest != previousLatest, streams[latest] == nil,
      let timestamp = snapshot.dates.first, abs(now.timeIntervalSince(timestamp)) < 15
    {
      streams[latest] = Pour(timestamp: timestamp, began: now, ended: now)
    }
    streams = streams.filter { $0.value.fraction(at: now) < 1 }
    previousLatest = snapshot.latest
    initialized = true
  }

  func estimate(
    count: Int, water: Water, day: Date, rolling: Bool = false, now: Date,
    calendar: Calendar = .current
  ) -> Double {
    var pending = 0.0
    for stream in streams.values {
      let included =
        rolling
        ? stream.timestamp > day.addingTimeInterval(-86400) && stream.timestamp <= day
        : calendar.isDate(stream.timestamp, inSameDayAs: day)
      if included { pending += 1 - stream.fraction(at: now) }
    }
    return max(0, water.volume(count) - water.rate * pending)
  }
  func lastPour(on day: Date, now: Date, calendar: Calendar = .current) -> Double? {
    streams.values.filter {
      calendar.isDate($0.timestamp, inSameDayAs: day) && $0.fraction(at: now) < 1
    }
    .max { $0.timestamp < $1.timestamp }?.fraction(at: now)
  }

}

/// Sample the same interior widths used by the pixel renderer. A horizontal
/// slice's volume is proportional to its squared radius for similar cross-sections.
/// Heights are calibrated independently for each vessel's nominal mL capacity.
struct VesselGeometry {
  let widths: [Int]
  let capacity: Double
  let total: Double
  var height: Int { widths.count }
  var bottom: Int { height - 1 }
  let rim = 2

  init(_ vessel: Vessel) {
    capacity = vessel.capacity
    let profile: [(Int, Int)]
    switch vessel {
    case .spoon: profile = [(0, 10), (2, 10), (5, 7), (7, 3)]
    case .vial: profile = [(0, 6), (3, 5), (25, 5), (27, 4)]
    case .shot: profile = [(0, 9), (3, 9), (14, 7), (16, 6)]
    case .teacup: profile = [(0, 14), (3, 14), (12, 12), (18, 8), (19, 7)]
    case .glass: profile = [(0, 12), (2, 12), (25, 9), (27, 8)]
    case .bottle: profile = [(0, 5), (7, 5), (12, 11), (30, 11), (32, 9)]
    case .flask: profile = [(0, 6), (7, 6), (12, 9), (15, 13), (35, 13), (37, 11)]
    case .jug: profile = [(0, 12), (7, 10), (16, 14), (32, 14), (36, 11)]
    case .pail: profile = [(0, 17), (3, 17), (27, 13), (30, 12)]
    case .tank: profile = [(0, 16), (3, 19), (36, 19), (39, 16)]
    }
    var radii: [Int] = []
    for ((a, l), (b, r)) in zip(profile, profile.dropFirst()) {
      for j in a..<b {
        radii.append(Int((Double(l) + Double((r - l) * (j - a)) / Double(b - a)).rounded()))
      }
    }
    widths = radii
    total = radii.dropFirst(2).dropLast().reduce(0) { $0 + Double(($1 - 1) * ($1 - 1)) }
  }

  /// Distance in art pixels from the rim origin to the waterline, including a partial row.
  func surface(_ millilitres: Double) -> Double {
    var remaining = min(1, max(0, millilitres / capacity)) * total
    for row in (rim..<bottom).reversed() {
      let area = Double((widths[row] - 1) * (widths[row] - 1))
      if remaining <= area { return Double(row + 1) - remaining / area }
      remaining -= area
    }
    return Double(rim)
  }
  static let all = Vessel.allCases.map { VesselGeometry($0) }
}

extension Vessel {
  var shape: VesselGeometry { VesselGeometry.all[rawValue] }
}
