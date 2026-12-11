#if DEBUG
import SwiftUI
import WidgetKit

struct WidgetGallery: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var page = WidgetGallery.startPage

    var body: some View {
        VStack(spacing: 14) {
            Picker("Size", selection: $page) {
                Text("Small").tag(0)
                Text("Medium").tag(1)
                Text("Everyone").tag(2)
                Text("Lock Screen").tag(3)
            }
            .pickerStyle(.segmented)
            TimelineView(.periodic(from: .now, by: 1)) { context in
                if let snap = model.snapshot {
                    content(model.people.map { model.board.shown($0, in: snap, at: context.date) }, context.date)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .navigationTitle("Widget gallery")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button { dismiss() } label: { Image(systemName: "chevron.left").fontWeight(.semibold) }
            }
            .plainBackground()
        }
    }

    @ViewBuilder private func content(_ shown: [Shown], _ date: Date) -> some View {
        switch page {
        case 0:
            LazyVGrid(columns: [GridItem(.fixed(170), spacing: 16), GridItem(.fixed(170))], spacing: 16) {
                ForEach(shown) { tile(PersonSmall(shown: $0, date: date), 170, 170, $0.backdrop) }
            }
        case 1:
            VStack(spacing: 16) {
                ForEach(shown.prefix(3).filter { $0.listening.track != nil }) { tile(PersonMedium(shown: $0, date: date), 364, 170, $0.backdrop) }
            }
        case 2:
            VStack(spacing: 16) {
                tile(PeopleMedium(people: shown, date: date), 364, 170, .ink)
                tile(PeopleLarge(people: shown, date: date), 364, 382, .ink)
            }
        default:
            VStack(spacing: 14) {
                ForEach(shown) { person in
                    HStack(spacing: 14) {
                        PersonCircular(shown: person).frame(width: 72, height: 72)
                        PersonRectangular(shown: person, date: date).frame(width: 170, height: 72)
                    }
                }
                if let first = shown.first { PersonInline(shown: first, date: date).font(.subheadline) }
            }
            .padding(16)
            .frame(maxWidth: .infinity)
            .background(Color(red: 0.16, green: 0.2, blue: 0.3), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }

    private func tile<V: View>(_ view: V, _ width: CGFloat, _ height: CGFloat, _ background: Color) -> some View {
        view
            .padding(16)
            .frame(width: width, height: height)
            .background(background)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    static var startPage: Int {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-gallery"), i + 1 < args.count else { return 0 }
        return Int(args[i + 1]) ?? 0
    }
}
#endif
