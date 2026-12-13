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
  _ weight: NSFont.Weight = .medium, center: Bool = false
) {
  let base = NSFont.systemFont(ofSize: size, weight: weight)
  let font =
    NSFont(descriptor: base.fontDescriptor.withDesign(.rounded) ?? base.fontDescriptor, size: size)
    ?? base
  let attr: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color(c)]
  let w = center ? (text as NSString).size(withAttributes: attr).width / 2 : 0
  (text as NSString).draw(at: NSPoint(x: x - w, y: y), withAttributes: attr)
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

// Distinct silhouettes. Each profile gives (height, half-width) across the glass.
func vessel(
  _ amount: Double, _ x: Int, _ base: Int, _ tick: Int, fill: Double = 1, open: Bool = false
) {
  if amount == 0 {
    pixel(x - 6, base - 1, 12, 1, 0x92604f)
    return
  }
  let v = Vessel.forAmount(amount)
  var profile: [(Int, Int)]
  var cork = false
  var rim = 0xbff6eb
  switch v {
  case .spoon: profile = [(0, 10), (2, 10), (5, 7), (7, 3)]
  case .shot: profile = [(0, 9), (3, 9), (14, 7), (16, 6)]
  case .teacup: profile = [(0, 14), (3, 14), (12, 12), (18, 8), (19, 7)]
  case .glass: profile = [(0, 12), (2, 12), (25, 9), (27, 8)]
  case .bottle:
    profile = [(0, 5), (7, 5), (12, 11), (30, 11), (32, 9)]
    cork = true
  case .flask:
    profile = [(0, 6), (7, 6), (12, 9), (15, 13), (35, 13), (37, 11)]
    cork = true
  case .jug: profile = [(0, 12), (7, 10), (16, 14), (32, 14), (36, 11)]
  case .pail:
    profile = [(0, 17), (3, 17), (27, 13), (30, 12)]
    rim = gold
  case .tank:
    profile = [(0, 16), (3, 19), (36, 19), (39, 16)]
    rim = gold
  }
  let h = profile.last!.0
  let top = base - h
  let water = h - 2 - Int(Double(h - 4) * min(1, amount / v.capacity) * fill)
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
  for k in 1..<profile.count {
    let (a, l) = profile[k - 1]
    let (b, r) = profile[k]
    for j in a..<b {
      let w = l + (r - l) * (j - a) / (b - a)
      let yy = top + j
      pixel(x - w - 1, yy, 2 * w + 2, 1, 0x1d192e)
      pixel(x - w, yy, 2 * w, 1, 0x82b6bd)
      pixel(x - w + 1, yy, 2 * w - 3, 1, 0x375369)
      pixel(x - w + 2, yy, 2 * w - 6, 1, 0x506e7d)
      if fill > 0 && j >= water && j < h - 1 {
        let c =
          j == water
          ? 0xb0fff1 : (j < water + 3 ? 0x54ecdb : (j < (water + h) / 2 ? 0x24c5cf : 0x1999c0))
        pixel(x - w + 1, yy, 2 * w - 2, 1, c)
        pixel(x + w - 4, yy, 3, 1, j == water ? 0x74e8ed : 0x177b9f)
        pixel(x - w + 1, yy, 1, 1, 0x78ece8)
      }
      if (j > 2 && j < h / 2) || (j > h / 2 + 2 && j < h - 5) {
        pixel(x - w + 2, yy, 1, 1, 0xd8fff4)
        if w > 8 && j < h / 2 { pixel(x - w + 3, yy, 1, 1, 0x9adbd8) }
      }
      if j % 4 == 0 && w > 7 && j > 3 && j < h - 2 { pixel(x + w - 5, yy, 3, 1, 0x9bd6d6) }
    }
  }
  let w = profile[0].1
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
  let foot = profile.last!.1
  pixel(x - foot, base - 1, 2 * foot, 1, 0x96e5e2)
  pixel(x - foot, base, 2 * foot, 1, ink)
}
