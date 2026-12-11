import SwiftUI

/// Grid of SF Symbols; the selected one sits on an accent circle.
struct SymbolPickerView: View {
    @Binding var selection: String
    @Environment(\.dismiss) private var dismiss

    init(selection: Binding<String>) {
        self._selection = selection
    }

    private let columns = [GridItem(.adaptive(minimum: 56), spacing: 8)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(Reminder.symbolChoices, id: \.self) { name in
                    let on = name == selection
                    Button {
                        Haptics.tap()
                        selection = name
                        dismiss()
                    } label: {
                        Image(systemName: name)
                            .font(.title3)
                            .foregroundColor(on ? .white : .primary)
                            .frame(width: 48, height: 48)
                            .background(Circle().fill(on ? Color.accentColor : Color.clear))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(name)
                    .accessibilityAddTraits(on ? .isSelected : [])
                    .accessibilityIdentifier("symbol_\(name)")
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("Biểu tượng")
        .navigationBarTitleDisplayMode(.inline)
    }
}
