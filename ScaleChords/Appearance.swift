import SwiftUI

enum Appearance: String, CaseIterable {
    case system, light, dark

    /// nil follows the device setting.
    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}
