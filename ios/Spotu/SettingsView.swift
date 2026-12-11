import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var confirmDelete = false
    @State private var sharing = true

    var body: some View {
        NavigationStack {
            Form {
                if let me = model.me {
                    Section {
                        HStack(spacing: 12) {
                            AvatarView(image: model.board.avatars[me.id], name: me.name, size: 44)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(me.name).font(.headline)
                                Text("Connected to Spotify").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    Section {
                        Toggle("Share what I'm playing", isOn: $sharing)
                            .tint(.playing)
                            .onAppear { sharing = me.sharing }
                            .onChange(of: sharing) { _, on in
                                if on != model.me?.sharing { Task { await model.setSharing(on) } }
                            }
                    } footer: {
                        Text("When this is off, people see \"Not sharing right now\". Songs from a Spotify Private Session are never shared.")
                    }
                }
                Section("Friends") {
                    if model.people.isEmpty {
                        Text("No one yet").foregroundStyle(.secondary)
                    }
                    ForEach(model.people) { person in
                        HStack(spacing: 12) {
                            AvatarView(image: model.board.avatars[person.id], name: person.name, size: 30)
                            Text(person.name)
                            Spacer()
                            Button("Remove", role: .destructive) { Task { await model.remove(person) } }
                                .buttonStyle(.borderless)
                        }
                    }
                }
                Section {
                    Text("1. Touch and hold an empty spot on your Home Screen.")
                    Text("2. Tap Edit, then Add Widget.")
                    Text("3. Search for spotu and pick Now playing or Everyone.")
                    Text("4. To choose the person, touch and hold the widget and tap Edit Widget.")
                    Text("Lock Screen: touch and hold it, tap Customize, tap the box under the clock, then pick spotu.")
                } header: {
                    Text("Add the widget")
                } footer: {
                    Text("iPhone refreshes widgets on its own, about every 15 to 60 minutes. spotu lines up each person's next songs so the widget changes on time, and opening the app updates everything right away.")
                }
                .font(.subheadline)
                Section {
                    Button("Sign out") {
                        Task {
                            await model.signOut()
                            dismiss()
                        }
                    }
                    Button("Delete my spotu account", role: .destructive) { confirmDelete = true }
                }
                #if DEBUG
                Section("Debug") {
                    NavigationLink("Widget gallery") { WidgetGallery() }
                }
                #endif
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }.plainBackground()
            }
            .confirmationDialog("Delete your spotu account?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    Task {
                        await model.deleteAccount()
                        dismiss()
                    }
                }
            } message: {
                Text("This removes your Spotify connection and everyone you're connected with. Your Spotify account isn't touched.")
            }
        }
    }
}
