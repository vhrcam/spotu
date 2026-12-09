import Foundation

struct Segment: Equatable {
    var track: Track
    var start: Date
    var end: Date
}

enum Listening: Equatable {
    case playing(Segment)
    case paused(Track, fraction: Double)
    case idle(Track?, since: Date?)
    case off

    var track: Track? {
        switch self {
        case .playing(let s): s.track
        case .paused(let t, _): t
        case .idle(let t, _): t
        case .off: nil
        }
    }

    var isPlaying: Bool {
        if case .playing = self { true } else { false }
    }

    func status(at now: Date = .now) -> String {
        switch self {
        case .playing: "Listening now"
        case .paused: "Paused"
        case .idle(let t, let since):
            if let since { "Last played \(ago(since, now: now))" } else if t != nil { "Last played" } else { "Nothing playing" }
        case .off: "Not sharing right now"
        }
    }
}

extension Snapshot {
    func segments(_ p: Person) -> [Segment] {
        guard p.state == .playing, let track = p.track, let at = p.at else { return [] }
        let start = date(at - (p.progress ?? 0))
        var list = [Segment(track: track, start: start, end: start + track.duration / 1000)]
        for u in p.next ?? [] {
            let s = date(u.startsAt)
            list.append(Segment(track: u.track, start: s, end: s + u.track.duration / 1000))
        }
        return list
    }

    func listening(_ p: Person, at time: Date = .now) -> Listening {
        switch p.state {
        case .playing:
            let segs = segments(p)
            if let seg = segs.first(where: { time < $0.end }) { return .playing(seg) }
            return .idle(segs.last?.track ?? p.track, since: segs.last?.end)
        case .paused:
            guard let t = p.track else { return .idle(nil, since: nil) }
            return .paused(t, fraction: min(1, max(0, (p.progress ?? 0) / max(t.duration, 1))))
        case .idle:
            return .idle(p.track, since: p.lastSeenAt.map(date))
        case .off:
            return .off
        }
    }

    func changes(_ p: Person, after time: Date) -> [Date] {
        Set(segments(p).flatMap { [$0.start, $0.end] }).filter { $0 > time }.sorted()
    }
}

func ago(_ date: Date, now: Date = .now) -> String {
    let m = Int(now.timeIntervalSince(date) / 60)
    if m < 1 { return "just now" }
    if m < 60 { return "\(m) min ago" }
    let h = m / 60
    if h < 24 { return "\(h) hr ago" }
    return h < 48 ? "yesterday" : "\(h / 24) days ago"
}
