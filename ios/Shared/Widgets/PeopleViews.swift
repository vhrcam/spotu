import SwiftUI

struct PeopleMedium: View {
    var people: [Shown]
    var date: Date

    var body: some View {
        if people.isEmpty {
            WidgetNote(text: "No one yet. Open spotu and send your invite link.")
        } else if people.count == 1 {
            Link(destination: people[0].link) { PersonMedium(shown: people[0], date: date) }
        } else {
            let shown = Array(people.prefix(4))
            VStack(spacing: 12) {
                ForEach(0..<2, id: \.self) { row in
                    HStack(spacing: 12) {
                        ForEach(0..<2, id: \.self) { column in
                            let i = row * 2 + column
                            if i < shown.count {
                                PersonCell(shown: shown[i], date: date)
                            } else {
                                Color.clear.frame(maxWidth: .infinity)
                            }
                        }
                    }
                }
            }
            .foregroundStyle(.white)
        }
    }
}

struct PeopleLarge: View {
    var people: [Shown]
    var date: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("spotu").font(.system(size: 14, weight: .heavy, design: .rounded))
                Spacer()
                let playing = people.filter { $0.listening.isPlaying }.count
                if playing > 0 {
                    HStack(spacing: 5) {
                        LiveBars(size: 10)
                        Text("\(playing) listening").font(.system(size: 12, weight: .semibold)).foregroundStyle(.white.opacity(0.75))
                    }
                }
            }
            if people.isEmpty {
                WidgetNote(text: "No one yet. Open spotu and send your invite link.")
            } else {
                ForEach(people.prefix(4)) { PersonRow(shown: $0, date: date) }
                Spacer(minLength: 0)
            }
        }
        .foregroundStyle(.white)
    }
}

struct PersonCell: View {
    var shown: Shown
    var date: Date

    var body: some View {
        Link(destination: shown.link) {
            HStack(spacing: 8) {
                Cover(shown: shown, size: 52)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        if shown.listening.track != nil {
                            AvatarView(image: shown.avatar, name: shown.name, size: 18)
                        }
                        Text(shown.name).font(.system(size: 12, weight: .semibold)).lineLimit(1)
                        Spacer(minLength: 0)
                        StatusIcon(listening: shown.listening, size: 9)
                    }
                    Text(shown.listening.track?.name ?? shown.listening.status(at: date)).font(.system(size: 12, weight: .medium)).lineLimit(1)
                    Text(detail(shown, date)).font(.system(size: 10)).foregroundStyle(.white.opacity(0.6)).lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct PersonRow: View {
    var shown: Shown
    var date: Date

    var body: some View {
        Link(destination: shown.link) {
            HStack(spacing: 10) {
                Cover(shown: shown, size: 60)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        if shown.listening.track != nil {
                            AvatarView(image: shown.avatar, name: shown.name, size: 20)
                        }
                        Text(shown.name).font(.system(size: 13, weight: .bold)).lineLimit(1)
                        Spacer(minLength: 0)
                        StatusIcon(listening: shown.listening, size: 10)
                    }
                    Text(shown.listening.track?.name ?? shown.listening.status(at: date)).font(.system(size: 14, weight: .semibold)).lineLimit(1)
                    Text(detail(shown, date)).font(.system(size: 12)).foregroundStyle(.white.opacity(0.65)).lineLimit(1)
                    ProgressLine(listening: shown.listening).padding(.top, 2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct Cover: View {
    var shown: Shown
    var size: CGFloat

    var body: some View {
        if let track = shown.listening.track {
            ArtView(image: shown.art, seed: track.id, size: size)
        } else {
            AvatarView(image: shown.avatar, name: shown.name, size: size * 0.8).frame(width: size, height: size)
        }
    }
}

private func detail(_ shown: Shown, _ date: Date) -> String {
    guard let track = shown.listening.track else { return "" }
    if case .idle = shown.listening { return shown.listening.status(at: date) }
    return track.artists
}
