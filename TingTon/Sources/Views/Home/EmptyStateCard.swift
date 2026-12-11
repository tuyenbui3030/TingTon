import SwiftUI

struct EmptyStateCard: View {
    let onAdd: () -> Void
    let onOffice: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Text("🫙").font(.system(size: 52))
            Text("Chưa có gì để nhắc. Trí nhớ của ông chắc xịn lắm.")
                .font(.headline)
                .multilineTextAlignment(.center)
            Button {
                Haptics.tap()
                onAdd()
            } label: {
                Text("Thêm nhắc nhở")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 28)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .accessibilityIdentifier("emptyStateAddButton")

            Button {
                Haptics.tap()
                onOffice()
            } label: {
                Text("🧑‍💻 Office Mode")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 28)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .accessibilityIdentifier("emptyStateOfficeButton")
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: Theme.cornerRadius).fill(Theme.card))
    }
}
