import Foundation

struct Feed: Codable, Equatable {
    var serverTime: Double
    var me: Me
    var people: [Person]
}

struct Me: Codable, Equatable {
    var id: String
    var name: String
    var image: String?
    var sharing: Bool
    var invite: String
    var inviteUrl: String
    var needsReconnect: Bool?
}

struct Person: Codable, Equatable, Identifiable {
    enum State: String, Codable { case playing, paused, idle, off }

    var id: String
    var name: String
    var image: String?
    var state: State
    var track: Track?
    var progress: Double?
    var at: Double?
    var lastSeenAt: Double?
    var next: [Upcoming]?
}

struct Upcoming: Codable, Equatable {
    var track: Track
    var startsAt: Double
}

struct Track: Codable, Equatable, Identifiable {
    var id: String
    var name: String
    var artists: String
    var album: String?
    var art: String?
    var url: String
    var duration: Double

    var spotifyURI: URL { URL(string: "spotify:track:\(id)")! }
    var webURL: URL { URL(string: url) ?? URL(string: "https://open.spotify.com/track/\(id)")! }
}

struct Snapshot: Codable, Equatable {
    var feed: Feed
    var receivedAt: Date

    var skew: TimeInterval { receivedAt.timeIntervalSince1970 - feed.serverTime / 1000 }

    func date(_ ms: Double) -> Date {
        Date(timeIntervalSince1970: ms / 1000 + skew)
    }
}
