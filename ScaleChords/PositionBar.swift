import MusicTheory
import SwiftUI

/// Chooses between the whole neck and one hand position.
struct PositionBar: View {
    @Bindable var model: NeckModel
    /// Adds the scale or chord, for when the bar takes the place of the screen's title.
    var showsTitle = false

    var body: some View {
        HStack {
            // The arrows point the way the hand moves on the screen.
            if model.settings.isLeftHanded {
                stepButton("Higher Position", systemImage: "chevron.left", offset: 1)
                menu
                stepButton("Lower Position", systemImage: "chevron.right", offset: -1)
            } else {
                stepButton("Lower Position", systemImage: "chevron.left", offset: -1)
                menu
                stepButton("Higher Position", systemImage: "chevron.right", offset: 1)
            }
        }
        .disabled(model.positions.isEmpty)
    }

    private var menu: some View {
        Menu {
            Picker("Position", selection: $model.selectedStartFret) {
                Text("Whole Neck").tag(Int?.none)
                ForEach(model.positions, id: \.startFret) { position in
                    Text(title(of: position)).tag(Int?.some(position.startFret))
                }
            }
        } label: {
            VStack(spacing: 0) {
                if showsTitle {
                    Text(model.shownToneSet.title).font(.headline)
                }
                Text(model.position.map(title) ?? "Whole Neck")
                    .font(showsTitle ? .caption : .body)
                    .monospacedDigit()
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(minWidth: 190, minHeight: 44)
        }
        .accessibilityIdentifier("position")
    }

    private func stepButton(_ title: String, systemImage: String, offset: Int) -> some View {
        Button {
            model.stepPosition(by: offset)
        } label: {
            Label(title, systemImage: systemImage)
                .labelStyle(.iconOnly)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(.rect)
        }
        .disabled(!model.canStepPosition(by: offset))
    }

    private func title(of position: HandPosition) -> String {
        "Position \(position.number) · Frets \(position.frets.lowerBound)–\(position.frets.upperBound)"
    }
}
