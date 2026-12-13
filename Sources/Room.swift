import AppKit

// Pip, a river otter in a red neckerchief. The paws and face move independently.
func otter(_ x: Int, _ y: Int, _ t: Int, working: Bool = false, happy: Bool = false, scale: Int = 1)
{
  let palette: [Character: Int] = [
    "#": 0x291a28, "s": 0x713939, "b": 0xb9613c, "c": 0xdc8749, "l": 0xffb568, "p": 0xf99d80,
    "w": 0xffe1ad, "r": 0xc6393d, "o": 0xff6643, "y": 0xffca62,
  ]
  let bounce = happy ? [0, 2, 3, 2, 0][t % 5] : 0
  let bob = working ? [0, 1, 1, 1, 1, 0][t % 6] : (t % 36 > 31 ? 1 : 0)
  let bx = x - 12 * scale
  let by = y - (24 + bounce) * scale
  func part(_ a: [String], _ u: Int, _ v: Int) {
    sprite(a, palette, bx + u * scale, by + v * scale, scale: scale)
  }
  part(
    ["....######", "..##bbbbbs#", ".#bbccbbss#", "#bbssss###.", "#######...."], -3,
    18 - (t / 12) % 2)
  part(
    [
      ".......###########", "......#bbccwwwwccb#", ".....#bbbcwwwwwwcb#", ".....#bbbcwwwwwwcb#",
      ".....#sbbcwwwwwwbb#", ".....#sbbcwwwwwcbb#", "......#sbbcccccbs#", "......#ssbbbbbsss#",
      ".....#bbb######bbb#", ".....#####....#####",
    ], 0, 14)
  part(
    [
      ".....##.....######", "....#oo#####ooooo#", "....#rroroooooorr#", "...#oorr#########",
      "...#rr#", "....##",
    ], 0, 12 + bob)
  part(
    [
      "....####........####", "...#cccc########cccc#", "...#cpsbcllllllcbspc#",
      "...#bsbccccccccccbsb#", "....#bccccccccccccb#", "...#bccccccccccccccb#",
      "..#bbcccccccccccccccb#", "..#bbcccccccccccccccb#", "..#bbccccccwwwwcccccb#",
      "..#bbcppcwwwwwwwwcppb#", "..#bbccccwww##wwwcccb#", "...#bbccwwwwwwwwwwcb#",
      "....#sbbccwwwwwwccbs#", ".....##sbbbbbbbbss##", ".......###########",
    ], 0, bob)
  let eyes = happy ? [".#.", "#.#"] : (t % 39 == 32 ? ["...", "###"] : [".##", ".##"])
  part(eyes, 6, 6 + bob)
  part(eyes, 16, 6 + bob)
  part([".##."], 10, 9 + bob)
  part(happy ? ["#..#", ".##."] : [".....", ".###."], 10, 10 + bob)
  part(["##..", "..##"], 2, 10 + bob)
  part(["..##", "##.."], 18, 10 + bob)
  part([".###.", "#ccc#", "#bbb#", ".###."], 5, happy ? 12 : 16 + bob)
  part(
    [".###.", "#ccc#", "#bbb#", ".###."], working ? 18 : 16,
    happy ? 11 : (working ? 12 + [0, 1, 2, 3, 2, 1][t % 6] : 16 - bob))
  if happy { glint(x + 12 * scale, y - 22 * scale, gold) }
}

func wood(_ x: Int, _ y: Int, _ w: Int, _ h: Int, side: Bool = false) {
  pixel(x, y, w, h, 0x2d1829)
  pixel(x + 1, y + 1, w - 2, h - 2, 0x784036)
  pixel(x + 2, y + 1, w - 4, h - 4, 0xa45739)
  pixel(x + 1, y + 1, w - 2, 1, 0xef9c56)
  pixel(x + 2, y + 2, w - 4, 1, 0xc87340)
  if side {
    pixel(x + 2, y + 1, 1, h - 3, 0xd9864d)
    pixel(x + w - 3, y + 1, 1, h - 2, 0x8e4436)
    for i in stride(from: 5, to: h - 12, by: 19) {
      pixel(x + 4 + i % 3, y + i, 1, 6 + i % 5, 0x8e4436)
    }
  } else {
    for q in stride(from: 1, to: w - 16, by: 14) {
      pixel(x + q, y + 4 + q % 5, 5 + q % 10, 1, 0x864035)
      pixel(x + q + 3, y + 3 + q % 4, 4 + q % 7, 1, 0xbd633d)
    }
  }
}
func lantern(_ x: Int, _ y: Int) {
  pixel(x, 0, 1, y, 0x291f31)
  for i in stride(from: 3, to: y, by: 4) { pixel(x - 1, i, 3, 1, 0x633e46) }
  sprite(
    [
      "....###....", "...#cgc#...", "..#######..", ".#ccgggcc#.", "###########", ".#oyyyyyo#.",
      ".#oywwwyo#.", ".#oywwwyo#.", ".#oywwwyo#.", ".#oyyyyyo#.", ".#ooooooo#.", "###########",
      ".#ccgggcc#.", "..#######..", ".....#.....",
    ], ["#": 0x301f32, "c": 0x97504a, "g": gold, "o": 0xff8836, "y": 0xffcd54, "w": 0xfff4b3],
    x - 5, y)
}
func landscape() {
  for (i, c) in [0x212443, 0x292d52, 0x363663, 0x494376, 0x685285, 0x956189, 0xdd817a, 0xffad77]
    .enumerated()
  {
    pixel(0, i * 7, 396, 7, c)
  }
  for i in 1...60 {
    let x = (i * 131 + i * i * 11) % 394
    let y = (i * 59 + i * i * 2) % 37
    if x < 118 || x > 280 || y < 10 { pixel(x, y, 1, 1, 0xffd293) }
  }
  for (x, y) in [(72, 12), (102, 23), (303, 15), (269, 7), (328, 29), (85, 32)] {
    glint(x, y, cream)
  }
  for i in 0..<2 {
    for u in 0...19 {
      let r = Int(sqrt(100 - pow(Double(u - 10), 2)))
      if i == 0 {
        pixel(333 - r, u + 8, 2 * r, 1, 0xffdf9c)
      } else {
        pixel(337 - r, u + 5, 2 * r, 1, [0x212443, 0x292d52, 0x363663, 0x494376][(u + 5) / 7])
      }
    }
  }
  for i in 0..<12 {
    let x = (i * 131 + 15) % 390
    let y = 34 + i % 4 * 3
    if x > 100 && x < 267 { continue }
    pixel(x, y, 10 + i % 6, 1, 0xe6968d)
    pixel(x + 8, y - 1, 12, 1, 0xe6968d)
  }
  for layer in 0..<3 {
    let c = [0x675078, 0x46375e, 0x2c2846][layer]
    for i in 0..<198 {
      let a = Double(i + layer * 43)
      let h = 16 - layer * 4 + Int(sin(a * 0.15) * 3 + sin(a * 0.067) * 3)
      pixel(i * 2, 56 - h, 2, h, c)
    }
  }
  for i in 0..<42 {
    let x = (i * 73) % 401
    if x > 105 && x < 291 { continue }
    let h = (i * 7) % 20 + 10
    for j in 0..<h {
      let w = (j + j % 6) / 4
      pixel(x - w, 56 - h + j, w * 2 + 1, 1, i % 2 == 0 ? 0x272742 : ink)
    }
  }
  heading(133, 15)
  lantern(49, 14)
  lantern(347, 24)
  for x in [0, 395] {
    let dir = x == 0 ? 1 : -1
    for i in 0..<15 {
      plant(x + dir * (i * 4 + 1), -5, dir, length: max(4, 30 - i * 2 + i % 3 * 4))
    }
  }
}
func room() {
  pixel(0, 0, 396, 309, ink)
  landscape()
  pixel(0, 54, 396, 1, 0x140f22)
  for row in 0..<2 {
    let y = 78 + row * 74
    pixel(0, y, 396, 74, 0x3c2231)
    for i in 0..<20 {
      let x = 8 + i * 19
      pixel(x, y, 18, 58, [0x542e37, 0x502c36, 0x592e36, 0x4c2a35][i % 4])
      pixel(x + 1, y, 1, 58, 0x65353b)
      for j in 0..<4 { pixel(x + 4 + (j * 7 + i * 3) % 12, y + 6 + j * 12, 1, 6 + i % 5, 0x482734) }
    }
    pixel(0, y, 396, 5, 0x341f2e)
    pixel(0, y + 5, 396, 3, 0x432535)
    pixel(0, y + 51, 396, 6, 0x874636)
    pixel(0, y + 52, 396, 1, 0xb46340)
    wood(0, y + 57, 396, 17)
  }
  wood(0, 79, 12, 147, side: true)
  wood(384, 79, 12, 147, side: true)
  for x in [0, 382] {
    for y in [78, 135, 209] {
      wood(x, y, 14, 17)
      box(x + 5, y + 6, 4, 4, 0x673438, 1)
      pixel(x + 6, y + 6, 2, 2, gold)
    }
  }
  for x in [13, 383] {
    plant(x, 80, 1, length: 28)
    plant(x, 154, -1, length: 16)
  }
  pixel(0, 226, 396, 2, 0x130f21)
  pixel(0, 228, 396, 81, 0x242037)
  pixel(0, 281, 396, 1, 0x44354a)
}
