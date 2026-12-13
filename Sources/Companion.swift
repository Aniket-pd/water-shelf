import AppKit

final class Companion: ArtView {
  var start = Date.distantPast, finish = Date.distantPast
  var dragging = false
  var reading: Reading?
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
    app?.updateReadout()
  }
  override func mouseExited(with event: NSEvent) {
    super.mouseExited(with: event)
    app?.updateReadout()
  }
  override func render() {
    guard let reading else { return }
    let working = reading.working
    let happy = reading.happy
    let flowing = reading.flowing
    let v = reading.vessel
    let amount = reading.amount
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
  }
}
