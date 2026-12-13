import UIKit

/// The few system screens the game shows over SpriteKit: the share sheet and the seed-code prompt.
enum SystemUI {
    private static var base: UIViewController? {
        UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController }.first
    }

    private static var root: UIViewController? {
        var vc = base
        while let shown = vc?.presentedViewController { vc = shown }
        return vc
    }

    /// A system sheet (share, seed prompt, Game Center) covers the game: keys typed there aren't game input.
    static var isShowingSheet: Bool { base?.presentedViewController != nil }

    static func share(_ text: String) {
        guard let root else { return }
        let vc = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        if let pop = vc.popoverPresentationController {   // iPad and Mac show it as a popover
            pop.sourceView = root.view
            pop.sourceRect = CGRect(x: root.view.bounds.midX, y: root.view.bounds.maxY - 40, width: 1, height: 1)
            pop.permittedArrowDirections = .down
        }
        root.present(vc, animated: true)
    }

    /// Asks for a seed code; an empty answer means a new random one.
    static func askSeed(note: String? = nil, _ play: @escaping (UInt64) -> Void) {
        guard let root else { return }
        let alert = UIAlertController(title: "Seed run",
                                      message: note ?? "Everyone who enters the same code plays the same dungeon with the same hero. Seed runs are for practice and sharing: they don't earn gems. Leave it empty for a new code.",
                                      preferredStyle: .alert)
        alert.addTextField { f in
            f.placeholder = "6-letter code"
            f.autocapitalizationType = .allCharacters
            f.autocorrectionType = .no
            f.spellCheckingType = .no
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Play", style: .default) { _ in
            let text = alert.textFields?.first?.text ?? ""
            if text.trimmingCharacters(in: .whitespaces).isEmpty { play(SeedCode.random()); return }
            if let seed = SeedCode.parse(text) { play(seed); return }
            askSeed(note: "\"\(text)\" isn't a seed code. Codes are 6 letters and digits, like K7Q2MX.", play)
        })
        root.present(alert, animated: true)
    }
}
