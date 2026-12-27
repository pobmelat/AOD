import SwiftUI
import UIKit

@main
struct AODApp: App {
    @UIApplicationDelegateAdaptor(AODAppDelegate.self) private var appDelegate
    @AppStorage("appLanguage") private var appLanguage = "system"

    var body: some Scene {
        WindowGroup {
            ClockScreen()
                .preferredColorScheme(.dark)
                .environment(\.locale, AODLocalization.locale(for: appLanguage))
        }
    }
}

enum AODLocalization {
    static func string(_ key: String) -> String {
        let language = UserDefaults.standard.string(forKey: "appLanguage") ?? "system"
        guard language != "system",
              let path = Bundle.main.path(forResource: language, ofType: "lproj"),
              let bundle = Bundle(path: path) else {
            return NSLocalizedString(key, comment: "")
        }
        return bundle.localizedString(forKey: key, value: nil, table: "Localizable")
    }

    static func locale(for language: String) -> Locale {
        language == "system" ? .autoupdatingCurrent : Locale(identifier: language)
    }

    static var locale: Locale {
        locale(for: UserDefaults.standard.string(forKey: "appLanguage") ?? "system")
    }
}

@MainActor
final class AODAppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        UserDefaults.standard.bool(forKey: OrientationController.preferenceKey)
            ? .allButUpsideDown
            : .landscape
    }
}

@MainActor
enum OrientationController {
    static let preferenceKey = "autoRotation"

    static func setAutomaticRotation(_ isEnabled: Bool) {
        UserDefaults.standard.set(isEnabled, forKey: preferenceKey)
        let orientations: UIInterfaceOrientationMask = isEnabled ? .allButUpsideDown : .landscape
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }) else {
            return
        }

        scene.windows.first?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
        scene.requestGeometryUpdate(.iOS(interfaceOrientations: orientations)) { error in
            NSLog("AOD could not change interface orientation: %@", error.localizedDescription)
        }
    }
}

@MainActor
enum NightBrightnessController {
    private static var previousBrightness: CGFloat?
    private static var screen: UIScreen?

    static func dimActiveScreen() {
        guard previousBrightness == nil,
              let activeScene = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first(where: { $0.activationState == .foregroundActive }) else {
            return
        }

        screen = activeScene.screen
        previousBrightness = activeScene.screen.brightness
        activeScene.screen.brightness = 0
    }

    static func restoreBrightness() {
        guard let previousBrightness else { return }
        screen?.brightness = previousBrightness
        self.previousBrightness = nil
        screen = nil
    }
}
