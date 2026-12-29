import SwiftUI

private enum CueTheme {
    static let background = Color(red: 0.055, green: 0.045, blue: 0.085)
    static let panel = Color(red: 0.105, green: 0.085, blue: 0.15)
    static let purple = Color(red: 0.62, green: 0.38, blue: 0.98)
    static let muted = Color(red: 0.65, green: 0.62, blue: 0.72)
}

struct ContentView: View {
    @EnvironmentObject var client: CuePilotClient
    @State private var selectedTab = 0
    @State private var showingSettings = false
    @State private var playlistURL = ""

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack { dashboard }
                .tabItem { Label("Home", systemImage: "square.grid.2x2.fill") }
                .tag(0)
            NavigationStack { library }
                .tabItem { Label("Library", systemImage: "music.note.list") }
                .tag(1)
            NavigationStack { imports }
                .tabItem { Label("Import", systemImage: "arrow.down.circle") }
                .tag(2)
        }
        .tint(CueTheme.purple)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showingSettings) {
            SettingsView().environmentObject(client)
        }
        .task { await client.refresh() }
    }

    private var dashboard: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                connectionCard
                if let status = client.status {
                    HStack(spacing: 12) {
                        metric("CPU", value: String(format: "%.0f%%", status.cpu_percent), icon: "cpu")
                        metric("MEMORY", value: String(format: "%.0f%%", status.ram_percent), icon: "memorychip")
                        metric("ACTIVE JOBS", value: "\(status.job_count)", icon: "waveform.path")
                    }
                }
                sectionTitle("Quick actions", subtitle: "Manage your local music workflow")
                HStack(spacing: 12) {
                    actionCard("Open library", detail: "\(client.tracks.count) tracks", icon: "music.note.list") { selectedTab = 1 }
                    actionCard("Import playlist", detail: "Spotify / YouTube", icon: "link") { selectedTab = 2 }
                }
                sectionTitle("Recently added", subtitle: "Your latest local tracks")
                if client.tracks.isEmpty {
                    emptyCard(icon: "music.note", title: "Your library is empty", detail: "Pair your iPhone and add music from the Windows agent.")
                } else {
                    ForEach(client.tracks.prefix(3)) { track in
                        trackRow(track)
                    }
                }
                Text(client.message)
                    .font(.footnote)
                    .foregroundStyle(CueTheme.muted)
                    .padding(.top, 2)
            }
            .padding(18)
        }
        .background(CueTheme.background.ignoresSafeArea())
        .navigationBarHidden(true)
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 5) {
                Text("CUEPILOT").font(.caption.weight(.bold)).tracking(3).foregroundStyle(CueTheme.purple)
                Text("Your DJ workspace").font(.largeTitle.bold())
            }
            Spacer()
            Button { showingSettings = true } label: {
                Image(systemName: "gearshape.fill")
                    .font(.title3)
                    .foregroundStyle(.white)
                    .frame(width: 46, height: 46)
                    .background(CueTheme.panel, in: RoundedRectangle(cornerRadius: 15))
            }
        }
        .padding(.top, 12)
    }

    private var connectionCard: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle().fill(client.isOnline ? Color.green.opacity(0.16) : Color.orange.opacity(0.16)).frame(width: 48, height: 48)
                Image(systemName: client.isOnline ? "checkmark.icloud.fill" : "icloud.slash")
                    .font(.title2).foregroundStyle(client.isOnline ? .green : .orange)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(client.isOnline ? "Windows agent online" : "Windows agent offline")
                    .font(.headline)
                Text(client.message).font(.caption).foregroundStyle(CueTheme.muted).lineLimit(2)
            }
            Spacer(minLength: 4)
            Button {
                Task { await client.refresh() }
            } label: {
                if client.isConnecting { ProgressView().tint(.white) }
                else { Image(systemName: "arrow.clockwise").font(.headline) }
            }
            .disabled(client.isConnecting)
            .buttonStyle(.borderedProminent)
            .tint(CueTheme.purple)
        }
        .padding(16)
        .background(CueTheme.panel, in: RoundedRectangle(cornerRadius: 20))
    }

    private var library: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                sectionTitle("Music library", subtitle: "\(client.tracks.count) tracks on your Windows PC")
                if client.tracks.isEmpty {
                    emptyCard(icon: "opticaldisc", title: "No tracks yet", detail: "Connect and pair with your Windows agent, then add tracks to its library.")
                } else {
                    ForEach(client.tracks) { track in trackRow(track, showAnalyze: true) }
                }
            }.padding(18)
        }
        .background(CueTheme.background.ignoresSafeArea())
        .navigationTitle("Library")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { Task { await client.refresh() } } label: { Image(systemName: "arrow.clockwise") }
            }
        }
    }

    private var imports: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                sectionTitle("Playlist import", subtitle: "Bring playlist metadata into CuePilot")
                VStack(alignment: .leading, spacing: 14) {
                    Label("Playlist URL", systemImage: "link").font(.headline)
                    TextField("Paste Spotify or YouTube URL", text: $playlistURL, axis: .vertical)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        .padding(13)
                        .background(CueTheme.background, in: RoundedRectangle(cornerRadius: 12))
                    Button {
                        Task { await client.importPlaylist(provider: "spotify", url: playlistURL) }
                    } label: {
                        Label("Import from Spotify", systemImage: "waveform")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent).tint(CueTheme.purple)
                    Button {
                        Task { await client.importPlaylist(provider: "youtube", url: playlistURL) }
                    } label: {
                        Label("Import from YouTube", systemImage: "play.rectangle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(CueTheme.purple)
                    Text("Imports playlist metadata only. CuePilot matches entries against your local audio files; it does not download music.")
                        .font(.caption).foregroundStyle(CueTheme.muted)
                }
                .padding(16)
                .background(CueTheme.panel, in: RoundedRectangle(cornerRadius: 20))
                Text(client.message).font(.footnote).foregroundStyle(CueTheme.muted)
            }.padding(18)
        }
        .background(CueTheme.background.ignoresSafeArea())
        .navigationTitle("Import")
    }

    private func sectionTitle(_ title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.title2.bold())
            Text(subtitle).font(.caption).foregroundStyle(CueTheme.muted)
        }
    }

    private func metric(_ title: String, value: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: icon).foregroundStyle(CueTheme.purple)
            Text(value).font(.title2.bold().monospacedDigit())
            Text(title).font(.system(size: 9, weight: .bold)).tracking(1).foregroundStyle(CueTheme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(CueTheme.panel, in: RoundedRectangle(cornerRadius: 16))
    }

    private func actionCard(_ title: String, detail: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: icon).font(.title2).foregroundStyle(CueTheme.purple)
                Text(title).font(.headline).foregroundStyle(.white)
                Text(detail).font(.caption).foregroundStyle(CueTheme.muted)
            }
            .frame(maxWidth: .infinity, minHeight: 104, alignment: .leading)
            .padding(14)
            .background(CueTheme.panel, in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    private func emptyCard(icon: String, title: String, detail: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.title).foregroundStyle(CueTheme.purple)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(detail).font(.caption).foregroundStyle(CueTheme.muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(CueTheme.panel, in: RoundedRectangle(cornerRadius: 16))
    }

    private func trackRow(_ track: Track, showAnalyze: Bool = false) -> some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 11)
                .fill(CueTheme.purple.opacity(0.18))
                .frame(width: 44, height: 44)
                .overlay(Image(systemName: "waveform").foregroundStyle(CueTheme.purple))
            VStack(alignment: .leading, spacing: 4) {
                Text(track.title ?? URL(fileURLWithPath: track.path).lastPathComponent)
                    .font(.subheadline.weight(.semibold)).lineLimit(1)
                Text("\(track.artist ?? "Unknown artist") · \(track.bpm.map { String(format: "%.1f BPM", $0) } ?? "BPM pending") · \(track.key ?? "Key pending")")
                    .font(.caption2).foregroundStyle(CueTheme.muted).lineLimit(1)
                Text(track.status.uppercased()).font(.system(size: 9, weight: .bold)).tracking(1).foregroundStyle(CueTheme.purple)
            }
            Spacer(minLength: 4)
            if showAnalyze {
                Button("Analyze") { Task { await client.analyze(trackID: track.id) } }
                    .font(.caption.weight(.semibold))
                    .buttonStyle(.bordered).tint(CueTheme.purple)
            }
        }
        .padding(12)
        .background(CueTheme.panel, in: RoundedRectangle(cornerRadius: 15))
    }
}
