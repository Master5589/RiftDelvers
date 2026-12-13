// Draws the app icon: swift Tools/MakeIcon.swift RiftDelvers/Assets.xcassets/AppIcon.appiconset/AppIcon.png
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// 64x64 pixel art, scaled 16x to 1024. A dungeon map torn along a jagged diagonal: the lower-right half
// has shifted away, and the rift glows through the tear with an eye looking out.
let N = 64
typealias Px = UInt32  // 0xRRGGBB, 0 = clear (we never use pure black)
var map = [Px](repeating: 0, count: N * N)
func set(_ b: inout [Px], _ x: Int, _ y: Int, _ c: Px) { if x >= 0 && y >= 0 && x < N && y < N { b[y * N + x] = c } }
func rect(_ b: inout [Px], _ x: Int, _ y: Int, _ w: Int, _ h: Int, _ c: Px) { for j in y..<y+h { for i in x..<x+w { set(&b, i, j, c) } } }

let outline: Px = 0x110e1a, wall: Px = 0x4a4466, wallHi: Px = 0x6a6290, floorA: Px = 0x2c2840, floorB: Px = 0x25223a
let corridor: Px = 0x2a2640

func room(_ x: Int, _ y: Int, _ w: Int, _ h: Int, floor: Px? = nil) {
    rect(&map, x - 1, y - 1, w + 2, h + 2, outline)
    rect(&map, x, y, w, h, wall)
    rect(&map, x, y, w, 1, wallHi)
    for j in (y + 2)..<(y + h - 1) { for i in (x + 1)..<(x + w - 1) {
        set(&map, i, j, floor ?? (((i / 2) + (j / 2)) % 2 == 0 ? floorA : floorB))
    } }
}
func hall(_ x: Int, _ y: Int, _ w: Int, _ h: Int) {
    rect(&map, x - 1, y - 1, w + 2, h + 2, outline)
    rect(&map, x, y, w, h, corridor)
}

// corridors first, rooms on top
hall(10, 13, 40, 3); hall(13, 10, 3, 44); hall(46, 12, 3, 40); hall(14, 46, 34, 3); hall(28, 26, 3, 22); hall(14, 30, 34, 3)
room(5, 5, 15, 13)          // top-left
room(39, 6, 15, 12)         // top-right
room(22, 22, 15, 14)        // centre
room(6, 38, 14, 15)         // bottom-left
room(40, 40, 15, 14, floor: 0x5a1a5a)   // bottom-right: the breach
room(23, 43, 12, 10)

// details: a chest, a shrine, the exit portal, breach foes
rect(&map, 10, 10, 4, 3, 0xf2c94c); rect(&map, 10, 10, 4, 1, 0xffe58a); rect(&map, 11, 11, 2, 1, 0x8a5a1a)
rect(&map, 45, 10, 3, 4, 0xe0384a); rect(&map, 46, 9, 1, 1, 0xffb3bd)
for (dx, dy) in [(0, -2), (1, -2), (-1, -1), (2, -1), (-1, 0), (2, 0), (0, 1), (1, 1)] { set(&map, 12 + dx, 46 + dy, 0xc77dff) }
set(&map, 12, 45, 0xffffff); set(&map, 13, 45, 0xe8d8ff)
for (x, y) in [(44, 45), (50, 47), (46, 50)] { rect(&map, x, y, 2, 2, 0xff5ad8); set(&map, x, y, 0xffe0fa) }
// the delver: a small hooded figure with a lantern, in the centre room
rect(&map, 15, 10, 3, 4, 0x3d6bd6); rect(&map, 15, 9, 3, 1, 0x2a4a9a); set(&map, 16, 11, 0x7ef0ff); set(&map, 15, 14, 0x1a1a2a); set(&map, 17, 14, 0x1a1a2a)
set(&map, 18, 12, 0xffd060); set(&map, 18, 11, 0x8a6a2a)

// tear: points with x + y > c(u) are the shifted half
func cut(_ x: Int, _ y: Int) -> Int {
    let u = x - y + 64
    let zig = [0, 1, 2, 2, 1, 0, -1, -2, -2, -1][(u / 3) % 10]
    return 64 + zig
}
func sideB(_ x: Int, _ y: Int) -> Bool { x + y > cut(x, y) }
let shift = 4

var out = [Px](repeating: 0, count: N * N)
var gap = [Bool](repeating: false, count: N * N)
for y in 0..<N { for x in 0..<N {
    if !sideB(x, y) { out[y * N + x] = map[y * N + x]; continue }
    let sx = x - shift, sy = y - shift
    if sx >= 0 && sy >= 0 && sideB(sx, sy) { out[y * N + x] = map[sy * N + sx] }
    else if sx >= 0 && sy >= 0 { gap[y * N + x] = true }
    else { out[y * N + x] = 0 }
} }

// the eye: a lens punched open at the middle of the tear
let ex = 34, ey = 34
func inLens(_ x: Int, _ y: Int, _ a: Double, _ b: Double) -> Bool {
    let dx = Double(x - ex) / a, dy = Double(y - ey) / b
    return dx * dx + dy * dy <= 1
}
for y in 0..<N { for x in 0..<N where inLens(x, y, 12, 8) { gap[y * N + x] = true; out[y * N + x] = 0 } }

// glow colours by distance to the nearest non-gap pixel
func distToEdge(_ x: Int, _ y: Int) -> Int {
    for r in 1...6 { for j in -r...r { for i in -r...r where abs(i) == r || abs(j) == r {
        let xx = x + i, yy = y + j
        if xx >= 0 && yy >= 0 && xx < N && yy < N && !gap[yy * N + xx] { return r }
    } } }
    return 7
}
for y in 0..<N { for x in 0..<N where gap[y * N + x] {
    let d = distToEdge(x, y)
    out[y * N + x] = d <= 1 ? 0xb02aa8 : d == 2 ? 0xff5ad8 : d == 3 ? 0xff9ae8 : 0xffe0fa
} }
// spill: map pixels next to the tear pick up its light
func blend(_ a: Px, _ b: Px, _ t: Double) -> Px {
    func ch(_ v: Px, _ s: Px) -> Double { Double((v >> s) & 0xff) }
    let r = ch(a, 16) * (1 - t) + ch(b, 16) * t, g = ch(a, 8) * (1 - t) + ch(b, 8) * t, bl = ch(a, 0) * (1 - t) + ch(b, 0) * t
    return (Px(r) << 16) | (Px(g) << 8) | Px(bl)
}
var lit = out
for y in 0..<N { for x in 0..<N where !gap[y * N + x] && out[y * N + x] != 0 {
    var near = 9
    for j in -3...3 { for i in -3...3 {
        let xx = x + i, yy = y + j
        if xx >= 0 && yy >= 0 && xx < N && yy < N && gap[yy * N + xx] { near = min(near, max(abs(i), abs(j))) }
    } }
    if near <= 3 { lit[y * N + x] = blend(out[y * N + x], 0xff5ad8, [0, 0.45, 0.28, 0.14][near]) }
} }
out = lit

// the eye itself
for y in 0..<N { for x in 0..<N {
    if inLens(x, y, 9, 5.6) { out[y * N + x] = inLens(x, y, 7.6, 4.3) ? 0xfff4fd : 0x8a1a7a }
} }
for y in (ey - 4)...(ey + 4) { for x in (ex - 4)...(ex + 4) {
    let d = Double((x - ex) * (x - ex) + (y - ey) * (y - ey))
    guard d <= 14, inLens(x, y, 7.6, 4.3) else { continue }
    out[y * N + x] = x == ex ? 0x1a0a20 : (d <= 6 ? 0xb05aff : 0x7a3ac0)
} }
set(&out, ex + 2, ey - 2, 0xffffff); set(&out, ex - 1, ey - 1, 0xe8d0ff)

// background: deep space with motes, under everything clear
for y in 0..<N { for x in 0..<N where out[y * N + x] == 0 {
    let t = Double(y) / Double(N)
    out[y * N + x] = blend(0x1c1034, 0x0b0912, t)
} }
var seed: UInt64 = 7
func rnd() -> Int { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Int(seed >> 33) }
for _ in 0..<26 {
    let x = rnd() % N, y = rnd() % N
    if out[y * N + x] != 0 && (map[y * N + x] == 0) && !gap[y * N + x] { out[y * N + x] = [0x6a4aa0, 0xc77dff, 0x7ef0ff, 0xff8ae8][rnd() % 4] }
}
// sparks drifting out of the tear
for (x, y, c) in [(52, 18, 0xff8ae8), (55, 14, 0xffe0fa), (9, 56, 0xff8ae8), (58, 25, 0xff5ad8), (20, 60, 0xff5ad8), (60, 8, 0xffffff)] as [(Int, Int, Px)] {
    set(&out, x, y, c)
}

// write 1024x1024
let S = 16, W = N * S
var bytes = [UInt8](repeating: 255, count: W * W * 4)
for y in 0..<W { for x in 0..<W {
    let c = out[(y / S) * N + x / S], i = (y * W + x) * 4
    bytes[i] = UInt8((c >> 16) & 0xff); bytes[i + 1] = UInt8((c >> 8) & 0xff); bytes[i + 2] = UInt8(c & 0xff); bytes[i + 3] = 255
} }
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: &bytes, width: W, height: W, bitsPerComponent: 8, bytesPerRow: W * 4, space: cs,
                    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
let img = ctx.makeImage()!
let url = URL(fileURLWithPath: CommandLine.arguments[1])
let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, img, nil)
CGImageDestinationFinalize(dest)
print("wrote", url.path)
