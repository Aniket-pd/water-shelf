import AppKit

/// A single sample drives the waterline, counter, and current-pour value.
struct Reading: Equatable {
  let amount: Double
  let vessel: Vessel
  let incoming: Double?
  let count: Int
  let preview: Bool
  let offline: Bool
  let working: Bool
  let happy: Bool
  let flowing: Bool

  init(_ app: App, at now: Date, sampleAge: Double? = nil) {
    let age = sampleAge ?? (app.demoing ? now.timeIntervalSince(app.previewUntil) + 4 : nil)
    preview = age != nil
    offline = !preview && app.data.error != nil
    working = age.map { $0 < 4 } ?? app.working
    happy = age.map { $0 >= 4 + PourState.settling } ?? app.celebrating
    let part = age.map { PourState.preview(at: $0) } ?? app.pours.lastPour(on: now, now: now)
    let units = preview ? nil : app.pours.lastUnits(on: now, now: now, reduced: app.reduced)
    flowing = !app.reduced && (units == nil ? (part ?? 1) < 1 : app.pours.receiving(now: now))
    count = preview ? 1 : app.todayCount
    amount =
      preview
      ? app.water.rate * (app.reduced ? 1 : part ?? 1)
      : app.displayVolume(count, day: now, now: now)
    vessel = Vessel.display(volume: amount, count: count, water: app.water)
    incoming =
      (flowing || happy || preview || working)
      ? app.water.rate * (units ?? (app.reduced ? 1 : part ?? 1)) : nil
  }
}

// This panel is independent of the drag target. It never intercepts text selection or clicks.
final class Readout: ArtView {
  static let size = NSSize(width: 164, height: 94)
  var reading: Reading?

  static func position(around pip: NSRect, inside bounds: NSRect) -> NSPoint {
    let candidates = [
      NSPoint(x: pip.minX, y: pip.maxY + 1),
      NSPoint(x: pip.minX, y: pip.minY - size.height - 2),
      NSPoint(x: pip.minX - size.width - 4, y: pip.midY - size.height / 2),
      NSPoint(x: pip.maxX + 4, y: pip.midY - size.height / 2),
    ]
    let area = bounds.insetBy(dx: 2, dy: 2)
    return candidates.first { area.contains(NSRect(origin: $0, size: size)) }
      ?? NSPoint(x: pip.minX, y: max(bounds.minY, pip.minY - size.height))
  }

  // Fixed width digits and anchors keep the decimal, unit and percentage stationary.
  private func text(
    _ s: String, _ x: Double, _ y: Double, _ size: Double, _ c: Int,
    weight: NSFont.Weight = .semibold, right: Bool = false
  ) {
    let font = NSFont.monospacedDigitSystemFont(ofSize: size, weight: weight)
    let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color(c)]
    let value = s as NSString
    let left = right ? x - value.size(withAttributes: attrs).width : x
    value.draw(at: NSPoint(x: left, y: y), withAttributes: attrs)
  }

  override func render() {
    guard let r = reading else { return }
    box(0, 0, 82, 47, 0x171324, 4)
    box(1, 1, 80, 44, 0x51435e, 3)
    box(2, 2, 78, 42, 0x262037, 3)
    pixel(6, 1, 70, 1, 0x665473)
    sprite(
      ["...a...", "..aba..", ".abba..", ".abbba.", "abwwbba", "abwbcca", ".abcca.", "..aaa.."],
      ["a": 0x2296b2, "b": mint, "c": 0x43c5d5, "w": 0xe2fffc], 6, 5)
    label(r.preview ? "Demo" : "Today", 16, 5, 6.2, cream, .bold)
    if r.offline {
      label("History unavailable", 6, 19, 7, cream, .bold)
      return
    }
    if let delta = r.incoming {
      text(
        "+" + (delta >= 100 ? ml(delta) : String(format: "%.2f", delta) + " mL"), 76, 5.5, 5.4,
        gold, right: true)
    } else {
      text(
        "\(r.count) " + (r.count == 1 ? "prompt" : "prompts"), 76, 5.5, 5.1, 0xd2c8dc, right: true)
    }
    let cap = r.vessel.capacity
    let ratio = min(1, max(0, r.amount / cap))
    let percent = ratio >= 1 ? 100 : min(99, Int((ratio * 100).rounded()))
    let large = cap >= 1000
    let value = String(format: large ? "%.3f" : "%.2f", large ? r.amount / 1000 : r.amount)
    text("≈", cap < 100 ? 12 : (large && cap < 10000 ? 10 : 6), 18, 6.5, 0x92cdc9)
    text(value, 46, 16, 8.8, mint, weight: .bold, right: true)
    text("/ " + ml(cap), 76, 19, 5.4, 0xc6bcd5, right: true)

    // The track always represents the vessel, including during a pour.
    box(6, 34, 53, 5, 0x151427, 1)
    pixel(7, 35, 51, 3, 0x48425e)
    let width = 51 * ratio
    color(0x41c7ce).setFill()
    NSRect(x: 7, y: 35, width: width, height: 3).fill()
    color(mint).setFill()
    NSRect(x: 7, y: 35, width: width, height: 1).fill()
    for x in [20, 32, 45] { pixel(x, 35, 1, 3, 0x262037) }
    text("\(percent)%", 76, 32.5, 6.3, cream, weight: .bold, right: true)
  }
}

// Render the same two surfaces into one image for the public, synthetic preview.
final class PreviewStack: ArtView {
  override func render() {
    guard let app else { return }
    app.readout.render()
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.saveGState()
    ctx.translateBy(x: 0, y: 48)
    app.buddy.render()
    ctx.restoreGState()
  }
}
