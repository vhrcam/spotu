import SwiftUI

struct AddPeopleView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var code = ""
    @State private var adding = false

    var body: some View {
        NavigationStack {
            Form {
                if let me = model.me, let link = URL(string: me.inviteUrl) {
                    Section {
                        ShareLink(item: link, message: Text("See what I'm playing on Spotify with spotu")) {
                            Label("Share your invite link", systemImage: "square.and.arrow.up")
                        }
                        LabeledContent("Your code", value: me.invite)
                            .font(.body.monospaced())
                    } header: {
                        Text("Invite someone")
                    } footer: {
                        Text("They open the link and connect their Spotify. They don't need the app to share what they play. If they have spotu, they can enter your code instead.")
                    }
                }
                Section {
                    TextField("6-letter code", text: $code)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .font(.body.monospaced())
                    Button(adding ? "Adding…" : "Add") {
                        adding = true
                        Task {
                            if await model.add(code: code) { dismiss() }
                            adding = false
                        }
                    }
                    .disabled(code.trimmingCharacters(in: .whitespaces).count < 6 || adding)
                } header: {
                    Text("Have someone's code?")
                } footer: {
                    if let error = model.error { Text(error).foregroundStyle(.red) }
                }
                Section {
                    Text("Spotify lets spotu have 5 accounts in total, and each one has to be added in the Spotify developer dashboard first.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Add someone")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }.plainBackground()
            }
        }
    }
}
