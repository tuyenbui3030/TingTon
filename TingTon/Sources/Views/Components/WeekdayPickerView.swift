import SwiftUI

/// Clock-style checklist of weekdays ("Thứ Hai" ... "Chủ Nhật").
struct WeekdayPickerView: View {
    @Binding var selection: Set<Weekday>
    let title: String

    init(selection: Binding<Set<Weekday>>, title: String = "Lặp lại") {
        self._selection = selection
        self.title = title
    }

    var body: some View {
        List {
            Section {
                ForEach(Weekday.mondayFirst) { day in
                    Button {
                        Haptics.tap()
                        if selection.contains(day) { selection.remove(day) } else { selection.insert(day) }
                    } label: {
                        HStack {
                            Text(day.fullName)
                                .foregroundColor(.primary)
                            Spacer()
                            if selection.contains(day) {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.accentColor)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .accessibilityIdentifier("weekday_\(day.shortName)")
                    .accessibilityAddTraits(selection.contains(day) ? .isSelected : [])
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
