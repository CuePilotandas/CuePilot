import Foundation
import Combine
import Security

private enum CuePilotKeychain {
    private static let service = "com.cuepilot.ios"
    private static let account = "agent-device-token"

    static func load() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func save(_ value: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
        var item = query
        item[kSecValueData as String] = Data(value.utf8)
        SecItemAdd(item as CFDictionary, nil)
    }

    static func clear() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}

@MainActor
final class CuePilotClient: ObservableObject {
    @Published var baseURL = UserDefaults.standard.string(forKey: "baseURL") ?? "http://192.168.100.21:8765"
    @Published var pin = ""
    @Published private(set) var token = CuePilotKeychain.load() ?? ""
    @Published var status: AgentStatus?
    @Published var tracks: [Track] = []
    @Published var message = "Not connected"
    @Published var isConnecting = false

    var isPaired: Bool { !token.isEmpty }
    var isOnline: Bool { status != nil }

    func saveURL() {
        baseURL = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        UserDefaults.standard.set(baseURL, forKey: "baseURL")
    }

    func call<T: Decodable>(_ path: String, method: String = "GET",
                            body: Data? = nil, authenticated: Bool = true) async throws -> T {
        let root = baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: root + path) else { throw URLError(.badURL) }
        var request = URLRequest(url: url, timeoutInterval: 8)
        request.httpMethod = method
        request.httpBody = body
        if body != nil { request.setValue("application/json", forHTTPHeaderField: "Content-Type") }
        if authenticated && !token.isEmpty {
            request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
        }
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        guard (200..<300).contains(http.statusCode) else {
            let detail = (try? JSONDecoder().decode(APIError.self, from: data).detail) ?? "HTTP \(http.statusCode)"
            throw NSError(domain: "CuePilotAPI", code: http.statusCode,
                          userInfo: [NSLocalizedDescriptionKey: detail])
        }
        return try JSONDecoder().decode(T.self, from: data)
    }

    func refresh() async {
        isConnecting = true
        defer { isConnecting = false }
        do {
            status = try await call("/api/status", authenticated: false)
            if isPaired {
                do {
                    tracks = try await call("/api/tracks")
                    message = "Connected · paired"
                } catch {
                    message = "Agent online, but pairing needs attention: \(error.localizedDescription)"
                }
            } else {
                tracks = []
                message = "Agent online · pair this iPhone in Settings"
            }
        } catch {
            status = nil
            message = connectionHint(for: error)
        }
    }

    private func connectionHint(for error: Error) -> String {
        let ns = error as NSError
        if ns.domain == NSURLErrorDomain && ns.code == NSURLErrorTimedOut {
            return "Connection timed out. Check Wi-Fi, PC address, agent host and Firewall."
        }
        if ns.domain == NSURLErrorDomain && ns.code == NSURLErrorCannotConnectToHost {
            return "Can't reach the PC. Check that CuePilot is running and listening on the LAN."
        }
        return "Connection failed: \(error.localizedDescription)"
    }

    func pair() async {
        do {
            let body = try JSONSerialization.data(withJSONObject: ["pin": pin, "device_name": "CuePilot iPhone"])
            let result: PairResult = try await call("/api/pair", method: "POST", body: body, authenticated: false)
            token = result.token
            CuePilotKeychain.save(token)
            pin = ""
            await refresh()
        } catch { message = "Pairing failed: \(error.localizedDescription)" }
    }

    func importPlaylist(provider: String, url: String) async {
        do {
            let body = try JSONSerialization.data(withJSONObject: ["url": url])
            let result: ImportResult = try await call("/api/import/\(provider)", method: "POST", body: body)
            let matched: MatchResult = try await call("/api/imports/\(result.import_id)/match", method: "POST")
            message = "Imported \(result.item_count) entries; matched \(matched.matched) local files."
            await refresh()
        } catch { message = "Import failed: \(error.localizedDescription)" }
    }

    func analyze(trackID: Int) async {
        do {
            let _: QueuedJob = try await call("/api/tracks/\(trackID)/analyze", method: "POST")
            message = "Analysis queued for track #\(trackID)."
            await refresh()
        } catch { message = "Could not queue analysis: \(error.localizedDescription)" }
    }

    func forgetThisDevice() async {
        do {
            let _: RevokeResult = try await call("/api/devices/revoke", method: "POST")
        } catch { message = "Token revocation request failed: \(error.localizedDescription)" }
        token = ""
        CuePilotKeychain.clear()
        tracks = []
        message = "This iPhone has been unpaired."
    }
}

struct APIError: Decodable { let detail: String }
struct PairResult: Decodable { let token: String }
struct ImportResult: Decodable { let import_id: Int; let provider: String; let item_count: Int }
struct MatchResult: Decodable { let import_id: Int; let matched: Int; let total: Int }
struct QueuedJob: Decodable { let job_id: Int; let track_id: Int; let status: String }
struct RevokeResult: Decodable { let revoked: Bool }
struct AgentStatus: Decodable {
    let name: String; let version: String; let status: String
    let cpu_percent: Double; let ram_percent: Double; let ram_used_gb: Double
    let job_count: Int; let uptime_seconds: Int?
}
struct Track: Decodable, Identifiable {
    let id: Int; let path: String; let title: String?; let artist: String?
    let duration: Double?; let bpm: Double?; let key: String?; let status: String
}
