import SwiftUI

struct ContentView: View {
    @EnvironmentObject var client: CuePilotClient
    @State private var settings = false
    @State private var playlistURL = ""

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.07, green: 0.05, blue: 0.12).ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading) {
                            Text("CUEPILOT").font(.caption).tracking(3).foregroundStyle(.purple)
                            Text("Dashboard").font(.largeTitle.bold())
                            Text(client.message).font(.caption).foregroundStyle(.secondary)
                        }
                        if let status = client.status {
                            HStack {
                                metric("CPU", String(format: "%.0f%%", status.cpu_percent))
                                metric("RAM", String(format: "%.0f%%", status.ram_percent))
                                metric("Jobs", "\(status.job_count)")
                            }
                        }
                        Button("Refresh status and library") { Task { await client.refresh() } }
                            .buttonStyle(.borderedProminent).tint(.purple)

                        VStack(alignment: .leading, spacing: 10) {
                            Text("Playlist metadata").font(.headline)
                            TextField("Spotify or YouTube playlist URL", text: $playlistURL)
                                .textInputAutocapitalization(.never).keyboardType(.URL)
                                .padding(12).background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 9))
                            HStack {
                                Button("Spotify") { Task { await client.importPlaylist(provider: "spotify", url: playlistURL) } }
                                    .buttonStyle(.borderedProminent).tint(.purple)
                                Button("YouTube") { Task { await client.importPlaylist(provider: "youtube", url: playlistURL) } }
                                    .buttonStyle(.bordered).tint(.purple)
                            }
                            Text("Metadata only. Matches are suggestions against your local files; no audio is downloaded.")
                                .font(.caption).foregroundStyle(.secondary)
                        }.padding().frame(maxWidth: .infinity, alignment: .leading)
                            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))

                        VStack(alignment: .leading, spacing: 10) {
                            Text("Library").font(.headline)
                            if client.tracks.isEmpty {
                                Text("No tracks loaded or device not paired.").foregroundStyle(.secondary)
                            }
                            ForEach(client.tracks) { track in
                                HStack {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(track.title ?? URL(fileURLWithPath: track.path).lastPathComponent)
                                            .font(.headline)
                                        Text("\(track.artist ?? "Unknown artist") · \(track.status) · \(track.bpm.map { String(format: "%.1f BPM", $0) } ?? "BPM pending") · \(track.key ?? "Key pending")")
                                            .font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Button("Analyse") { Task { await client.analyze(trackID: track.id) } }
                                        .buttonStyle(.bordered).tint(.purple)
                                }.padding(.vertical, 5)
                            }
                        }.padding().frame(maxWidth: .infinity, alignment: .leading)
                            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
                    }.padding()
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { settings = true } label: { Image(systemName: "gearshape") }
                }
            }
            .sheet(isPresented: $settings) { SettingsView().environmentObject(client) }
            .task { await client.refresh() }
        }.preferredColorScheme(.dark)
    }

    func metric(_ name: String, _ value: String) -> some View {
        VStack(alignment: .leading) {
            Text(name).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title2.bold())
        }.frame(maxWidth: .infinity, alignment: .leading)
            .padding().background(.purple.opacity(0.2), in: RoundedRectangle(cornerRadius: 12))
    }
}
