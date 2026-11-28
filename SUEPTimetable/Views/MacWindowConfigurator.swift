import SwiftUI

#if targetEnvironment(macCatalyst)
import UIKit

/// Gives the Catalyst build a comfortable desktop window instead of the
/// narrow iPad-sized window Catalyst picks by default.
struct MacWindowConfigurator: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        WindowProbeView()
    }

    func updateUIView(_ uiView: UIView, context: Context) {}
}

private final class WindowProbeView: UIView {
    private var configured = false

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard window != nil else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
            self?.applyDesktopGeometry()
        }
    }

    private func applyDesktopGeometry() {
        guard !configured else { return }
        guard let scene = window?.windowScene
            ?? UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first
        else { return }
        configured = true

        scene.sizeRestrictions?.minimumSize = CGSize(width: 900, height: 680)
        scene.sizeRestrictions?.maximumSize = CGSize(width: 1600, height: 1200)

        let frame = CGRect(x: 120, y: 110, width: 1000, height: 740)
        let preferences = UIWindowScene.GeometryPreferences.Mac(systemFrame: frame)
        scene.requestGeometryUpdate(preferences) { _ in }
    }
}
#endif
