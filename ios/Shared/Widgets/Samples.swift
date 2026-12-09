import SwiftUI

extension Shown {
    static var samples: [Shown] {
        let now = Date.now
        let song = Track(id: "sample1", name: "Glass Harbor", artists: "Juniper Vale", album: nil, art: nil, url: "", duration: 152_000)
        let paused = Track(id: "sample2", name: "Copper Skies", artists: "Ola Marsh", album: nil, art: nil, url: "", duration: 201_000)
        let last = Track(id: "sample3", name: "Neon Orchard", artists: "The Hollow Arcade", album: nil, art: nil, url: "", duration: 188_000)
        return [
            Shown(id: "s1", name: "Sam", avatar: nil, listening: .playing(Segment(track: song, start: now - 61, end: now + 91)), art: nil, backdrop: .ink),
            Shown(id: "s2", name: "Jordan", avatar: nil, listening: .paused(paused, fraction: 0.4), art: nil, backdrop: .ink),
            Shown(id: "s3", name: "Riley", avatar: nil, listening: .idle(last, since: now - 20 * 60), art: nil, backdrop: .ink),
            Shown(id: "s4", name: "Alex", avatar: nil, listening: .off, art: nil, backdrop: .ink),
        ]
    }

    static var sample: Shown { samples[0] }
}
