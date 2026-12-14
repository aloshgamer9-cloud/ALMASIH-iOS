import SwiftUI

@main
struct ALMASIHApp: App {
    var body: some Scene {
        WindowGroup {
            SubscriptionGateView()
                .preferredColorScheme(.dark)
        }
    }
}
