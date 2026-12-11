import SwiftUI

struct WeekdayChips: View {
    @Binding var selection: Set<Weekday>

    init(selection: Binding<Set<Weekday>>) {
        self._selection = selection
    }

    var body: some View {
        HStack(spacing: 6) {
            ForEach(Weekday.mondayFirst) { day in
                let on = selection.contains(day)
                Button {
                    Haptics.tap()
                    if on { selection.remove(day) } else { selection.insert(day) }
                } label: {
                    Text(day.shortName)
                        .font(.footnote.weight(.semibold))
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, minHeight: 34)
                        .foregroundColor(on ? .white : .primary)
                        .background(Capsule().fill(on ? Theme.accent : Color(.tertiarySystemFill)))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("weekday_\(day.shortName)")
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }
}
