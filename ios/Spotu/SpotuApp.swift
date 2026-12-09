import SwiftUI

@main
struct SpotuApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            Group {
                if model.signedIn {
                    HomeView()
                } else {
                    ConnectView()
                }
            }
            .environment(model)
            .onOpenURL { model.handle($0) }
            .task(id: scenePhase) {
                guard scenePhase == .active else { return }
                Images.clearOld()
                while !Task.isCancelled {
                    await model.refresh()
                    try? await Task.sleep(for: .seconds(10))
                }
            }
        }
    }
}
