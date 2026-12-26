import SwiftUI

@main
struct AODApp: App {
    var body: some Scene {
        WindowGroup {
            ClockScreen()
                .preferredColorScheme(.dark)
        }
    }
}
