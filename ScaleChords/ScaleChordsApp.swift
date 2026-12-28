import SwiftUI

@main
struct ScaleChordsApp: App {
    @State private var model = NeckModel()
    @State private var player = NotePlayer()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            NeckScreen(model: model, player: player)
        }
        // Here it means all windows, so on an iPad one hidden window does not silence another.
        .onChange(of: scenePhase) {
            if scenePhase == .background { player.suspend() }
        }
    }
}
