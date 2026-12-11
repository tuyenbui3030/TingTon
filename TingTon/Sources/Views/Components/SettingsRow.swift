import SwiftUI

/// 29x29 rounded square with a white SF Symbol, like the icons in iOS Settings.
struct SettingsIcon: View {
    let symbol: String
    let color: Color

    init(symbol: String, color: Color) {
        self.symbol = symbol
        self.color = color
    }

    var body: some View {
        RoundedRectangle(cornerRadius: 7, style: .continuous)
            .fill(color)
            .frame(width: 29, height: 29)
            .overlay(
                Image(systemName: symbol)
                    .font(.system(size: 16))
                    .foregroundColor(.white)
            )
            .accessibilityHidden(true)
    }
}

/// Icon + title + trailing secondary value. Use as a NavigationLink label.
struct SettingsRow: View {
    let title: String
    let symbol: String
    let color: Color
    let value: String?

    init(title: String, symbol: String, color: Color, value: String? = nil) {
        self.title = title
        self.symbol = symbol
        self.color = color
        self.value = value
    }

    var body: some View {
        HStack(spacing: 12) {
            SettingsIcon(symbol: symbol, color: color)
            Text(title)
                .foregroundColor(.primary)
            Spacer(minLength: 8)
            if let value = value {
                Text(value)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
        }
    }
}
