import SpriteKit

enum Tile: UInt8 { case void, floor, wall, door, crate }

enum RoomType { case start, combat, treasure, shop, shrine, boss, portal }

enum Dir: Int, CaseIterable {
    case up, down, left, right
    var dx: Int { [0, 0, -1, 1][rawValue] }
    var dy: Int { [1, -1, 0, 0][rawValue] }
    var opposite: Dir { [Dir.down, .up, .right, .left][rawValue] }
}

final class Room {
    let id: Int
    let gx: Int
    let gy: Int
    var type: RoomType
    var x0 = 0, y0 = 0, w = 0, h = 0
    var links: Set<Dir> = []
    var doors: [(Int, Int)] = []
    var cleared = false
    var visited = false
    var wavesLeft = 0
    var tookDamage = false
    /// Torn open by a rift shift (RiftShift.swift): the room fills with foes again; nil when it isn't a breach.
    var breach: BreachKind?

    init(id: Int, gx: Int, gy: Int, type: RoomType) {
        self.id = id; self.gx = gx; self.gy = gy; self.type = type
    }

    var isCombat: Bool { type == .combat || type == .boss }
    var center: CGPoint {
        CGPoint(x: (CGFloat(x0) + CGFloat(w) / 2) * K.tile, y: (CGFloat(y0) + CGFloat(h) / 2) * K.tile)
    }
    func contains(_ tx: Int, _ ty: Int) -> Bool { tx >= x0 && tx < x0 + w && ty >= y0 && ty < y0 + h }
    func containsInner(_ tx: Int, _ ty: Int) -> Bool { tx >= x0 + 1 && tx <= x0 + w - 2 && ty >= y0 + 1 && ty <= y0 + h - 2 }
    func worldPoint(_ fx: CGFloat, _ fy: CGFloat) -> CGPoint {
        CGPoint(x: (CGFloat(x0) + CGFloat(w) * fx) * K.tile, y: (CGFloat(y0) + CGFloat(h) * fy) * K.tile)
    }
}

final class Level {
    let w: Int
    let h: Int
    let biome: Int
    var tiles: [Tile]
    var roomIndex: [Int16]
    var rooms: [Room] = []

    init(w: Int, h: Int, biome: Int) {
        self.w = w; self.h = h; self.biome = biome
        tiles = Array(repeating: .void, count: w * h)
        roomIndex = Array(repeating: -1, count: w * h)
    }

    func idx(_ x: Int, _ y: Int) -> Int { y * w + x }
    func inBounds(_ x: Int, _ y: Int) -> Bool { x >= 0 && y >= 0 && x < w && y < h }
    func tile(_ x: Int, _ y: Int) -> Tile { inBounds(x, y) ? tiles[idx(x, y)] : .void }
    func set(_ x: Int, _ y: Int, _ t: Tile) { if inBounds(x, y) { tiles[idx(x, y)] = t } }
    func solid(_ x: Int, _ y: Int) -> Bool { tile(x, y) != .floor }

    func tileCoord(_ p: CGPoint) -> (Int, Int) { (Int(floor(p.x / K.tile)), Int(floor(p.y / K.tile))) }
    func solidAt(_ p: CGPoint) -> Bool { let (x, y) = tileCoord(p); return solid(x, y) }
    func center(_ x: Int, _ y: Int) -> CGPoint { CGPoint(x: (CGFloat(x) + 0.5) * K.tile, y: (CGFloat(y) + 0.5) * K.tile) }

    func room(at p: CGPoint) -> Room? {
        let (x, y) = tileCoord(p)
        guard inBounds(x, y) else { return nil }
        let r = Int(roomIndex[idx(x, y)])
        return r >= 0 ? rooms[r] : nil
    }

    func collides(_ p: CGPoint, _ r: CGFloat) -> Bool {
        let x0 = Int(floor((p.x - r) / K.tile)), x1 = Int(floor((p.x + r) / K.tile))
        let y0 = Int(floor((p.y - r) / K.tile)), y1 = Int(floor((p.y + r) / K.tile))
        for y in y0...y1 { for x in x0...x1 where solid(x, y) { return true } }
        return false
    }

    /// Axis-separated movement against the tile grid. Returns whether x / y were blocked.
    @discardableResult
    func move(_ pos: inout CGPoint, radius r: CGFloat, by d: CGPoint) -> (Bool, Bool) {
        var hitX = false, hitY = false
        let steps = max(1, Int(ceil(max(abs(d.x), abs(d.y)) / (K.tile * 0.4))))
        let sx = d.x / CGFloat(steps), sy = d.y / CGFloat(steps)
        for _ in 0..<steps {
            if sx != 0 && !hitX {
                let np = CGPoint(x: pos.x + sx, y: pos.y)
                if collides(np, r) { hitX = true } else { pos = np }
            }
            if sy != 0 && !hitY {
                let np = CGPoint(x: pos.x, y: pos.y + sy)
                if collides(np, r) { hitY = true } else { pos = np }
            }
        }
        return (hitX, hitY)
    }

    func randomFloor(in room: Room, awayFrom avoid: CGPoint, minDist: CGFloat, margin: Int = 1) -> CGPoint {
        var g = SystemRandomNumberGenerator()
        return randomFloor(in: room, awayFrom: avoid, minDist: minDist, margin: margin, using: &g)
    }

    /// Seeded runs pass their generator so foes appear in the same spots (unless the player stands there).
    func randomFloor<G: RandomNumberGenerator>(in room: Room, awayFrom avoid: CGPoint, minDist: CGFloat, margin: Int = 1,
                                               using g: inout G) -> CGPoint {
        for _ in 0..<60 {
            let x = Int.random(in: (room.x0 + margin)...(room.x0 + room.w - 1 - margin), using: &g)
            let y = Int.random(in: (room.y0 + margin)...(room.y0 + room.h - 1 - margin), using: &g)
            guard tile(x, y) == .floor else { continue }
            let p = center(x, y)
            if p.dist(avoid) >= minDist { return p }
        }
        return room.center
    }
}

// MARK: - Generation

enum DungeonGenerator {
    static let N = 6
    static let S = 26
    static let margin = 2

    static func generate(stage: Int, floor: Int, biome: Int, seed: UInt64) -> Level {
        var rng = SeededRNG(seed: seed)
        for _ in 0..<300 {
            if let l = attempt(stage: stage, floor: floor, biome: biome, rng: &rng) { return l }
        }
        // Extremely unlikely; fall back to a minimal deterministic layout.
        var fallback = SeededRNG(seed: 1)
        return attempt(stage: stage, floor: floor, biome: biome, rng: &fallback, forceSimple: true)!
    }

    private static func attempt(stage: Int, floor: Int, biome: Int, rng: inout SeededRNG, forceSimple: Bool = false) -> Level? {
        let core = stage == 3
        let isBoss = core || floor == 5
        var slots = Array(repeating: Array(repeating: nil as Room?, count: N), count: N)
        var rooms: [Room] = []

        func add(_ gx: Int, _ gy: Int, _ t: RoomType) -> Room {
            let r = Room(id: rooms.count, gx: gx, gy: gy, type: t)
            rooms.append(r)
            slots[gx][gy] = r
            return r
        }
        func link(_ a: Room, _ b: Room, _ d: Dir) { a.links.insert(d); b.links.insert(d.opposite) }
        func free(_ x: Int, _ y: Int) -> Bool { x >= 0 && y >= 0 && x < N && y < N && slots[x][y] == nil }

        let combats = forceSimple ? 1 : (core ? 0 : (isBoss ? 3 : 4 + Int.random(in: 0...1, using: &rng)))
        var cur = add(Int.random(in: 1...(N - 2), using: &rng), Int.random(in: 1...(N - 2), using: &rng), .start)
        var main = [cur]
        for i in 0...combats {
            let end = i == combats
            let dirs = Dir.allCases.shuffled(using: &rng).filter { free(cur.gx + $0.dx, cur.gy + $0.dy) }
            guard let d = dirs.first else { return nil }
            let r = add(cur.gx + d.dx, cur.gy + d.dy, end ? (isBoss ? .boss : .portal) : .combat)
            link(cur, r, d)
            main.append(r)
            cur = r
        }

        var branches: [RoomType] = []
        if !core && !forceSimple {
            branches.append(.treasure)
            if stage > 0 || floor > 1 { branches.append(.shop) }
            if Bool.random(using: &rng) { branches.append(.shrine) }
            if !isBoss && Bool.random(using: &rng) { branches.append(.combat) }
        }
        for t in branches {
            var placed = false
            let hosts = main.dropLast().shuffled(using: &rng)
            for host in hosts {
                if t == .combat && host.type == .start { continue }
                let dirs = Dir.allCases.shuffled(using: &rng).filter { free(host.gx + $0.dx, host.gy + $0.dy) }
                if let d = dirs.first {
                    let r = add(host.gx + d.dx, host.gy + d.dy, t)
                    link(host, r, d)
                    placed = true
                    break
                }
            }
            if !placed && t == .treasure { return nil }
        }

        // Sizes (odd, so each room has a center tile)
        for r in rooms {
            switch r.type {
            case .start: (r.w, r.h) = (11, 11)
            case .combat: r.w = [13, 15, 17].randomElement(using: &rng)!; r.h = [13, 15].randomElement(using: &rng)!
            case .treasure, .shrine: (r.w, r.h) = (11, 11)
            case .shop: (r.w, r.h) = (13, 11)
            case .portal: (r.w, r.h) = (9, 9)
            case .boss: (r.w, r.h) = (21, 19)
            }
            let cx = margin + r.gx * S + S / 2
            let cy = margin + r.gy * S + S / 2
            r.x0 = cx - r.w / 2
            r.y0 = cy - r.h / 2
        }

        let size = N * S + margin * 2
        let level = Level(w: size, h: size, biome: biome)
        level.rooms = rooms

        for r in rooms {
            for y in r.y0..<(r.y0 + r.h) {
                for x in r.x0..<(r.x0 + r.w) {
                    level.set(x, y, .floor)
                    level.roomIndex[level.idx(x, y)] = Int16(r.id)
                }
            }
        }

        // Corridors (3 tiles wide) and door positions
        for a in rooms {
            for d in a.links where d == .right || d == .up {
                guard let b = slots[a.gx + d.dx][a.gy + d.dy] else { continue }
                if d == .right {
                    let cy = a.y0 + a.h / 2
                    let xs = a.x0 + a.w, xe = b.x0 - 1
                    for x in xs...xe { for y in (cy - 1)...(cy + 1) { level.set(x, y, .floor) } }
                    for y in (cy - 1)...(cy + 1) { a.doors.append((xs, y)); b.doors.append((xe, y)) }
                } else {
                    let cx = a.x0 + a.w / 2
                    let ys = a.y0 + a.h, ye = b.y0 - 1
                    for y in ys...ye { for x in (cx - 1)...(cx + 1) { level.set(x, y, .floor) } }
                    for x in (cx - 1)...(cx + 1) { a.doors.append((x, ys)); b.doors.append((x, ye)) }
                }
            }
        }

        // Obstacles
        for r in rooms where r.type == .combat { decorate(r, level, &rng) }
        for r in rooms where r.type == .boss {
            for (fx, fy) in [(0.25, 0.28), (0.75, 0.28), (0.25, 0.72), (0.75, 0.72)] {
                let px = r.x0 + Int(Double(r.w) * fx) - 1, py = r.y0 + Int(Double(r.h) * fy) - 1
                for y in py...(py + 1) { for x in px...(px + 1) { level.set(x, y, .wall) } }
            }
        }

        // Walls around every floor tile
        var walls: [(Int, Int)] = []
        for y in 0..<level.h {
            for x in 0..<level.w where level.tile(x, y) == .void {
                var near = false
                for oy in -1...1 { for ox in -1...1 where level.tile(x + ox, y + oy) == .floor { near = true } }
                if near { walls.append((x, y)) }
            }
        }
        for (x, y) in walls { level.set(x, y, .wall) }
        return level
    }

    private static func decorate(_ r: Room, _ level: Level, _ rng: inout SeededRNG) {
        let cx = r.x0 + r.w / 2, cy = r.y0 + r.h / 2
        func nearCenter(_ x: Int, _ y: Int) -> Bool { abs(x - cx) <= 2 && abs(y - cy) <= 2 }

        let pillarCount = Int.random(in: 1...4, using: &rng)
        for _ in 0..<pillarCount {
            let px = Int.random(in: (r.x0 + 2)...(r.x0 + r.w - 4), using: &rng)
            let py = Int.random(in: (r.y0 + 2)...(r.y0 + r.h - 4), using: &rng)
            var ok = true
            for y in (py - 1)...(py + 2) {
                for x in (px - 1)...(px + 2) where level.tile(x, y) != .floor || nearCenter(x, y) { ok = false }
            }
            if ok { for y in py...(py + 1) { for x in px...(px + 1) { level.set(x, y, .wall) } } }
        }

        let crates = Int.random(in: 2...7, using: &rng)
        for _ in 0..<crates {
            let x = Int.random(in: (r.x0 + 1)...(r.x0 + r.w - 2), using: &rng)
            let y = Int.random(in: (r.y0 + 1)...(r.y0 + r.h - 2), using: &rng)
            guard level.tile(x, y) == .floor, !nearCenter(x, y) else { continue }
            level.set(x, y, .crate)
        }
    }
}
