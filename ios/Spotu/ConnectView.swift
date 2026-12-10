import AuthenticationServices
import SwiftUI

struct ConnectView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.webAuthenticationSession) private var webAuthenticationSession
    @State private var connecting = false

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            Bars(animated: true, size: 46)
            Text("spotu").font(.system(size: 46, weight: .heavy, design: .rounded))
            Text("See what your friends are playing on Spotify, right on your Home Screen and Lock Screen.")
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Spacer()
            if let error = model.error {
                Text(error).font(.footnote).foregroundStyle(.red).multilineTextAlignment(.center)
            }
            Button {
                connecting = true
                Task {
                    await model.connect(using: webAuthenticationSession)
                    connecting = false
                }
            } label: {
                Text(connecting ? "Connecting…" : "Connect Spotify")
                    .font(.headline)
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.playing, in: Capsule())
            }
            .disabled(connecting)
            Text("spotu only reads what you're playing. You can stop sharing anytime.")
                .font(.footnote)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            #if DEBUG
            Button("Use demo data") {
                Task {
                    if let token = try? await API.devSeed() { await model.signIn(token) }
                }
            }
            .font(.footnote)
            #endif
        }
        .padding(24)
        #if DEBUG
        .task {
            if ProcessInfo.processInfo.arguments.contains("-demo"), let token = try? await API.devSeed() {
                await model.signIn(token)
            }
        }
        #endif
    }
}
