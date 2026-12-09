import AuthenticationServices
import SwiftUI
import WidgetKit

@MainActor
@Observable
final class AppModel {
    var signedIn = Store.token != nil
    var snapshot: Snapshot? = Store.snapshot
    var board = Board()
    var error: String?
    var pendingCode: String?

    var me: Me? { snapshot?.feed.me }
    var people: [Person] { snapshot?.feed.people ?? [] }

    func refresh() async {
        guard signedIn else { return }
        do {
            let snap = try await API.feed()
            let changed = signature(snap) != snapshot.map(signature)
            snapshot = snap
            Store.snapshot = snap
            if changed || board.avatars.isEmpty {
                board = await Board.load(snap, people: snap.feed.people, artPixels: 300, avatarPixels: 120)
                WidgetCenter.shared.reloadAllTimelines()
            }
            error = nil
        } catch APIError.signedOut {
            signOutLocally()
        } catch {
            self.error = error.localizedDescription
        }
    }

    func connect(using session: WebAuthenticationSession) async {
        do {
            let url = try await session.authenticate(using: API.signInURL, callback: .customScheme("spotu"),
                                                     preferredBrowserSession: .shared, additionalHeaderFields: [:])
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            if let token = items.first(where: { $0.name == "token" })?.value {
                await signIn(token)
            } else {
                error = signInMessage(items.first(where: { $0.name == "error" })?.value)
            }
        } catch ASWebAuthenticationSessionError.canceledLogin {
            error = nil
        } catch {
            self.error = signInMessage(nil)
        }
    }

    func signIn(_ token: String) async {
        Store.token = token
        signedIn = true
        error = nil
        await refresh()
        if let code = pendingCode { _ = await add(code: code) }
    }

    func add(code: String) async -> Bool {
        let code = code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        do {
            try await API.addFriend(code: code)
            pendingCode = nil
            await refresh()
            return true
        } catch {
            self.error = error.localizedDescription
            return false
        }
    }

    func remove(_ person: Person) async {
        do { try await API.removeFriend(person.id) } catch { self.error = error.localizedDescription }
        await refresh()
    }

    func setSharing(_ on: Bool) async {
        do { try await API.setSharing(on) } catch { self.error = error.localizedDescription }
        await refresh()
    }

    func signOut() async {
        try? await API.signOut()
        signOutLocally()
    }

    func deleteAccount() async {
        do {
            try await API.deleteAccount()
            signOutLocally()
        } catch {
            self.error = error.localizedDescription
        }
    }

    func handle(_ url: URL) {
        guard url.scheme == "spotu" else { return }
        switch url.host {
        case "open":
            let link = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "url" }?.value
            if let link, let target = URL(string: link) { UIApplication.shared.open(target) }
        case "join":
            let code = url.lastPathComponent
            if signedIn { Task { _ = await add(code: code) } } else { pendingCode = code }
        default:
            break
        }
    }

    func open(_ track: Track) {
        UIApplication.shared.open(track.webURL)
    }

    private func signOutLocally() {
        Store.token = nil
        Store.snapshot = nil
        snapshot = nil
        board = Board()
        signedIn = false
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func signature(_ snap: Snapshot) -> [String] {
        snap.feed.people.map { p in
            "\(p.id)|\(p.state)|\(p.track?.id ?? "")|\((p.next ?? []).map(\.track.id).joined(separator: ","))|\(Int((p.at ?? 0) - (p.progress ?? 0)) / 5000)"
        }
    }

    private func signInMessage(_ code: String?) -> String {
        switch code {
        case "not_registered": "Spotify hasn't approved this account for spotu yet. Whoever set up spotu has to add your Spotify email in the Spotify developer dashboard."
        case "denied": "Spotify sign-in was canceled."
        default: "Couldn't connect to Spotify. Try again."
        }
    }
}
