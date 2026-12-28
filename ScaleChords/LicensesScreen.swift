import SwiftUI

/// The SoundFont's license requires its notices to ship with the app.
struct LicensesScreen: View {
    private var text: String {
        Bundle.main.url(forResource: "SoundFontLicense", withExtension: "txt")
            .flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? "License file missing."
    }

    var body: some View {
        ScrollView {
            Text(text)
                .font(.footnote)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
        .navigationTitle("Sound Licenses")
    }
}
