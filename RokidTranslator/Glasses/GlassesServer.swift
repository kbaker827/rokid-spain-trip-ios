import Foundation
import Network

final class GlassesServer {
    private let port: NWEndpoint.Port = 8084
    private var listener: NWListener?
    private var connections: [NWConnection] = []
    private let queue = DispatchQueue(label: "glasses.translator")

    var onClientConnected: (() -> Void)?
    var onClientDisconnected: (() -> Void)?
    var clientCount: Int { connections.count }

    func start() {
        do { listener = try NWListener(using: .tcp, on: port) } catch { return }
        listener?.newConnectionHandler = { [weak self] conn in self?.accept(conn) }
        listener?.start(queue: queue)
    }

    func stop() {
        listener?.cancel(); listener = nil
        connections.forEach { $0.cancel() }
        connections.removeAll()
    }

    private func accept(_ conn: NWConnection) {
        connections.append(conn)
        conn.stateUpdateHandler = { [weak self] state in
            if case .failed = state { self?.remove(conn) }
            else if case .cancelled = state { self?.remove(conn) }
        }
        conn.start(queue: queue)
        onClientConnected?()
    }

    private func remove(_ conn: NWConnection) {
        connections.removeAll { $0 === conn }
        onClientDisconnected?()
    }

    func broadcastTranslation(original: String, translated: String, sourceLang: String, targetLang: String) {
        let payload: [String: String] = [
            "type": "translation",
            "original": original,
            "translated": translated,
            "sourceLang": sourceLang,
            "targetLang": targetLang
        ]
        send(payload)
    }

    func broadcastPartial(_ text: String) {
        send(["type": "partial", "text": text])
    }

    func broadcastStatus(_ text: String) {
        send(["type": "status", "text": text])
    }

    private func send(_ payload: [String: String]) {
        guard let data = try? JSONSerialization.data(withJSONObject: payload),
              var line = String(data: data, encoding: .utf8) else { return }
        line += "\n"
        let raw = Data(line.utf8)
        for conn in connections {
            conn.send(content: raw, completion: .idempotent)
        }
    }
}
