import AppKit

class ArtView: NSView {
  override var isFlipped: Bool { true }
  var tick = 0
  weak var app: App?
  var hover = NSPoint(x: -1, y: -1)
  override func updateTrackingAreas() {
    super.updateTrackingAreas()
    for area in trackingAreas { removeTrackingArea(area) }
    addTrackingArea(
      NSTrackingArea(
        rect: .zero, options: [.activeAlways, .inVisibleRect, .mouseEnteredAndExited, .mouseMoved],
        owner: self))
  }
  func point(_ e: NSEvent) -> NSPoint {
    let p = convert(e.locationInWindow, from: nil)
    return NSPoint(x: p.x / 2, y: p.y / 2)
  }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func mouseEntered(with event: NSEvent) { mouseMoved(with: event) }
  override func mouseMoved(with event: NSEvent) {
    hover = point(event)
    needsDisplay = true
  }
  override func mouseExited(with event: NSEvent) {
    hover = NSPoint(x: -1, y: -1)
    needsDisplay = true
  }
  override func draw(_ dirtyRect: NSRect) {
    let c = NSGraphicsContext.current!.cgContext
    c.saveGState()
    c.scaleBy(x: 2, y: 2)
    render()
    c.restoreGState()
  }
  func render() {}
}

func formatted(_ d: Date, _ pattern: String) -> String {
  let f = DateFormatter()
  f.locale = Locale(identifier: "en_US_POSIX")
  f.dateFormat = pattern
  return f.string(from: d)
}
func button(
  _ x: Int, _ y: Int, _ w: Int, _ title: String, _ active: Bool = false, _ hot: Bool = false
) {
  box(x, y, w, 15, active ? gold : (hot ? 0x624661 : 0x45364f), 3)
  label(
    title, Double(x) + Double(w) / 2, Double(y) + 3.2, 6.7, active ? ink : cream, .bold,
    center: true)
}

class Shelf: ArtView {
  var inspector: TokenDetails?
  var offset = 0, selected = 11
  var rolling = false
  private var backdrop: NSImage?
  private var counts: [Int] = [], version = -1
  private var days: [Date] = []
  override var acceptsFirstResponder: Bool { true }
  func today() {
    offset = 0
    selected = 11
    rolling = false
    needsDisplay = true
  }
  func page(_ step: Int) {
    offset = max(0, offset + step * 12)
    rolling = false
    needsDisplay = true
  }
  override func keyDown(with event: NSEvent) {
    switch event.keyCode {
    case 53: if inspector != nil { inspector = nil } else { window?.close() }
    case 123, 124:
      rolling = false
      selected += event.keyCode == 123 ? -1 : 1
      if selected < 0 {
        page(1)
        selected = 11
      }
      if selected > 11 {
        if offset > 0 {
          page(-1)
          selected = 0
        } else {
          selected = 11
        }
      }
      needsDisplay = true
    case 115: today()
    default: super.keyDown(with: event)
    }
  }
  func index(_ p: NSPoint) -> Int? {
    guard p.x >= 15 && p.x < 381 && p.y >= 78 && p.y < 226 else { return nil }
    return Int((p.x - 15) / 61) + (p.y < 152 ? 0 : 6)
  }
  override func mouseDown(with e: NSEvent) {
    let p = point(e)
    if let inspector, let app {
      inspector.click(p, app: app)
      needsDisplay = true
      return
    }
    if p.y < 55 {
      if p.x > 365 {
        window?.close()
      } else if p.x < 31 {
        app?.explain()
      } else {
        window?.performDrag(with: e)
      }
    } else if p.y < 78 {
      if p.x < 102 {
        today()
      } else if p.x < 139 {
        page(1)
      } else if p.x > 257 && p.x < 294 {
        page(-1)
      } else if p.x >= 294 {
        rolling = true
      }
    } else if let i = index(p) {
      selected = i
      rolling = false
    } else if p.y > 281 {
      if p.x < 133 {
        app?.chooseWater(self, NSPoint(x: 32, y: 570))
      } else if p.x < 281 && !days.isEmpty {
        app?.showUsage(day: rolling ? Date() : days[selected], rolling: rolling)
      } else {
        app?.explain()
      }
    } else if p.x < 65 {
      app?.wave()
    }
    needsDisplay = true
  }
  override func mouseMoved(with event: NSEvent) {
    super.mouseMoved(with: event)
    if hover.y < 55 && hover.x > 31 && hover.x < 365 {
      NSCursor.openHand.set()
    } else if hover.y > 226 && hover.y < 281 && hover.x > 65 {
      NSCursor.arrow.set()
    } else {
      NSCursor.pointingHand.set()
    }
  }
  override func render() {
    guard let app else { return }
    if let inspector {
      inspector.draw(app, tick: tick, hover: hover)
      return
    }
    let now = Date()
    let cal = Calendar.current
    let current = cal.startOfDay(for: now)
    let dates = (0..<12).map { cal.date(byAdding: .day, value: $0 - offset - 11, to: current)! }
    if dates != days || version != app.dataVersion {
      if dates != days {
        days = dates
        refreshLabels()
      }
      counts = dates.map { app.data.count(on: $0) }
      version = app.dataVersion
    }
    if backdrop == nil {
      backdrop = NSImage(size: NSSize(width: 792, height: 618), flipped: true) { _ in
        let c = NSGraphicsContext.current!.cgContext
        c.saveGState()
        c.scaleBy(x: 2, y: 2)
        room()
        c.restoreGState()
        return true
      }
    }
    backdrop?.draw(
      in: NSRect(x: 0, y: 0, width: 396, height: 309), from: .zero, operation: .copy, fraction: 1,
      respectFlipped: true, hints: nil)
    for x in [18, 378] {
      box(x - 9, 10, 18, 18, ink, 4)
      box(
        x - 8, 11, 16, 16,
        abs(hover.x - CGFloat(x)) < 10 && hover.y < 30 && hover.y >= 0 ? 0x865465 : 0x45364f, 4)
    }
    label("?", 18, 12.7, 10, cream, .heavy, center: true)
    for i in 0..<6 {
      pixel(375 + i, 16 + i, 2, 2, cream)
      pixel(380 - i, 16 + i, 2, 2, cream)
    }
    label("Daily water estimates for Codex", 198, 36, 7.6, ink, .bold, center: true)
    label("Daily water estimates for Codex", 198, 35, 7.6, cream, .bold, center: true)
    button(
      14, 59, 64, "Today", !rolling && offset == 0 && selected == 11,
      hover.y > 54 && hover.y < 78 && hover.x < 102)
    button(304, 59, 78, "Last 24 hours", rolling, hover.y > 54 && hover.y < 78 && hover.x > 294)
    for x in [123, 273] {
      let c = x == 273 && offset == 0 ? 0x635167 : cream
      for j in 0..<4 {
        pixel(x + (x == 123 ? -1 : 1) * (3 - j), 65 - j, 2, 2, c)
        pixel(x + (x == 123 ? -1 : 1) * (3 - j), 65 + j, 2, 2, c)
      }
    }
    label(rangeText, 198, 61.4, 8, cream, .bold, center: true)
    let data = app.data
    let water = app.water
    for i in 0..<12 {
      let x = 45 + i % 6 * 61
      let y = 78 + i / 6 * 74
      let active = selected == i && !rolling
      let hot = index(hover) == i
      if active || hot {
        let gradient = NSGradient(
          starting: color(0xffab46).withAlphaComponent(active ? 0.38 : 0.18),
          ending: color(0xffab46).withAlphaComponent(0))
        gradient?.draw(
          in: NSRect(x: x - 32, y: y + 2, width: 64, height: 54), relativeCenterPosition: .zero)
        if active {
          glint(x - 18, y + 19, gold)
          glint(x + 18, y + 34, cream)
        }
      }
      let amount = app.displayVolume(counts[i], day: dates[i], now: now)
      if amount > 0 { box(x - 17, y + 50, 34, 4, 0x422436) }
      vessel(
        amount, x, y + 51, tick + i * 5,
        kind: counts[i] == 0 ? nil : Vessel.display(volume: amount, count: counts[i], water: water))
      box(x - 23, y + 58, 46, 14, 0x4a2630)
      box(x - 22, y + 59, 44, 12, active ? 0xffdb86 : (hot ? 0xbc7040 : 0x733634))
      for k in [-18, 18] { pixel(x + k - 1, y + 64, 2, 2, active ? 0xb36637 : 0xdd8e4d) }
      label(
        dayLabels[i], Double(x), Double(y) + 60.7, 6.8, active ? 0x592c2b : cream, .bold,
        center: true)
    }
    let day = rolling ? now : dates[selected]
    let n = rolling ? data.count(on: day, rolling: true) : counts[selected]
    let v = app.displayVolume(n, day: day, rolling: rolling, now: now)
    let title = rolling ? "Last 24 hours" : (day == current ? "Today" : fullLabels[selected])
    otter(
      36, 268, tick, working: !data.running.isEmpty, happy: app.celebrating || app.waving, scale: 1)
    pixel(17, 268, 36, 1, 0x5e4956)
    label(
      title + "   ·   " + String(n) + (n == 1 ? " prompt" : " prompts"), 66, 237, 7.6, cream,
      .semibold)
    label(data.error == nil ? "≈ " + ml(v) : "Unavailable", 65, 248, 16, mint, .heavy)
    pixel(193, 240, 1, 29, 0x514053)
    label("IN EVERYDAY TERMS", 208, 240, 6.1, gold, .heavy)
    label(
      data.error ?? Vessel.comparison(v, in: .display(volume: v, count: n, water: water)), 208, 252,
      8.5, cream, .semibold)
    button(14, 288, 112, water.label + "  ▾", false, hover.y > 281 && hover.x < 133)
    let records = app.pours.workload.records(day, rolling: rolling)
    let tracked = records.filter { $0.factor != nil && $0.usage != nil }.count
    let detail =
      app.tokenMode
      ? "Token details  ·  " + String(tracked) + "/" + String(n) + "  ↗"
      : "≈ " + ml(water.rate) + " per prompt  ↗"
    button(135, 288, 136, detail, false, hover.y > 281 && hover.x >= 133 && hover.x < 281)
    label(
      "How it works  ↗", 347, 291, 6.9, hover.y > 281 && hover.x > 270 ? cream : gold, .bold,
      center: true)
  }
  private var dayLabels: [String] = [], fullLabels: [String] = [], rangeText = ""
  private func refreshLabels() {
    dayLabels = days.map { formatted($0, "MMM d") }
    fullLabels = days.map { formatted($0, "EEE, MMM d") }
    let same = Calendar.current.isDate(days[0], equalTo: days[11], toGranularity: .year)
    rangeText =
      formatted(days[0], same ? "MMM d" : "MMM d, yy") + " – " + formatted(days[11], "MMM d, yyyy")
  }
}
