import SwiftUI

struct ContentView: View {
    @AppStorage("host") private var host = ""
    @StateObject private var model = TerminalModel()
    @State private var draft = ""
    @State private var showSettings = false

    private var approved: Bool { model.phase == .approved }

    var body: some View {
        ZStack {
            LinearGradient(colors: approved ? [.green, Color(red: 0, green: 0.25, blue: 0.1)]
                                            : [Color(red: 0.08, green: 0.1, blue: 0.2), .black],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 20) {
                header
                Spacer(minLength: 0)
                Text(model.phase == .phone ? "Numer telefonu" : model.amount)
                    .font(.system(size: 56, weight: .bold, design: .rounded))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                content
                Spacer(minLength: 0)
                Text("TRYB TESTOWY · BEZ PŁATNOŚCI")
                    .font(.footnote.bold())
                    .foregroundStyle(.yellow)
            }
            .padding(24)
        }
        .foregroundStyle(.white)
        .preferredColorScheme(.dark)
        .animation(.spring(duration: 0.4), value: model.phase)
        .task(id: host) { await model.poll(host: host) }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            if host.isEmpty { showSettings = true }
        }
        .alert("Adres IP komputera", isPresented: $showSettings) {
            TextField("np. 192.168.1.112", text: $draft)
                .keyboardType(.numbersAndPunctuation)
            Button("Zapisz") { host = draft.trimmingCharacters(in: .whitespaces) }
            Button("Anuluj", role: .cancel) {}
        }
    }

    private var header: some View {
        HStack {
            Circle()
                .fill(model.phase == .offline ? .red : .green)
                .frame(width: 10, height: 10)
                .accessibilityHidden(true)
            Text(model.phase == .offline ? "Brak połączenia" : model.shop)
                .font(.subheadline.weight(.semibold))
            Spacer()
            Button {
                draft = host
                showSettings = true
            } label: {
                Label("Ustawienia", systemImage: "gearshape.fill")
                    .labelStyle(.iconOnly)
                    .frame(width: 44, height: 44)
            }
        }
    }

    @ViewBuilder private var content: some View {
        switch model.phase {
        case .offline:
            message("wifi.slash", "Łączenie z komputerem", "Uruchom skaner1.py i sprawdź IP")
        case .idle:
            message("creditcard", "Gotowy", "Czekam na kasę")
        case .phone:
            Text(model.code.isEmpty ? "_ _ _  _ _ _  _ _ _" : model.code)
                .font(.system(size: 36, weight: .bold, design: .monospaced))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            if !model.error.isEmpty {
                Text(model.error)
                    .font(.headline)
                    .foregroundStyle(.yellow)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
            }
            Keypad(code: $model.code, length: 9) { model.sendPhone(host: host) }
        case .processing:
            ProgressView().controlSize(.large)
            Text("Przetwarzanie…").font(.title2.bold())
        case .approved:
            message("checkmark.circle.fill", "Zaakceptowano", "Transakcja testowa")
        case .waiting:
            Picker("Metoda", selection: Binding(get: { model.blik }, set: { model.choose(blik: $0) })) {
                Text("Karta").tag(false)
                Text("BLIK").tag(true)
            }
            .pickerStyle(.segmented)
            if model.blik {
                Text(model.code + String(repeating: "•", count: 6 - model.code.count))
                    .font(.system(size: 40, weight: .bold, design: .monospaced))
                    .kerning(6)
                Keypad(code: $model.code) { model.pay(host: host) }
            } else {
                Button { model.pay(host: host) } label: {
                    message("wave.3.right.circle.fill", "Zbliż kartę", "W teście dotknij tutaj")
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func message(_ symbol: String, _ title: String, _ detail: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: symbol).font(.system(size: 96))
            Text(title).font(.title.bold())
            Text(detail).foregroundStyle(.white.opacity(0.7))
        }
    }
}
