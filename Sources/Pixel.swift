import AppKit

private var colors: [Int: NSColor] = [:]
func color(_ c: Int) -> NSColor {
  if let cached = colors[c] { return cached }
  let value = NSColor(
    srgbRed: CGFloat(c >> 16) / 255, green: CGFloat(c >> 8 & 255) / 255,
    blue: CGFloat(c & 255) / 255, alpha: 1)
  colors[c] = value
  return value
}
let cream = 0xffedc3
let gold = 0xffc264
let mint = 0x7de9df
let ink = 0x20192b

// Coordinates in the illustrated world use a two-point grid, origin at upper left.
func pixel(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ c: Int) {
  guard w > 0 && h > 0 else { return }
  color(c).setFill()
  NSRect(x: x, y: y, width: w, height: h).fill()
}
func box(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ c: Int, _ n: Int = 2) {
  pixel(x + n, y, w - 2 * n, h, c)
  pixel(x, y + n, w, h - 2 * n, c)
  if n >= 2 { pixel(x + 1, y + 1, w - 2, h - 2, c) }
}
func label(
  _ text: String, _ x: Double, _ y: Double, _ size: Double, _ c: Int,
  _ weight: NSFont.Weight = .medium, center: Bool = false, maxWidth: Double? = nil
) {
  let base = NSFont.systemFont(ofSize: size, weight: weight)
  let font =
    NSFont(descriptor: base.fontDescriptor.withDesign(.rounded) ?? base.fontDescriptor, size: size)
    ?? base
  let attr: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color(c)]
  let w = center ? (text as NSString).size(withAttributes: attr).width / 2 : 0
  if let maxWidth, center && w * 2 > maxWidth {
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.saveGState()
    ctx.translateBy(x: x, y: y)
    ctx.scaleBy(x: maxWidth / (2 * w), y: 1)
    (text as NSString).draw(at: NSPoint(x: -w, y: 0), withAttributes: attr)
    ctx.restoreGState()
  } else {
    (text as NSString).draw(at: NSPoint(x: x - w, y: y), withAttributes: attr)
  }
}
func sprite(_ rows: [String], _ palette: [Character: Int], _ x: Int, _ y: Int, scale: Int = 1) {
  for (iy, row) in rows.enumerated() {
    for (ix, ch) in row.enumerated() {
      if let c = palette[ch] { pixel(x + ix * scale, y + iy * scale, scale, scale, c) }
    }
  }
}
func heading(_ x: Int, _ y: Int) {
  let glyphs: [Character: [Int]] = [
    "W": [17, 17, 17, 21, 21, 21, 10], "A": [14, 17, 17, 31, 17, 17, 17],
    "T": [31, 4, 4, 4, 4, 4, 4], "E": [31, 16, 16, 30, 16, 16, 31],
    "R": [30, 17, 17, 30, 20, 18, 17], "S": [15, 16, 16, 14, 1, 1, 30],
    "H": [17, 17, 17, 31, 17, 17, 17], "L": [16, 16, 16, 16, 16, 16, 31],
    "F": [31, 16, 16, 30, 16, 16, 16],
  ]
  for shadow in [true, false] {
    for (i, ch) in "WATER SHELF".enumerated() {
      guard let g = glyphs[ch] else { continue }
      for (j, row) in g.enumerated() {
        for k in 0..<5 where row & (16 >> k) != 0 {
          pixel(
            x + i * 12 + k * 2, y + j * 2 + (shadow ? 2 : 0), 2, 2,
            shadow ? 0x552841 : (j == 6 ? 0xffca85 : 0xffedbc))
        }
      }
    }
  }
}

func glint(_ x: Int, _ y: Int, _ c: Int) {
  pixel(x - 2, y, 5, 1, c)
  pixel(x, y - 2, 1, 5, c)
}

func plant(_ x: Int, _ y: Int, _ flip: Int = 1, length: Int = 24) {
  for i in 0..<length {
    let xx = x + Int(sin(Double(i) * 0.26) * 2)
    pixel(xx, y + i, 1, 1, 0x354542)
    if i % 4 == 0 {
      let side = (i % 8 == 0 ? 1 : -1) * flip
      let left = side == 1 ? xx : xx - 5
      box(left, y + i, 6, 4, 0x173339, 1)
      pixel(left + 1, y + i, 4, 2, i % 3 == 0 ? 0x69aa67 : 0x3f8964)
      pixel(left + 2, y + i, 2, 1, 0xa6cf6f)
      pixel(xx + side * 4, y + i + 3, 2, 2, 0x285356)
    }
  }
}

// Keep the millilitre level independent of the animated surface highlight.
func vessel(
  _ amount: Double, _ x: Int, _ base: Int, _ tick: Int, open: Bool = false, kind: Vessel? = nil
) {
  if amount <= 0 && kind == nil {
    pixel(x - 6, base - 1, 12, 1, 0x92604f)
    return
  }
  let v = kind ?? Vessel.forAmount(amount)
  let shape = v.shape
  let h = shape.height
  let top = base - h
  let cork = v == .bottle || v == .flask
  let rim = (v == .pail || v == .tank) ? gold : 0xbff6eb
  let level = shape.surface(amount)
  let water = Int(level)
  if v == .teacup || v == .jug {
    let ax = x + (v == .jug ? 8 : 10)
    box(ax, top + 2, 12, 13, ink)
    box(ax + 1, top + 3, 10, 11, 0x8bcabc)
    box(ax + 3, top + 5, 6, 7, 0x452b38)
  }
  if v == .spoon {
    box(x + 7, top - 2, 14, 4, ink, 1)
    pixel(x + 8, top - 1, 12, 2, 0xffc372)
  }
  if v == .pail {
    box(x - 16, top - 7, 32, 14, ink)
    box(x - 15, top - 6, 30, 13, 0xdc9853)
    box(x - 13, top - 4, 26, 12, 0x4a2e38)
  }
  for (j, w) in shape.widths.enumerated() {
    let yy = top + j
    pixel(x - w - 1, yy, 2 * w + 2, 1, 0x1d192e)
    pixel(x - w, yy, 2 * w, 1, 0x82b6bd)
    pixel(x - w + 1, yy, 2 * w - 3, 1, 0x375369)
    pixel(x - w + 2, yy, 2 * w - 6, 1, 0x506e7d)
    if j >= water && j < shape.bottom {
      let start = max(Double(j), level)
      let thickness = Double(j + 1) - start
      let c =
        j == water
        ? 0xb0fff1 : (j < water + 3 ? 0x54ecdb : (j < (water + h) / 2 ? 0x24c5cf : 0x1999c0))
      color(c).setFill()
      NSRect(
        x: Double(x - w + 1), y: Double(top) + start, width: Double(2 * w - 2), height: thickness
      ).fill()
      if j > water {
        pixel(x + w - 4, yy, 3, 1, 0x177b9f)
        pixel(x - w + 1, yy, 1, 1, 0x78ece8)
      }
    }
    if (j > 2 && j < h / 2) || (j > h / 2 + 2 && j < h - 5) {
      pixel(x - w + 2, yy, 1, 1, 0xd8fff4)
      if w > 8 && j < h / 2 { pixel(x - w + 3, yy, 1, 1, 0x9adbd8) }
    }
  }
  // Actual quarter-volume graduations, not equally spaced decorative stripes.
  for q in 1...3 {
    let line = shape.surface(shape.capacity * Double(q) / 4)
    let w = shape.widths[Int(line)]
    let len = q == 2 ? 4 : 2
    color(0xd3efe6).setFill()
    NSRect(x: Double(x + w - 1 - len), y: Double(top) + line - 0.3, width: Double(len), height: 0.6)
      .fill()
  }
  let w = shape.widths[0]
  pixel(x - w - 2, top - 1, w * 2 + 4, 4, ink)
  pixel(x - w - 1, top, w * 2 + 2, 2, rim)
  pixel(x - w + 3, top + 1, w * 2 - 5, 1, 0x609699)
  pixel(x - w + 1, top, 3, 1, 0xffffff)
  if cork && !open {
    box(x - w, top - 5, w * 2, 5, ink, 1)
    pixel(x - w + 1, top - 4, 2 * w - 2, 4, 0xb2613e)
    pixel(x - w + 1, top - 4, 2 * w - 2, 1, 0xffcb74)
    pixel(x + 1, top - 3, 1, 2, 0x824134)
    pixel(x - w - 1, top + 5, 2 * w + 2, 2, 0xec9450)
    pixel(x + 2, top + 6, 3, 4, 0xffd57c)
  }
  if h - water > 5 {
    for i in 0..<3 {
      let row = h - 3 - ((tick / 2 + i * 7) % max(1, h - water - 3))
      pixel(x - 3 + 3 * i, top + row, 1, 1, 0xaffff3)
    }
  }
  if open {
    // Fall through the mouth and stop at the actual waterline. Droplets travel down.
    let distance = max(0, Int(level.rounded()))
    for j in 0..<distance {
      pixel(x - 1, top + j, 2, 1, 0x31cddd)
      if (tick * 3 - top - j + 99) % 7 < 3 { pixel(x, top + j, 1, 1, 0xe1fffa) }
    }
    if level < Double(shape.bottom) - 1 {
      let width = shape.widths[water] - 2
      let rad = min(width, 1 + (tick % 5) * 2)
      for d in [-1, 1] {
        pixel(x + d * rad, top + water, 1, 1, 0xffffff)
        if tick % 5 < 3 {
          pixel(x + d * min(width, 2 + tick % 3), top + water - 1 - tick % 3, 1, 1, 0x8bfded)
        }
      }
    }
  }
  if v == .vial {
    pixel(x - 9, base - 1, 18, 2, ink)
    pixel(x - 8, base - 1, 16, 1, 0x85d0db)
  }
  let foot = shape.widths.last!
  pixel(x - foot, base - 1, 2 * foot, 1, 0x96e5e2)
  pixel(x - foot, base, 2 * foot, 1, ink)
}
