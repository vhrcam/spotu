import SwiftUI
import WidgetKit

struct PersonSmall: View {
    var shown: Shown
    var date: Date

    var body: some View {
        if let track = shown.listening.track {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 7) {
                    ArtView(image: shown.art, seed: track.id, size: 78)
                    VStack(alignment: .leading, spacing: 5) {
                        AvatarView(image: shown.avatar, name: shown.name, size: 30)
                        Text(shown.name).font(.system(size: 12, weight: .semibold)).lineLimit(1)
                        StatusIcon(listening: shown.listening)
                    }
                }
                Spacer(minLength: 6)
                Text(track.name).font(.system(size: 14, weight: .semibold)).lineLimit(1)
                Text(track.artists).font(.system(size: 12)).foregroundStyle(.white.opacity(0.7)).lineLimit(1)
                Group {
                    if case .idle = shown.listening {
                        Text(shown.listening.status(at: date)).font(.system(size: 11, weight: .medium)).foregroundStyle(.white.opacity(0.6)).lineLimit(1)
                    } else {
                        ProgressLine(listening: shown.listening)
                    }
                }
                .padding(.top, 5)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else {
            PersonAway(shown: shown, date: date, avatar: 46)
        }
    }
}

struct PersonMedium: View {
    var shown: Shown
    var date: Date

    var body: some View {
        if let track = shown.listening.track {
            HStack(spacing: 14) {
                ArtView(image: shown.art, seed: track.id, size: 136)
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 8) {
                        AvatarView(image: shown.avatar, name: shown.name, size: 34)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(shown.name).font(.system(size: 14, weight: .bold)).lineLimit(1)
                            HStack(spacing: 4) {
                                StatusIcon(listening: shown.listening, size: 10)
                                Text(shown.listening.status(at: date)).font(.system(size: 11, weight: .medium)).foregroundStyle(.white.opacity(0.7)).lineLimit(1)
                            }
                        }
                    }
                    Spacer(minLength: 6)
                    Text(track.name).font(.system(size: 17, weight: .bold)).lineLimit(2)
                    Text(track.artists).font(.system(size: 13)).foregroundStyle(.white.opacity(0.7)).lineLimit(1).padding(.top, 2)
                    Spacer(minLength: 6)
                    Times(listening: shown.listening, track: track)
                }
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        } else {
            PersonAway(shown: shown, date: date, avatar: 56)
        }
    }
}

struct Times: View {
    var listening: Listening
    var track: Track

    var body: some View {
        switch listening {
        case .playing(let s):
            VStack(spacing: 4) {
                ProgressLine(listening: listening)
                HStack {
                    Text(timerInterval: s.start...s.end, countsDown: false).frame(width: 44, alignment: .leading)
                    Spacer()
                    Text(clock(track.duration / 1000))
                }
                .font(.system(size: 10, weight: .medium).monospacedDigit())
                .foregroundStyle(.white.opacity(0.6))
            }
        case .paused(_, let fraction):
            VStack(spacing: 4) {
                ProgressLine(listening: listening)
                HStack {
                    Text(clock(track.duration / 1000 * fraction))
                    Spacer()
                    Text(clock(track.duration / 1000))
                }
                .font(.system(size: 10, weight: .medium).monospacedDigit())
                .foregroundStyle(.white.opacity(0.6))
            }
        default:
            EmptyView()
        }
    }
}

struct PersonAway: View {
    var shown: Shown
    var date: Date
    var avatar: CGFloat

    var body: some View {
        VStack(spacing: 8) {
            AvatarView(image: shown.avatar, name: shown.name, size: avatar)
            VStack(spacing: 2) {
                Text(shown.name).font(.system(size: 14, weight: .bold)).lineLimit(1)
                Text(shown.listening.status(at: date)).font(.system(size: 12)).foregroundStyle(.white.opacity(0.65)).lineLimit(2)
            }
            .multilineTextAlignment(.center)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct PersonRectangular: View {
    var shown: Shown
    var date: Date

    var body: some View {
        HStack(spacing: 8) {
            AvatarView(image: shown.avatar, name: shown.name, size: 28)
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 4) {
                    Text(shown.name).font(.system(size: 15, weight: .bold)).widgetAccentable()
                    if shown.listening.isPlaying {
                        Image(systemName: "waveform").font(.system(size: 11, weight: .bold))
                    }
                }
                if let track = shown.listening.track {
                    Text(track.name).font(.system(size: 14, weight: .medium)).lineLimit(1)
                    Text(shown.listening.isPlaying ? track.artists : shown.listening.status(at: date))
                        .font(.system(size: 13)).foregroundStyle(.secondary).lineLimit(1)
                } else {
                    Text(shown.listening.status(at: date)).font(.system(size: 13)).foregroundStyle(.secondary).lineLimit(2)
                }
            }
            Spacer(minLength: 0)
        }
    }
}

struct PersonCircular: View {
    var shown: Shown

    var body: some View {
        switch shown.listening {
        case .playing(let s):
            ProgressView(timerInterval: s.start...s.end, countsDown: false) { EmptyView() } currentValueLabel: { face }
                .progressViewStyle(.circular)
        case .paused(_, let fraction):
            Gauge(value: fraction) { EmptyView() } currentValueLabel: { face }
                .gaugeStyle(.accessoryCircularCapacity)
        default:
            ZStack {
                AccessoryWidgetBackground()
                face
            }
        }
    }

    private var face: some View {
        AvatarView(image: shown.avatar, name: shown.name, size: 40)
    }
}

struct PersonInline: View {
    var shown: Shown
    var date: Date

    var body: some View {
        if shown.listening.isPlaying, let track = shown.listening.track {
            Label("\(shown.name): \(track.name)", systemImage: "waveform")
        } else {
            Label("\(shown.name): \(shown.listening.status(at: date).lowercased())", systemImage: "music.note")
        }
    }
}

struct WidgetNote: View {
    var text: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "music.note.list").font(.system(size: 22, weight: .semibold)).foregroundStyle(Color.playing)
            Text(text).font(.system(size: 13, weight: .medium)).multilineTextAlignment(.center).foregroundStyle(.white.opacity(0.85))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
