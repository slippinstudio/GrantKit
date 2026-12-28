import SwiftUI

@main
struct GrantKitPlaygroundApp: App {
    var body: some Scene {
        WindowGroup("GrantKit Playground") {
            PlaygroundContentView()
                .frame(minWidth: 940, minHeight: 620)
        }
        .defaultSize(width: 1120, height: 780)
    }
}
