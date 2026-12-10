import Foundation

enum APIError: LocalizedError {
    case signedOut
    case server(String)

    var errorDescription: String? {
        switch self {
        case .signedOut: "You're signed out."
        case .server(let message): message
        }
    }
}

enum API {
    #if targetEnvironment(simulator)
    static let base = URL(string: "http://127.0.0.1:8787")!
    #else
    static let base = URL(string: "https://spotu-vhrcam.vercel.app")!
    #endif

    static var signInURL: URL {
        base.appending(path: "auth/start").appending(queryItems: [URLQueryItem(name: "client", value: "app")])
    }

    static func feed() async throws -> Snapshot {
        let data = try await call("GET", "api/feed")
        return Snapshot(feed: try JSONDecoder().decode(Feed.self, from: data), receivedAt: .now)
    }

    static func setSharing(_ on: Bool) async throws { _ = try await call("PATCH", "api/me", ["sharing": on]) }
    static func addFriend(code: String) async throws { _ = try await call("POST", "api/friends", ["code": code]) }
    static func removeFriend(_ id: String) async throws { _ = try await call("DELETE", "api/friends/\(id)") }
    static func signOut() async throws { _ = try await call("POST", "api/signout") }
    static func deleteAccount() async throws { _ = try await call("DELETE", "api/me") }

    #if DEBUG
    static func devSeed() async throws -> String {
        var request = URLRequest(url: base.appending(path: "dev/seed"))
        request.httpMethod = "POST"
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode([String: String].self, from: data)["token"] ?? ""
    }
    #endif

    private static func call(_ method: String, _ path: String, _ body: [String: Any]? = nil) async throws -> Data {
        guard let token = Store.token else { throw APIError.signedOut }
        var request = URLRequest(url: base.appending(path: path), timeoutInterval: 15)
        request.httpMethod = method
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        if let body {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 401 { throw APIError.signedOut }
        guard (200..<300).contains(status) else {
            let message = (try? JSONDecoder().decode([String: String].self, from: data))?["error"]
            throw APIError.server(message ?? "Something went wrong (\(status)).")
        }
        return data
    }
}
