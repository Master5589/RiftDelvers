import SpriteKit

/// Developer launch options, read from environment variables (e.g. `SIMCTL_CHILD_RD_SCREEN=game xcrun simctl launch ...`).
///   RD_SCREEN   = menu | select | game | weapons | enemies | bosses | heroes
///   RD_MODE     = adventure | genesis        RD_HERO = hero id      RD_WEAPON = weapon id
///   RD_STAGE / RD_FLOOR / RD_GOLD = numbers  RD_AUTOPLAY = 1 (bot plays)   RD_GOD = 1 (no damage)
///   RD_PAGE     = page index for galleries
///   RD_VPAD     = 1 (on-screen virtual game controller, to test controller input)
///   RD_BIOME    = biome id for every realm (see Biome: 0 crypt, 1 frost, 2 forge, 3 rift, 4 grotto, 5 ruins, 6 spire)
enum Debug {
    static let env = ProcessInfo.processInfo.environment
    static let autoplay = env["RD_AUTOPLAY"] == "1"
    static let god = env["RD_GOD"] == "1"
    static let virtualPad = env["RD_VPAD"] == "1"

    static func initialScene(size: CGSize) -> SKScene {
        let mode: GameMode = env["RD_MODE"] == "genesis" ? .genesis : .adventure
        switch env["RD_SCREEN"] {
        case "select":
            return HeroSelectScene(size: size, mode: mode)
        case "game":
            let st = RunState(mode: mode, hero: HeroDef.get(env["RD_HERO"] ?? Save.selectedHero))
            if let v = env["RD_STAGE"].flatMap(Int.init) { st.stage = v }
            if let v = env["RD_FLOOR"].flatMap(Int.init) { st.floor = v }
            if let v = env["RD_GOLD"].flatMap(Int.init) { st.gold = v }
            if let w = env["RD_WEAPON"] { st.weapons = [Weapons.get(w)] }
            return GameScene(size: size, state: st)
        case "weapons", "enemies", "bosses", "heroes":
            return ShowcaseScene(size: size, kind: env["RD_SCREEN"]!, page: env["RD_PAGE"].flatMap(Int.init) ?? 0)
        default:
            return GameScene.launchScene(size: size)
        }
    }
}

/// Grid gallery of every weapon / enemy / boss / hero texture, for visual review.
final class ShowcaseScene: MenuBase {
    let kind: String
    let page: Int

    init(size: CGSize, kind: String, page: Int) {
        self.kind = kind
        self.page = page
        super.init(size: size)
        backgroundColor = UIColor(hex: 0x2a2438)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func build() {
        var items: [(SKTexture, String, UIColor)] = []
        switch kind {
        case "weapons": items = Weapons.all.map { ($0.texture, $0.name, $0.rarityColor) }
        case "enemies": items = Enemies.all.map { ($0.texture, $0.name, UIColor.white) }
        case "bosses": items = Enemies.bosses.map { ($0.texture, $0.name, UIColor(hex: 0xff8a8a)) }
        default: items = HeroDef.all.flatMap { [($0.texture, $0.name, UIColor.white), ($0.walkTexture, "walk", UIColor.gray)] }
        }
        let cols = kind == "bosses" ? 4 : (kind == "heroes" ? 6 : 8)
        let perPage = cols * (kind == "bosses" ? 1 : (kind == "heroes" ? 2 : 6))
        let slice = Array(items.dropFirst(page * perPage).prefix(perPage))
        let rows = max(1, Int(ceil(Double(slice.count) / Double(cols))))
        let margin: CGFloat = max(60, Layout.safe.left + 10)
        let cw = (size.width - margin * 2) / CGFloat(cols)
        let ch = (size.height - 40) / CGFloat(rows)
        let title = TextNode("\(kind.uppercased())  \(page * perPage + 1)-\(page * perPage + slice.count) of \(items.count)", size: 10)
        title.position = CGPoint(x: 0, y: size.height / 2 - 14)
        addChild(title)
        for (i, item) in slice.enumerated() {
            let cx = -size.width / 2 + margin + cw * (CGFloat(i % cols) + 0.5)
            let cy = size.height / 2 - 34 - ch * (CGFloat(i / cols) + 0.5)
            let tex = item.0
            let fit = min((cw * 0.85) / tex.size().width, (ch * 0.62) / tex.size().height)
            let s = SKSpriteNode(texture: tex)
            let scale = max(1, floor(fit))
            s.size = CGSize(width: tex.size().width * scale, height: tex.size().height * scale)
            s.position = CGPoint(x: cx, y: cy + 8)
            addChild(s)
            let l = TextNode(item.1, size: 8, color: item.2, wrap: cw - 4)
            l.position = CGPoint(x: cx, y: cy - ch * 0.36)
            addChild(l)
        }
    }
}

// MARK: - Autoplay bot (testing only)

private final class Bot {
    nonisolated(unsafe) static var path: [CGPoint] = []
    nonisolated(unsafe) static var repath: TimeInterval = 0
}

extension GameScene {
    func autoplayTick(_ dt: TimeInterval) {
        guard !gameOver else { return }
        attackPressed = false
        if let e = enemies.filter({ $0.active }).min(by: { $0.pos.dist(player.pos) < $1.pos.dist(player.pos) }) {
            let to = e.pos - player.pos
            let d = to.length
            let n = to.normalized
            moveVec = d > 190 ? n : (d < 110 ? n * -1 : CGPoint(x: -n.y, y: n.x) * 0.8)
            attackHeld = true
            if player.skillCD <= 0 && d < 220 { useSkill() }
            Bot.path.removeAll()
            return
        }
        attackHeld = false
        if let it = nearby {
            switch it.kind {
            case .weaponChest, .rewardChest, .bossChest, .portal:
                attackPressed = true
                return
            default: break
            }
        }
        Bot.repath -= dt
        if Bot.repath <= 0 || Bot.path.isEmpty {
            Bot.repath = 0.6
            Bot.path = botPath()
        }
        while let first = Bot.path.first, first.dist(player.pos) < 14 { Bot.path.removeFirst() }
        moveVec = Bot.path.first.map { ($0 - player.pos).normalized } ?? .zero
    }

    private func botPath() -> [CGPoint] {
        let (sx, sy) = level.tileCoord(player.pos)
        var prev = [Int: Int]()
        var dist = [Int: Int]()
        var queue = [level.idx(sx, sy)]
        dist[queue[0]] = 0
        var head = 0
        while head < queue.count {
            let cur = queue[head]; head += 1
            let x = cur % level.w, y = cur / level.w
            for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
                let nx = x + dx, ny = y + dy
                guard level.inBounds(nx, ny), level.tile(nx, ny) == .floor || level.tile(nx, ny) == .crate else { continue }
                let ni = level.idx(nx, ny)
                if dist[ni] != nil { continue }
                dist[ni] = dist[cur]! + 1
                prev[ni] = cur
                queue.append(ni)
            }
        }
        var goals: [CGPoint] = level.rooms.filter { !$0.visited || ($0.isCombat && !$0.cleared) }.map { $0.center }
        for it in interactables where !it.used {
            switch it.kind {
            case .weaponChest, .rewardChest, .bossChest: goals.append(it.pos)
            default: break
            }
        }
        if goals.isEmpty, let portal = interactables.first(where: { if case .portal = $0.kind { return true }; return false }) {
            goals.append(portal.pos)
        }
        var best: Int?
        var bd = Int.max
        for g in goals {
            let (gx, gy) = level.tileCoord(g)
            guard level.inBounds(gx, gy), let d = dist[level.idx(gx, gy)], d < bd else { continue }
            bd = d
            best = level.idx(gx, gy)
        }
        guard var cur = best else { return [] }
        var out: [CGPoint] = []
        while let p = prev[cur] {
            out.append(level.center(cur % level.w, cur / level.w))
            cur = p
        }
        return out.reversed()
    }
}
