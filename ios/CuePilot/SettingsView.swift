import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var client: CuePilotClient

    var body: some View {
        NavigationStack {
            Form {
                Section("Windows agent") {
                    TextField("Agent URL", text: $client.baseURL)
                        .textInputAutocapitalization(.never).keyboardType(.URL)
                    Button("Save address") {
                        client.saveURL()
                        Task { await client.refresh() }
                    }
                }
                Section("Pair device") {
                    SecureField("Pairing PIN", text: $client.pin)
                    Button("Pair with Windows agent") { Task { await client.pair() } }
                }
                Section("Device security") {
                    Button("Forget this paired device", role: .destructive) {
                        Task { await client.forgetThisDevice() }
                    }
                }
                Section {
                    Text("Prototype for a trusted local network only. Public remote access is not supported.")
                }
            }.navigationTitle("Settings")
        }.preferredColorScheme(.dark)
    }
}
