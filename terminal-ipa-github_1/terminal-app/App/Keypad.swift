import SwiftUI

struct Keypad: View {
    @Binding var code: String
    var length = 6
    let onConfirm: () -> Void
    private let keys = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "⌫", "0", "OK"]

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(spacing: 12), count: 3), spacing: 12) {
            ForEach(keys, id: \.self) { key in
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    if key == "⌫" {
                        code = String(code.dropLast())
                    } else if key == "OK" {
                        onConfirm()
                    } else if code.count < length {
                        code += key
                    }
                } label: {
                    Text(key)
                        .font(.title.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(key == "OK" ? Color.green : Color.white.opacity(0.12), in: .rect(cornerRadius: 18))
                }
                .buttonStyle(.plain)
                .disabled(key == "OK" && code.count != length)
                .opacity(key == "OK" && code.count != length ? 0.4 : 1)
                .accessibilityLabel(key == "⌫" ? "Usuń cyfrę" : key)
            }
        }
    }
}
