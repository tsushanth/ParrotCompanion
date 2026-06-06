import SwiftUI

@main
struct ParrotCompanionApp: App {
    @StateObject private var store = PhraseStore.shared

    init() {
        PhraseStore.shared.seedIfEmpty()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .tint(.orange)
        }
    }
}
