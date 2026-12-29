import AVFoundation
import SwiftUI

struct TerminalStatus: Decodable {
    let kwota: String
    let status: String
    let metoda: String
    let sklep: String
    let zaplacono: Bool
    let telefon: Bool?
}

enum Phase { case offline, idle, waiting, processing, approved, phone }

@MainActor
final class TerminalModel: ObservableObject {
    @Published var phase = Phase.offline
    @Published var amount = "0,00 PLN"
    @Published var shop = "NETPOS"
    @Published var blik = false
    @Published var code = ""
    private var chosen: Bool?
    private var player: AVAudioPlayer?

    private func get(_ host: String, _ path: String) async throws -> Data {
        guard let url = URL(string: "http://\(host):8795\(path)") else { throw URLError(.badURL) }
        let (data, response) = try await URLSession.shared.data(for: URLRequest(url: url, timeoutInterval: 3))
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return data
    }

    func poll(host: String) async {
        phase = .offline
        while !Task.isCancelled {
            do {
                let s = try JSONDecoder().decode(TerminalStatus.self, from: await get(host, "/status"))
                amount = s.kwota
                shop = s.sklep
                if s.telefon == true {
                    if phase != .phone {
                        code = ""
                        phase = .phone
                    }
                } else if s.zaplacono {
                    await approve()
                } else if s.status == "PENDING" {
                    if phase != .waiting { UIImpactFeedbackGenerator(style: .heavy).impactOccurred() }
                    blik = chosen ?? (s.metoda == "blik")
                    phase = .waiting
                } else {
                    phase = .idle
                    code = ""
                    chosen = nil
                }
            } catch {
                phase = .offline
            }
            try? await Task.sleep(nanoseconds: 500_000_000)
        }
    }

    private func approve() async {
        phase = .processing
        try? await Task.sleep(nanoseconds: 900_000_000)
        phase = .approved
        if let url = Bundle.main.url(forResource: "beep", withExtension: "mp3") {
            player = try? AVAudioPlayer(contentsOf: url)
            player?.play()
        }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        try? await Task.sleep(nanoseconds: 3_000_000_000)
        code = ""
        chosen = nil
    }

    func choose(blik: Bool) {
        chosen = blik
        self.blik = blik
        code = ""
    }

    func sendPhone(host: String) {
        guard phase == .phone, code.count == 9 else { return }
        let number = code
        code = ""
        Task {
            do {
                _ = try await get(host, "/phone?nr=\(number)")
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            } catch {
                code = number
            }
        }
    }

    func pay(host: String) {
        guard phase == .waiting else { return }
        phase = .processing
        Task { _ = try? await get(host, "/pay") }
    }
}
