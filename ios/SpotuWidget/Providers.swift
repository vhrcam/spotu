import SwiftUI
import WidgetKit

struct PersonEntry: TimelineEntry {
    enum Content {
        case signedOut
        case nobody
        case person(Shown)
    }

    var date: Date
    var content: Content
}

struct PeopleEntry: TimelineEntry {
    var date: Date
    var people: [Shown]?
}

struct PersonProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> PersonEntry {
        PersonEntry(date: .now, content: .person(.sample))
    }

    func snapshot(for configuration: PickPerson, in context: Context) async -> PersonEntry {
        if context.isPreview, Store.snapshot == nil { return placeholder(in: context) }
        return await entries(configuration, fresh: false).first ?? placeholder(in: context)
    }

    func timeline(for configuration: PickPerson, in context: Context) async -> Timeline<PersonEntry> {
        Timeline(entries: await entries(configuration, fresh: true), policy: .after(.now + 15 * 60))
    }

    private func entries(_ configuration: PickPerson, fresh: Bool) async -> [PersonEntry] {
        guard Store.token != nil, let snap = await Feeds.latest(fresh: fresh) else {
            return [PersonEntry(date: .now, content: .signedOut)]
        }
        let people = snap.feed.people
        guard let person = people.first(where: { $0.id == configuration.person?.id }) ?? people.first else {
            return [PersonEntry(date: .now, content: .nobody)]
        }
        let board = await Board.load(snap, people: [person], artPixels: 300, avatarPixels: 120)
        return Feeds.dates(snap, [person]).map { PersonEntry(date: $0, content: .person(board.shown(person, in: snap, at: $0))) }
    }
}

struct PeopleProvider: TimelineProvider {
    func placeholder(in context: Context) -> PeopleEntry {
        PeopleEntry(date: .now, people: Shown.samples)
    }

    func getSnapshot(in context: Context, completion: @escaping (PeopleEntry) -> Void) {
        if context.isPreview, Store.snapshot == nil { return completion(placeholder(in: context)) }
        Task { completion(await entries(fresh: false).first ?? placeholder(in: context)) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PeopleEntry>) -> Void) {
        Task { completion(Timeline(entries: await entries(fresh: true), policy: .after(.now + 15 * 60))) }
    }

    private func entries(fresh: Bool) async -> [PeopleEntry] {
        guard Store.token != nil, let snap = await Feeds.latest(fresh: fresh) else {
            return [PeopleEntry(date: .now, people: nil)]
        }
        let people = Array(snap.feed.people.prefix(4))
        let board = await Board.load(snap, people: people, artPixels: 180, avatarPixels: 90)
        return Feeds.dates(snap, people).map { date in
            PeopleEntry(date: date, people: people.map { board.shown($0, in: snap, at: date) })
        }
    }
}

enum Feeds {
    static func latest(fresh: Bool) async -> Snapshot? {
        if fresh, let snap = try? await API.feed() {
            Store.snapshot = snap
            return snap
        }
        return Store.snapshot
    }

    static func dates(_ snap: Snapshot, _ people: [Person]) -> [Date] {
        let now = Date.now
        var dates: Set<Date> = [now]
        for minutes in stride(from: 5.0, through: 30, by: 5) { dates.insert(now + minutes * 60) }
        for person in people {
            for date in snap.changes(person, after: now) where date < now + 3600 { dates.insert(date) }
        }
        return dates.sorted()
    }
}
