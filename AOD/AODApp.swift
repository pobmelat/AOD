import SwiftUI
import UIKit
import AppIntents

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

struct ImportShortcutNamesIntent: AppIntent {
    static let title: LocalizedStringResource = "Actualizar lista de atajos de gauOrdu"
    static let description = IntentDescription("Guarda en gauOrdu los nombres de atajos enviados desde Atajos, uno por línea.")

    @Parameter(title: "Nombres", description: "Un nombre de atajo por línea.")
    var names: String

    func perform() async throws -> some IntentResult {
        UserDefaults.standard.set(names, forKey: "gauOrdu.shortcutNames")
        return .result()
    }
}

enum ShortcutNameList {
    static func parse(_ text: String) -> [String] {
        let names = text
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        return Array(Set(names)).sorted {
            $0.localizedStandardCompare($1) == .orderedAscending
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
        setBrightness(0)
    }

    static func setBrightness(_ brightness: CGFloat) {
        if previousBrightness == nil {
            guard let activeScreen = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first(where: { $0.activationState == .foregroundActive })?.screen else {
                return
            }
            screen = activeScreen
            previousBrightness = activeScreen.brightness
        }

        screen?.brightness = min(max(brightness, 0), 1)
    }

    static func restoreBrightness() {
        guard let previousBrightness else { return }
        screen?.brightness = previousBrightness
        self.previousBrightness = nil
        screen = nil
    }
}
