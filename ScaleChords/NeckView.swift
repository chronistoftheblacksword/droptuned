import SwiftUI

/// An empty neck as the player sees it in tablature: thinnest string on top. The open strings
/// stay in place while the frets scroll. `cell` fills each place, given its string (0 is the
/// thickest) and fret (0 is the open string).
struct NeckView<Cell: View>: View {
    let stringCount: Int
    let fretCount: Int
    let isLeftHanded: Bool
    /// Scrolls here when it changes.
    var visibleFrets: ClosedRange<Int>?
    @ViewBuilder let cell: (_ string: Int, _ fret: Int) -> Cell

    private let fretWidth: CGFloat = 54
    private let numberHeight: CGFloat = 24
    private let singleMarkers: Set = [3, 5, 7, 9, 15, 17, 19, 21]
    private let doubleMarkers: Set = [12, 24]

    @Environment(\.verticalSizeClass) private var verticalSizeClass

    /// Slightly tighter on a phone in landscape, so that seven strings fit.
    private var rowHeight: CGFloat { verticalSizeClass == .compact ? 36 : 40 }
    private var neckHeight: CGFloat { CGFloat(stringCount) * rowHeight }

    var body: some View {
        HStack(spacing: 0) {
            if isLeftHanded {
                frets
                nut
                openStrings
            } else {
                openStrings
                nut
                frets
            }
        }
        .frame(height: neckHeight + numberHeight)
    }

    private var nut: some View {
        Rectangle()
            .fill(.primary)
            .frame(width: 5, height: neckHeight)
            .frame(maxHeight: .infinity, alignment: .top)
    }

    private var openStrings: some View {
        column(fret: 0)
            .frame(width: fretWidth)
    }

    private var frets: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 0) {
                    let numbers = Array(1...fretCount)
                    ForEach(isLeftHanded ? numbers.reversed() : numbers, id: \.self) { fret in
                        column(fret: fret)
                            .frame(width: fretWidth)
                            .background(alignment: .top) { wood(fret: fret) }
                    }
                }
            }
            .defaultScrollAnchor(isLeftHanded ? .trailing : .leading)
            .onAppear { scroll(proxy) }
            .onChange(of: visibleFrets) {
                withAnimation { scroll(proxy) }
            }
        }
        .id(isLeftHanded)  // Start at the nut again when the neck flips.
    }

    private func scroll(_ proxy: ScrollViewProxy) {
        guard let visibleFrets else { return }
        // The open strings are not part of the scrolling area.
        let middle = (visibleFrets.lowerBound + visibleFrets.upperBound) / 2
        proxy.scrollTo(max(1, middle), anchor: .center)
    }

    private func column(fret: Int) -> some View {
        VStack(spacing: 0) {
            ForEach((0..<stringCount).reversed(), id: \.self) { string in
                cell(string, fret)
                    .frame(height: rowHeight)
            }
            Text(fret == 0 ? "" : "\(fret)")
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(height: numberHeight)
                .accessibilityHidden(true)
        }
    }

    /// Fret wire, strings and position dots behind one fret.
    private func wood(fret: Int) -> some View {
        Canvas { context, size in
            let wireX = isLeftHanded ? 1 : size.width - 1
            context.stroke(
                Path { $0.addLines([CGPoint(x: wireX, y: 0), CGPoint(x: wireX, y: size.height)]) },
                with: .color(.secondary.opacity(0.6)), lineWidth: 2)

            // Double markers sit between two strings, where notes do not cover them.
            let dots: [CGFloat] =
                if doubleMarkers.contains(fret) {
                    [rowHeight, size.height - rowHeight]
                } else if singleMarkers.contains(fret) {
                    [size.height / 2]
                } else {
                    []
                }
            for dot in dots {
                let center = CGPoint(x: size.width / 2, y: dot)
                context.fill(
                    Path(ellipseIn: CGRect(x: center.x - 6, y: center.y - 6, width: 12, height: 12)),
                    with: .color(.secondary.opacity(0.35)))
            }

            for string in 0..<stringCount {
                let y = size.height - (CGFloat(string) + 0.5) * rowHeight
                let thickness = 1 + 0.5 * CGFloat(stringCount - 1 - string)
                context.stroke(
                    Path { $0.addLines([CGPoint(x: 0, y: y), CGPoint(x: size.width, y: y)]) },
                    with: .color(.secondary), lineWidth: thickness)
            }
        }
        .frame(height: neckHeight)
        .background(Color(.secondarySystemBackground))
        .accessibilityHidden(true)
    }
}

/// A note on the neck. The root differs in shape as well as colour, and a playing note in size.
struct NeckMarker: View {
    let text: String
    let isRoot: Bool
    var isPlaying = false
    /// Grey, to let other notes stand out.
    var isQuiet = false

    private var fill: Color {
        if isPlaying {
            .green
        } else if isRoot {
            .orange
        } else {
            Color(isQuiet ? .systemGray4 : .label)
        }
    }

    private var textColor: Color {
        if isPlaying || isRoot { .black } else { Color(isQuiet ? .label : .systemBackground) }
    }

    var body: some View {
        Text(text)
            .font(.system(size: 15, weight: .semibold))
            .minimumScaleFactor(0.6)
            .lineLimit(1)
            .padding(.horizontal, 2)
            .foregroundStyle(textColor)
            .frame(width: 32, height: 32)
            .background(fill, in: .rect(cornerRadius: isRoot ? 7 : 16))
            .scaleEffect(isPlaying ? 1.2 : 1)
    }
}

/// Such as "String 5, fret 3". Players count strings from the thinnest.
func placeDescription(string: Int, fret: Int, stringCount: Int) -> String {
    "String \(stringCount - string), \(fret == 0 ? "open" : "fret \(fret)")"
}
