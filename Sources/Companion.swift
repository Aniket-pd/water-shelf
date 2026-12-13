import AppKit

final class Companion: ArtView {
  var start = Date.distantPast, finish = Date.distantPast
  var dragging = false
  var previewAge: Double?
  private var origin = NSPoint.zero, mouse = NSPoint.zero
  override func mouseDown(with event: NSEvent) {
    if event.modifierFlags.contains(.control) {
      rightMouseDown(with: event)
      return
    }
    dragging = false
    mouse = NSEvent.mouseLocation
    origin = window!.frame.origin
  }
  override func mouseDragged(with event: NSEvent) {
    let dx = NSEvent.mouseLocation.x - mouse.x
    let dy = NSEvent.mouseLocation.y - mouse.y
    if abs(dx) + abs(dy) > 3 { dragging = true }
    if dragging { app?.place(NSPoint(x: origin.x + dx, y: origin.y + dy)) }
  }
  override func mouseUp(with event: NSEvent) {
    if !dragging { app?.showShelf() }
    dragging = false
  }
  override func rightMouseDown(with event: NSEvent) {
    if let menu = app?.menu { NSMenu.popUpContextMenu(menu, with: event, for: self) }
  }
  override func mouseMoved(with event: NSEvent) {
    super.mouseMoved(with: event)
    NSCursor.openHand.set()
  }
  override func render() {
    guard let app else { return }
    let now = Date()
    let preview = previewAge ?? (app.demoing ? now.timeIntervalSince(app.previewUntil) + 4 : nil)
    let working = preview.map { $0 < 4 } ?? app.working
    let happy = preview.map { $0 >= 4 + PourState.settling } ?? app.celebrating
    let part = preview.map { PourState.preview(at: $0) } ?? app.pours.lastPour(on: now, now: now)
    let flowing = !app.reduced && (part ?? 1) < 1
    // A preview pours just one sample. Its activity never enters the live count.
    let amount = preview == nil ? app.liveToday : app.water.rate * (app.reduced ? 1 : part ?? 1)
    let v = Vessel.display(
      volume: amount, count: preview == nil ? app.todayCount : 1, water: app.water)
    let hovered = hover.x >= 0 && !dragging
    // A small oak platform and tufts of greenery.
    box(1, 58, 80, 6, ink)
    pixel(4, 63, 74, 2, ink)
    pixel(3, 59, 76, 2, 0xf2ab5c)
    pixel(4, 61, 74, 2, 0x955037)
    for x in [7, 12, 31, 51, 73] { pixel(x, 61, 3, 1, 0xba7543) }
    for x in [4, 72] {
      sprite(
        ["..#...#", "..#a.#b", ".#ba#b#", "#aabb#.", "#bab#..", ".###..."],
        ["#": 0x26333c, "a": 0x65a654, "b": 0xa6d963], x, 53)
    }
    otter(20, 59, tick, working: working, happy: happy)
    // The hand pump feeds a little copper spout.
    let lift = working ? [0, 1, 2, 3, 2, 1][tick % 6] : 0
    box(31, 35, 9, 24, ink)
    pixel(32, 36, 7, 22, 0xae5036)
    pixel(33, 36, 2, 22, 0xfbb75c)
    for y in [38, 52, 56] {
      pixel(30, y, 11, 3, ink)
      pixel(31, y, 9, 1, gold)
    }
    pixel(34, 11, 5, 25, ink)
    pixel(35, 11, 3, 25, 0xcf6639)
    pixel(35, 11, 1, 24, 0xffcb79)
    box(34, 8, 28, 7, ink)
    pixel(35, 10, 26, 3, 0xb65b3b)
    pixel(36, 9, 24, 1, 0xffc172)
    pixel(57, 12, 5, 5, ink)
    pixel(58, 12, 3, 4, 0xdb7841)
    pixel(56, 15, 7, 3, ink)
    pixel(57, 15, 5, 1, gold)
    for j in 0..<10 {
      let row = 44 + (j * (3 + lift)) / 9
      pixel(35 - j, row, 1, 4, ink)
      pixel(35 - j, row + 1, 1, 1, 0xf49d51)
    }
    box(25, 46 + lift, 5, 5, ink, 1)
    pixel(26, 47 + lift, 3, 2, 0xef5742)
    box(33, 43, 5, 5, ink, 1)
    pixel(34, 44, 3, 3, gold)
    if flowing {
      let top = 58 - v.shape.height
      for j in 18..<max(18, top) {
        pixel(58, j, 2, 1, 0x31cddd)
        if (tick * 3 - j + 99) % 7 < 3 { pixel(59, j, 1, 1, 0xe1fffa) }
      }
    }
    vessel(amount, 59, 58, tick, open: flowing, kind: v)
    if hovered || happy || working || flowing || preview != nil || app.data.error != nil {
      // Keep small increments legible even when their physical height is below one pixel.
      let ratio = amount / v.capacity
      let percent = ratio >= 1 ? 100 : min(99, Int((ratio * 100).rounded()))
      let volume = decimal(amount, 2)
      let value = amount >= 10000 ? ml(amount) : volume + " mL"
      let message = app.data.error == nil || preview != nil ? value : "Offline"
      box(0, 0, 34, 28, ink, 3)
      label(
        preview == nil ? "≈" + message : message, 17, 2, message.count > 8 ? 5.2 : 5.8, mint,
        .bold, center: true, maxWidth: 31)
      let scale = String(percent) + "% of " + ml(v.capacity).replacingOccurrences(of: " ", with: "")
      label(scale, 17, 9, scale.count > 12 ? 4.6 : 5.0, cream, .medium, center: true, maxWidth: 31)
      // When the vessel is large a single prompt can move its level less than
      // a pixel. The gold strip has its own scale of one incoming prompt.
      let pouring = flowing || happy || preview != nil
      let fraction = pouring ? (app.reduced ? 1 : part ?? 1) : min(1, ratio)
      pixel(3, 17, 28, 2, 0x41405b)
      color(pouring ? gold : mint).setFill()
      NSRect(x: 3, y: 17, width: 28 * fraction, height: 2).fill()
      let caption = pouring ? "+" + ml(app.water.rate * fraction) : "Today"
      label(
        preview == nil ? caption : "Preview", 17, 20, 5.2, gold, .bold, center: true, maxWidth: 31)
    }
  }
}
