import SwiftUI

@main
struct ScaleChordsApp: App {
    @State private var model = NeckModel()

    var body: some Scene {
        WindowGroup {
            NeckScreen(model: model)
        }
    }
}
