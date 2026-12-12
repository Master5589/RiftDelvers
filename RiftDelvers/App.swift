import SwiftUI
import SpriteKit
import UIKit

@main
struct RiftDelversApp: App {
    var body: some Scene {
        WindowGroup {
            GameContainerView()
                .ignoresSafeArea()
                .statusBarHidden(true)
                .persistentSystemOverlays(.hidden)
                .defersSystemGestures(on: .all)
        }
    }
}

struct GameContainerView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> GameViewController { GameViewController() }
    func updateUIViewController(_ vc: GameViewController, context: Context) {}
}

final class GameViewController: UIViewController {
    private var presented = false

    override func loadView() {
        let v = SKView()
        v.isMultipleTouchEnabled = true
        v.ignoresSiblingOrder = true
        v.preferredFramesPerSecond = 60
        view = v
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        Layout.safe = view.safeAreaInsets
        guard !presented, view.bounds.width > 0, let sk = view as? SKView else { return }
        presented = true
        Save.start()
        Audio.shared.start()
        GameCenter.authenticate()
        if Debug.virtualPad { Gamepad.shared.connectVirtualPad() }
        let scene = Debug.initialScene(size: view.bounds.size)
        scene.scaleMode = .resizeFill
        sk.presentScene(scene)
    }

    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }
    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { .all }
}
