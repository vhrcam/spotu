import SwiftUI
import UIKit

struct Shown: Identifiable {
    var id: String
    var name: String
    var avatar: UIImage?
    var listening: Listening
    var art: UIImage?
    var backdrop: Color

    var link: URL {
        guard let track = listening.track else { return URL(string: "spotu://home")! }
        var parts = URLComponents()
        parts.scheme = "spotu"
        parts.host = "open"
        parts.queryItems = [URLQueryItem(name: "url", value: track.url)]
        return parts.url!
    }
}

struct Board {
    var avatars: [String: UIImage] = [:]
    var art: [String: UIImage] = [:]
    var backdrops: [String: Color] = [:]

    static func load(_ snap: Snapshot, people: [Person], artPixels: CGFloat, avatarPixels: CGFloat) async -> Board {
        var board = Board()
        await withTaskGroup(of: (String, String, UIImage?).self) { group in
            for person in people {
                group.addTask { ("avatar", person.id, await Images.load(person.image, pixels: avatarPixels)) }
                let tracks = [person.track].compactMap { $0 } + (person.next ?? []).map(\.track)
                for track in tracks {
                    group.addTask { ("art", track.id, await Images.load(track.art, pixels: artPixels)) }
                }
            }
            for await (kind, id, image) in group {
                guard let image else { continue }
                if kind == "avatar" {
                    board.avatars[id] = image
                } else {
                    board.art[id] = image
                    board.backdrops[id] = image.backdrop
                }
            }
        }
        return board
    }

    func shown(_ person: Person, in snap: Snapshot, at date: Date) -> Shown {
        let listening = snap.listening(person, at: date)
        let trackID = listening.track?.id ?? ""
        return Shown(id: person.id, name: person.name, avatar: avatars[person.id], listening: listening,
                     art: art[trackID], backdrop: backdrops[trackID] ?? .ink)
    }
}
