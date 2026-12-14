import AppKit

extension App {
  func showUsage(day: Date, rolling: Bool) {
    if !tokenMode {
      let prompt = NSAlert()
      prompt.messageText = "Use local token counts?"
      prompt.informativeText = """
        Water Shelf can scan Codex session files on this Mac for token counters and model names. These files also contain conversations. The reader skips message rows, keeps counts in memory and sends nothing.

        It compares each task with your preceding 30 days of activity. This is an experimental estimate, not a measured water rate. You can turn it off in the droplet menu.
        """
      prompt.addButton(withTitle: "Use tokens")
      prompt.addButton(withTitle: "Cancel")
      if prompt.runModal() != .alertFirstButtonReturn { return }
      toggleUsage()
    }
    if !library.isVisible { showShelf() }
    shelf.inspector = TokenDetails(day: day, rolling: rolling)
    shelf.needsDisplay = true
  }
}

final class TokenDetails {
  let day: Date
  let rolling: Bool
  var selectedID: String?
  var modelPage = 0
  init(day: Date, rolling: Bool) {
    self.day = day
    self.rolling = rolling
  }

  func records(_ app: App) -> [Workload.Record] {
    app.pours.workload.records(rolling ? Date() : day, rolling: rolling)
      .sorted { $0.date == $1.date ? $0.id > $1.id : $0.date > $1.date }
  }
  func click(_ p: NSPoint, app: App) {
    if p.y < 39 {
      app.shelf.inspector = nil
      return
    }
    if p.y >= 279 {
      app.explain()
      return
    }
    if p.y > 173 && p.y < 198 && p.x > 317 {
      modelPage += 1
      return
    }
    guard p.y <= 63 else { return }
    let rows = records(app)
    guard !rows.isEmpty else { return }
    let i = rows.firstIndex { $0.id == selectedID } ?? 0
    if p.x < 102 {
      selectedID = nil
    } else if p.x < 200 {
      selectedID = rows.first?.id
    } else if p.x > 302 {
      selectedID = rows[min(rows.count - 1, i + 1)].id
    } else if p.x > 220 {
      selectedID = rows[max(0, i - 1)].id
    }
    modelPage = 0
  }

  func draw(_ app: App, tick: Int, hover: NSPoint) {
    pixel(0, 0, 396, 309, 0x242037)
    pixel(0, 0, 396, 36, ink)
    button(12, 10, 53, "‹  Shelf", false, hover.y > 0 && hover.y < 36)
    let range = rolling ? "Last 24 hours" : formatted(day, "MMM d, yyyy")
    label("Token details   ·   " + range, 199, 11, 10, cream, .heavy, center: true)
    otter(361, 30, tick)
    let rows = records(app)
    guard app.pours.workload.enabled && !rows.isEmpty else {
      label(
        rows.isEmpty && app.tokenMode && app.reading
          ? "Reading local usage…" : "No local records in this period", 198, 122, 10, cream, .bold,
        center: true)
      return
    }
    let current = rows.first { $0.id == selectedID }
    let group = current.map { [$0] } ?? rows
    var summed = TurnUsage()
    for row in group { if let usage = row.usage { summed.merge(usage) } }
    let n = summed.tokens
    func num(_ x: Int) -> String { x.formatted(.number.locale(Locale(identifier: "en_US"))) }
    let tracked = group.filter { $0.usage != nil && $0.factor != nil }.count
    let waiting = group.filter { $0.pending && $0.usage == nil && $0.reference != nil }.count
    let fallback = group.count - tracked - waiting
    let units = group.reduce(0.0) { $0 + ($1.factor ?? 1) }
    let time = current.map { formatted($0.date, "h:mm:ss a") } ?? "Latest"
    button(12, 43, 83, "All · \(rows.count) prompts", current == nil)
    button(100, 43, 94, time, current != nil)
    button(233, 43, 70, "‹ Newer")
    button(308, 43, 75, "Older ›")
    box(12, 65, 371, 45, 0x35304a, 3)
    func metric(_ x: Int, _ title: String, _ value: String, _ shade: Int) {
      label(title, Double(x), 71, 6.3, cream, .bold)
      label(value, Double(x), 83, 10.5, shade, .heavy)
    }
    metric(22, "ACTIVE TOKENS", num(n.active), mint)
    metric(
      147, "CACHE HIT RATE",
      n.input == 0 ? "—" : decimal(100 * Double(n.cached) / Double(n.input)) + "%", gold)
    metric(
      252, "ESTIMATE · " + app.water.label.uppercased(), "≈ " + ml(units * app.water.rate), mint)
    func line(_ x: Int, _ y: Int, _ name: String, _ count: Int) {
      label(name, Double(x), Double(y), 7.2, 0xdad0dd, .medium)
      label(num(count), Double(x + 117), Double(y), 7.2, cream, .bold)
    }
    line(15, 117, "Input tokens", n.input)
    line(15, 131, "Cached input", n.cached)
    line(15, 145, "Uncached input", n.input - n.cached)
    line(15, 159, "Cache writes reported", n.written)
    line(207, 117, "Output tokens", n.output)
    line(207, 131, "Reasoning in output", n.reasoning)
    line(207, 145, "Other output", n.output - n.reasoning)
    line(207, 159, "Usage increments", n.requests)
    pixel(12, 174, 371, 1, 0x54465a)
    label("MODEL", 16, 180, 6.6, gold, .bold)
    label("ACTIVE TOKENS", 172, 180, 6.6, gold, .bold)
    label("INCREMENTS", 256, 180, 6.6, gold, .bold)
    let models = summed.models.sorted {
      $0.value.active == $1.value.active ? $0.key < $1.key : $0.value.active > $1.value.active
    }
    let pages = max(1, (models.count + 1) / 2)
    if pages > 1 { button(328, 177, 54, "More  ›") }
    if models.isEmpty { label("No token record available", 16, 195, 7, cream) }
    for (i, m) in models.dropFirst((modelPage % pages) * 2).prefix(2).enumerated() {
      let y = Double(193 + i * 12)
      label(String(m.key.prefix(34)), 16, y, 7.1, cream, .bold)
      label(num(m.value.active), 172, y, 7.1, mint, .bold)
      label(num(m.value.requests), 256, y, 7.1, cream)
    }
    pixel(12, 220, 371, 1, 0x54465a)
    let bases = Set(group.compactMap { $0.reference })
    let basis =
      bases.count == 1
      ? num(Int(bases.first!.rounded())) + " active tokens per prompt" : "day-specific averages"
    label(
      "\(tracked) weighted   ·   \(fallback) at the report mean   ·   \(waiting) waiting", 15, 228,
      7.4, gold, .bold)
    label(
      bases.isEmpty
        ? "A local baseline needs 20 tracked prompts in the prior 30 days."
        : "Prior 30 days   ·   " + basis, 15, 243, 7.0, cream)
    label("Active = uncached input + output. Reasoning is already included.", 15, 256, 7.0, cream)
    label("Model names identify usage. Water per model is unknown.", 15, 269, 7.0, cream)
    pixel(0, 283, 396, 26, ink)
    label(
      "Experimental estimate   ·   " + ml(app.water.rate) + " reference mean", 15, 291, 6.9, mint,
      .semibold)
    label("How it works  ↗", 315, 291, 6.9, gold, .bold)
  }
}
