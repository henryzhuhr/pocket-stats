import SwiftUI

@main
struct PocketStats: App {
    var body: some Scene {
        WindowGroup {
            Dashboard().background(LaunchOrientation())
        }
    }
}

// Ask once per new iPad window. Leave subsequent rotations to iPadOS.
private struct LaunchOrientation: UIViewRepresentable {
    final class Anchor: UIView {
        private var requested = false

        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard !requested, traitCollection.userInterfaceIdiom == .pad,
                  let scene = window?.windowScene else { return }
            NotificationCenter.default.removeObserver(self, name: UIScene.didActivateNotification, object: nil)
            if scene.activationState == .foregroundActive {
                preferLandscape()
            } else {
                NotificationCenter.default.addObserver(self, selector: #selector(preferLandscape),
                                                       name: UIScene.didActivateNotification, object: scene)
            }
        }

        @objc private func preferLandscape() {
            guard !requested, let scene = window?.windowScene else { return }
            requested = true
            NotificationCenter.default.removeObserver(self, name: UIScene.didActivateNotification, object: scene)
            scene.requestGeometryUpdate(.iOS(interfaceOrientations: .landscape)) { error in
                #if DEBUG
                print("Landscape preference unavailable: \(error.localizedDescription)")
                #endif
            }
        }
    }

    func makeUIView(context: Context) -> Anchor { Anchor() }
    func updateUIView(_ view: Anchor, context: Context) {}
}
