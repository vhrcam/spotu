import SwiftUI

struct HomeView: View {
    @Environment(AppModel.self) private var model
    @State private var adding = false
    @State private var settings = false
    #if DEBUG
    @State private var gallery = ProcessInfo.processInfo.arguments.contains("-gallery")
    #endif

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    if model.me?.needsReconnect == true {
                        Banner(text: "Spotify disconnected spotu. Sign out and connect again to keep sharing.")
                    } else if model.me?.sharing == false {
                        Banner(text: "You're not sharing what you play. Turn it back on in Settings.")
                    }
                    if let error = model.error {
                        Banner(text: error)
                    }
                    ForEach(model.people) { PersonCard(person: $0) }
                    if model.snapshot != nil, model.people.isEmpty {
                        EmptyPeople { adding = true }
                    }
                }
                .padding(16)
            }
            .refreshable { await model.refresh() }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { settings = true } label: { Image(systemName: "gearshape") }
                }
                .plainBackground()
                ToolbarItem(placement: .topBarTrailing) {
                    Button { adding = true } label: { Image(systemName: "person.badge.plus") }
                }
                .plainBackground()
            }
            .sheet(isPresented: $adding) { AddPeopleView() }
            .sheet(isPresented: $settings) { SettingsView() }
            #if DEBUG
            .navigationDestination(isPresented: $gallery) { WidgetGallery() }
            #endif
        }
    }
}

struct PersonCard: View {
    @Environment(AppModel.self) private var model
    var person: Person

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            if let snap = model.snapshot {
                card(snap.listening(person, at: context.date), at: context.date)
            }
        }
    }

    private func card(_ listening: Listening, at date: Date) -> some View {
        let track = listening.track
        return HStack(spacing: 14) {
            if let track {
                ArtView(image: model.board.art[track.id], seed: track.id, size: 78)
            } else {
                AvatarView(image: model.board.avatars[person.id], name: person.name, size: 60).frame(width: 78, height: 78)
            }
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    if track != nil {
                        AvatarView(image: model.board.avatars[person.id], name: person.name, size: 26)
                    }
                    Text(person.name).font(.headline).lineLimit(1)
                    Spacer(minLength: 0)
                    if listening.isPlaying { Bars(animated: true, size: 16) } else { StatusIcon(listening: listening, size: 14) }
                }
                if let track {
                    Text(track.name).font(.system(size: 16, weight: .semibold)).lineLimit(1)
                    Text(track.artists).font(.subheadline).foregroundStyle(.white.opacity(0.7)).lineLimit(1)
                }
                switch listening {
                case .playing(let s):
                    ProgressView(value: min(1, max(0, date.timeIntervalSince(s.start) / max(1, s.end.timeIntervalSince(s.start)))))
                        .tint(.playing)
                        .padding(.top, 4)
                case .paused(_, let fraction):
                    ProgressView(value: fraction).tint(.white.opacity(0.5)).padding(.top, 4)
                default:
                    Text(listening.status(at: date)).font(.footnote).foregroundStyle(.white.opacity(0.6))
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(track.flatMap { model.board.backdrops[$0.id] } ?? Color.white.opacity(0.06),
                    in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .contentShape(Rectangle())
        .onTapGesture {
            if let track { model.open(track) }
        }
    }
}

struct Banner: View {
    var text: String

    var body: some View {
        Text(text)
            .font(.footnote.weight(.medium))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct EmptyPeople: View {
    var add: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "person.2").font(.system(size: 34)).foregroundStyle(Color.playing)
            Text("No one yet").font(.headline)
            Text("Send your invite link. Once they connect their Spotify, you'll see what they're playing here and on your widgets.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button("Add someone", action: add)
                .font(.headline)
                .foregroundStyle(.black)
                .padding(.horizontal, 22)
                .padding(.vertical, 12)
                .background(Color.playing, in: Capsule())
        }
        .padding(.vertical, 40)
    }
}
