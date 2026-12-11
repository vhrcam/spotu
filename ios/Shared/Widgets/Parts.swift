import SwiftUI

struct ArtView: View {
    var image: UIImage?
    var seed: String
    var size: CGFloat

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().aspectRatio(contentMode: .fill)
            } else {
                ZStack {
                    seedColor(seed)
                    Image(systemName: "music.note").font(.system(size: size * 0.32, weight: .semibold)).foregroundStyle(.white.opacity(0.55))
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: max(4, size * 0.06), style: .continuous))
    }
}

struct AvatarView: View {
    var image: UIImage?
    var name: String
    var size: CGFloat

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().aspectRatio(contentMode: .fill)
            } else {
                ZStack {
                    seedColor(name).opacity(0.9)
                    Text(name.prefix(1).uppercased()).font(.system(size: size * 0.45, weight: .bold, design: .rounded)).foregroundStyle(.white)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .shadow(color: .black.opacity(0.35), radius: size * 0.12, y: size * 0.06)
    }
}

struct Bars: View {
    var animated = false
    var size: CGFloat = 12

    var body: some View {
        if animated {
            TimelineView(.animation) { context in
                bars(context.date.timeIntervalSinceReferenceDate)
            }
        } else {
            bars(nil)
        }
    }

    private func bars(_ time: Double?) -> some View {
        HStack(alignment: .bottom, spacing: size * 0.12) {
            ForEach(0..<3, id: \.self) { i in
                Capsule()
                    .fill(Color.playing)
                    .frame(width: size * 0.24, height: size * height(i, time))
            }
        }
        .frame(width: size, height: size, alignment: .bottom)
    }

    private func height(_ i: Int, _ time: Double?) -> CGFloat {
        guard let time else { return [0.55, 1, 0.7][i] }
        let speed = [6.1, 7.7, 5.3][i]
        let phase = [0.0, 1.9, 3.7][i]
        return 0.3 + 0.7 * abs(sin(time * speed / 2 + phase))
    }
}

struct LiveBars: View {
    var size: CGFloat = 12

    var body: some View {
        let start = Calendar.current.startOfDay(for: .now)
        HStack(alignment: .bottom, spacing: size * 0.12) {
            ForEach([0.0, 3.34, 6.67], id: \.self) { offset in
                Text(start.addingTimeInterval(-offset), style: .timer)
                    .font(.custom("SpotuBars-Regular", fixedSize: size))
                    .foregroundStyle(Color.playing)
                    .frame(width: size * 0.24, height: size, alignment: .bottom)
            }
        }
        .frame(width: size, height: size, alignment: .bottom)
    }
}

struct StatusIcon: View {
    var listening: Listening
    var size: CGFloat = 11

    var body: some View {
        switch listening {
        case .playing: LiveBars(size: size)
        case .paused: Image(systemName: "pause.fill").font(.system(size: size * 0.85, weight: .bold)).foregroundStyle(.white.opacity(0.7))
        case .idle: Image(systemName: "clock").font(.system(size: size * 0.85, weight: .semibold)).foregroundStyle(.white.opacity(0.6))
        case .off: Image(systemName: "eye.slash").font(.system(size: size * 0.85, weight: .semibold)).foregroundStyle(.white.opacity(0.6))
        }
    }
}

struct ProgressLine: View {
    var listening: Listening

    var body: some View {
        switch listening {
        case .playing(let s):
            ProgressView(timerInterval: s.start...s.end, countsDown: false) { EmptyView() } currentValueLabel: { EmptyView() }
                .progressViewStyle(.linear)
                .tint(.playing)
        case .paused(_, let fraction):
            ProgressView(value: fraction)
                .progressViewStyle(.linear)
                .tint(.white.opacity(0.5))
        default:
            EmptyView()
        }
    }
}

func seedColor(_ seed: String) -> Color {
    let n = seed.unicodeScalars.reduce(0) { ($0 * 31 + Int($1.value)) % 360 }
    return Color(hue: Double(n) / 360, saturation: 0.45, brightness: 0.45)
}

func clock(_ seconds: Double) -> String {
    let s = Int(seconds.rounded())
    return "\(s / 60):" + String(format: "%02d", s % 60)
}
