import SwiftUI
import WidgetKit

@main
struct SpotuWidgets: WidgetBundle {
    var body: some Widget {
        PersonWidget()
        PeopleWidget()
    }
}

struct PersonWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "person", intent: PickPerson.self, provider: PersonProvider()) { entry in
            PersonWidgetView(entry: entry)
        }
        .configurationDisplayName("Now playing")
        .description("See what one person is playing on Spotify.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

struct PeopleWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "people", provider: PeopleProvider()) { entry in
            PeopleWidgetView(entry: entry)
        }
        .configurationDisplayName("Everyone")
        .description("See what everyone is playing on Spotify.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

struct PersonWidgetView: View {
    @Environment(\.widgetFamily) private var family
    var entry: PersonEntry

    var body: some View {
        content
            .containerBackground(for: .widget) { background }
            .widgetURL(link)
    }

    @ViewBuilder private var content: some View {
        switch entry.content {
        case .signedOut: note("Open spotu to connect Spotify")
        case .nobody: note("Add someone in spotu")
        case .person(let shown):
            switch family {
            case .systemMedium: PersonMedium(shown: shown, date: entry.date)
            case .accessoryRectangular: PersonRectangular(shown: shown, date: entry.date)
            case .accessoryCircular: PersonCircular(shown: shown)
            case .accessoryInline: PersonInline(shown: shown, date: entry.date)
            default: PersonSmall(shown: shown, date: entry.date)
            }
        }
    }

    @ViewBuilder private func note(_ text: String) -> some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: "music.note").font(.system(size: 20, weight: .semibold))
            }
        case .accessoryInline:
            Text("spotu: \(text.lowercased())")
        case .accessoryRectangular:
            VStack(alignment: .leading) {
                Text("spotu").font(.headline).widgetAccentable()
                Text(text).font(.caption)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        default:
            WidgetNote(text: text)
        }
    }

    private var isAccessory: Bool {
        [.accessoryCircular, .accessoryRectangular, .accessoryInline].contains(family)
    }

    private var background: Color {
        guard !isAccessory else { return .clear }
        if case .person(let shown) = entry.content { return shown.backdrop }
        return .ink
    }

    private var link: URL? {
        if case .person(let shown) = entry.content { return shown.link }
        return URL(string: "spotu://home")
    }
}

struct PeopleWidgetView: View {
    @Environment(\.widgetFamily) private var family
    var entry: PeopleEntry

    var body: some View {
        Group {
            if let people = entry.people {
                if family == .systemLarge {
                    PeopleLarge(people: people, date: entry.date)
                } else {
                    PeopleMedium(people: people, date: entry.date)
                }
            } else {
                WidgetNote(text: "Open spotu to connect Spotify")
            }
        }
        .containerBackground(for: .widget) { Color.ink }
        .widgetURL(URL(string: "spotu://home"))
    }
}
