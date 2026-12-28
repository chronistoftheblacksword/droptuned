import SwiftUI

@main
struct ScaleChordsApp: App {
    @State private var model = NeckModel()
    @State private var player = NotePlayer()

    var body: some Scene {
        WindowGroup {
            NeckScreen(model: model, player: player)
        }
    }
}
