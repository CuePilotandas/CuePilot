import SwiftUI

private enum CueTheme {
    static let background = Color(hex: 0x101216)
    static let surface = Color(hex: 0x191D23)
    static let raised = Color(hex: 0x222831)
    static let orange = Color(hex: 0xFF9900)
    static let amber = Color(hex: 0xFF9F00)
    static let blue = Color(hex: 0x0066FF)
    static let olive = Color(hex: 0x808000)
    static let bronze = Color(hex: 0xB87614)
    static let muted = Color(hex: 0x9299A3)
    static let line = Color.white.opacity(0.08)
}

private extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xff) / 255,
                  green: Double((hex >> 8) & 0xff) / 255,
                  blue: Double(hex & 0xff) / 255, opacity: 1)
    }
}

struct ContentView: View {
    @EnvironmentObject var client: CuePilotClient
    @State private var selectedTab = 0
    @State private var showingSettings = false
    @State private var playlistURL = ""

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack { dashboard }
                .tabItem { Label("Studio", systemImage: "slider.horizontal.3") }.tag(0)
            NavigationStack { library }
                .tabItem { Label("Library", systemImage: "square.stack") }.tag(1)
            NavigationStack { imports }
                .tabItem { Label("Import", systemImage: "arrow.down.to.line") }.tag(2)
        }
        .tint(CueTheme.orange)
        .preferredColorScheme(.dark)
        .toolbarBackground(CueTheme.surface, for: .tabBar)
        .sheet(isPresented: $showingSettings) { SettingsView().environmentObject(client) }
        .task { await client.refresh() }
    }

    private var dashboard: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                topBar
                heroPanel
                if let status = client.status {
                    HStack(spacing: 10) {
                        metric("CPU LOAD", value: String(format: "%.0f%%", status.cpu_percent), icon: "cpu", accent: CueTheme.blue)
                        metric("MEMORY", value: String(format: "%.0f%%", status.ram_percent), icon: "memorychip", accent: CueTheme.bronze)
                        metric("QUEUE", value: "\(status.job_count)", icon: "waveform.path", accent: CueTheme.orange)
                    }
                } else {
                    offlinePanel
                }
                HStack {
                    sectionHeading("Workspace", detail: "YOUR MUSIC SYSTEM")
                    Spacer()
                    Text("\(client.tracks.count) TRACKS").font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(1).foregroundStyle(CueTheme.muted)
                }
                HStack(spacing: 12) {
                    actionTile("Library", subtitle: "Browse collection", symbol: "square.stack.fill", accent: CueTheme.blue) { selectedTab = 1 }
                    actionTile("Playlist import", subtitle: "Spotify / YouTube", symbol: "arrow.down.to.line", accent: CueTheme.orange) { selectedTab = 2 }
                }
                sectionHeading("Recently added", detail: "LATEST IN YOUR COLLECTION")
                if client.tracks.isEmpty {
                    emptyState
                } else {
                    VStack(spacing: 0) {
                        ForEach(client.tracks.prefix(4)) { track in
                            trackRow(track)
                            if track.id != client.tracks.prefix(4).last?.id { Rectangle().fill(CueTheme.line).frame(height: 1).padding(.leading, 58) }
                        }
                    }
                    .padding(.horizontal, 14)
                    .background(CueTheme.surface, in: RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(CueTheme.line, lineWidth: 1))
                }
                Text(client.message).font(.caption).foregroundStyle(CueTheme.muted).padding(.bottom, 8)
            }
            .padding(.horizontal, 18).padding(.top, 12)
        }
        .background(CueTheme.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    private var topBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 7) {
                    Image(systemName: "waveform").foregroundStyle(CueTheme.orange)
                    Text("CUEPILOT").tracking(3).foregroundStyle(.white)
                }.font(.system(size: 12, weight: .black, design: .rounded))
                Text("DJ WORKSTATION").font(.system(size: 9, weight: .bold, design: .monospaced)).tracking(2).foregroundStyle(CueTheme.muted)
            }
            Spacer()
            Button { showingSettings = true } label: {
                Image(systemName: "slider.horizontal.3").font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white).frame(width: 42, height: 42)
                    .background(CueTheme.raised, in: RoundedRectangle(cornerRadius: 13))
                    .overlay(RoundedRectangle(cornerRadius: 13).stroke(CueTheme.line, lineWidth: 1))
            }
        }
    }

    private var heroPanel: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Label("SYSTEM OVERVIEW", systemImage: "circle.grid.3x3.fill")
                    .font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(1.2)
                    .foregroundStyle(CueTheme.orange)
                Spacer()
                Circle().fill(client.isOnline ? CueTheme.olive : CueTheme.bronze).frame(width: 7, height: 7)
                Text(client.isOnline ? "CONNECTED" : "OFFLINE")
                    .font(.system(size: 9, weight: .bold, design: .monospaced)).tracking(1)
                    .foregroundStyle(client.isOnline ? Color(hex: 0xB5C46A) : CueTheme.muted)
            }
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(client.isOnline ? "Ready to mix." : "Agent not found.")
                        .font(.system(size: 27, weight: .bold, design: .rounded)).foregroundStyle(.white)
                    Text(client.isOnline ? "Your Windows engine is responding." : "Start CuePilot on your Windows PC.")
                        .font(.caption).foregroundStyle(CueTheme.muted)
                }
                Spacer()
                ZStack {
                    Circle().stroke(CueTheme.orange.opacity(0.18), lineWidth: 1).frame(width: 68, height: 68)
                    Circle().trim(from: 0, to: client.isOnline ? 0.78 : 0.18)
                        .stroke(CueTheme.orange, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .frame(width: 68, height: 68).rotationEffect(.degrees(-90))
                    Image(systemName: "waveform").font(.system(size: 23, weight: .medium)).foregroundStyle(CueTheme.orange)
                }
            }
            Button { Task { await client.refresh() } } label: {
                HStack {
                    if client.isConnecting { ProgressView().tint(.black) }
                    else { Image(systemName: "arrow.clockwise") }
                    Text(client.isConnecting ? "CHECKING AGENT" : "REFRESH CONNECTION")
                    Spacer()
                    Image(systemName: "arrow.up.right")
                }
                .font(.system(size: 10, weight: .black, design: .monospaced)).tracking(1)
                .foregroundStyle(.black).padding(.horizontal, 14).frame(height: 42)
                .background(CueTheme.orange, in: RoundedRectangle(cornerRadius: 11))
            }.disabled(client.isConnecting)
        }
        .padding(18)
        .background(LinearGradient(colors: [Color(hex: 0x29251D), CueTheme.surface, CueTheme.surface], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(CueTheme.orange.opacity(0.25), lineWidth: 1))
    }

    private var offlinePanel: some View {
        HStack(spacing: 10) {
            Image(systemName: "chart.bar.xaxis").foregroundStyle(CueTheme.blue)
            Text("Live system metrics appear when the Windows agent connects.")
                .font(.caption).foregroundStyle(CueTheme.muted)
        }.padding(14).frame(maxWidth: .infinity, alignment: .leading)
            .background(CueTheme.surface, in: RoundedRectangle(cornerRadius: 14))
    }

    private var library: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                pageHeader("Library", subtitle: "LOCAL COLLECTION", count: "\(client.tracks.count) TRACKS")
                if client.tracks.isEmpty { emptyState }
                else {
                    VStack(spacing: 0) {
                        ForEach(client.tracks) { track in
                            trackRow(track, showAnalyze: true)
                            Rectangle().fill(CueTheme.line).frame(height: 1).padding(.leading, 58)
                        }
                    }.padding(.horizontal, 14).background(CueTheme.surface, in: RoundedRectangle(cornerRadius: 18))
                }
            }.padding(18)
        }
        .background(CueTheme.background.ignoresSafeArea())
        .toolbar { ToolbarItem(placement: .topBarTrailing) { Button { Task { await client.refresh() } } label: { Image(systemName: "arrow.clockwise") }.tint(CueTheme.orange) } }
    }

    private var imports: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                pageHeader("Import desk", subtitle: "PLAYLIST METADATA", count: "SPOTIFY · YOUTUBE")
                VStack(alignment: .leading, spacing: 14) {
                    Label("PLAYLIST SOURCE", systemImage: "link").font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(1).foregroundStyle(CueTheme.orange)
                    TextField("Paste playlist URL", text: $playlistURL, axis: .vertical)
                        .textInputAutocapitalization(.never).keyboardType(.URL).padding(14)
                        .background(CueTheme.background, in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(CueTheme.line, lineWidth: 1))
                    Button { Task { await client.importPlaylist(provider: "spotify", url: playlistURL) } } label: {
                        Label("IMPORT FROM SPOTIFY", systemImage: "waveform").frame(maxWidth: .infinity).frame(height: 46)
                    }.font(.system(size: 11, weight: .black, design: .monospaced)).buttonStyle(.borderedProminent).tint(CueTheme.orange)
                    Button { Task { await client.importPlaylist(provider: "youtube", url: playlistURL) } } label: {
                        Label("IMPORT FROM YOUTUBE", systemImage: "play.rectangle").frame(maxWidth: .infinity).frame(height: 46)
                    }.font(.system(size: 11, weight: .black, design: .monospaced)).buttonStyle(.bordered).tint(CueTheme.blue)
                    Text("CuePilot imports playlist metadata and matches it against audio already in your local library. It does not download music.")
                        .font(.caption).foregroundStyle(CueTheme.muted)
                }
                .padding(18).background(CueTheme.surface, in: RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(CueTheme.line, lineWidth: 1))
                Text(client.message).font(.caption).foregroundStyle(CueTheme.muted)
            }.padding(18)
        }.background(CueTheme.background.ignoresSafeArea()).toolbar(.hidden, for: .navigationBar)
    }

    private func pageHeader(_ title: String, subtitle: String, count: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(subtitle).font(.system(size: 9, weight: .bold, design: .monospaced)).tracking(2).foregroundStyle(CueTheme.orange)
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.system(size: 29, weight: .bold, design: .rounded))
                Spacer()
                Text(count).font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundStyle(CueTheme.muted)
            }
        }.padding(.top, 8)
    }

    private func sectionHeading(_ title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(detail).font(.system(size: 9, weight: .bold, design: .monospaced)).tracking(1.5).foregroundStyle(CueTheme.muted)
            Text(title).font(.system(size: 21, weight: .bold, design: .rounded)).foregroundStyle(.white)
        }
    }

    private func metric(_ title: String, value: String, icon: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 11) {
            Image(systemName: icon).font(.system(size: 13, weight: .semibold)).foregroundStyle(accent)
            Text(value).font(.system(size: 22, weight: .bold, design: .rounded).monospacedDigit()).foregroundStyle(.white)
            Text(title).font(.system(size: 8, weight: .bold, design: .monospaced)).tracking(1).foregroundStyle(CueTheme.muted)
        }.frame(maxWidth: .infinity, alignment: .leading).padding(13)
            .background(CueTheme.surface, in: RoundedRectangle(cornerRadius: 15))
            .overlay(RoundedRectangle(cornerRadius: 15).stroke(CueTheme.line, lineWidth: 1))
    }

    private func actionTile(_ title: String, subtitle: String, symbol: String, accent: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 13) {
                Image(systemName: symbol).font(.system(size: 19, weight: .semibold)).foregroundStyle(accent)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.system(size: 15, weight: .bold, design: .rounded)).foregroundStyle(.white)
                    Text(subtitle).font(.system(size: 10)).foregroundStyle(CueTheme.muted)
                }
            }.frame(maxWidth: .infinity, minHeight: 105, alignment: .leading).padding(15)
                .background(CueTheme.surface, in: RoundedRectangle(cornerRadius: 17))
                .overlay(RoundedRectangle(cornerRadius: 17).stroke(CueTheme.line, lineWidth: 1))
        }.buttonStyle(.plain)
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 9) {
            Image(systemName: "opticaldisc").font(.system(size: 28)).foregroundStyle(CueTheme.orange)
            Text("Nothing in the library yet").font(.headline)
            Text("Connect to your Windows agent and add your local music collection to get started.")
                .font(.caption).foregroundStyle(CueTheme.muted)
        }.frame(maxWidth: .infinity, alignment: .leading).padding(18)
            .background(CueTheme.surface, in: RoundedRectangle(cornerRadius: 17))
            .overlay(RoundedRectangle(cornerRadius: 17).stroke(CueTheme.line, lineWidth: 1))
    }

    private func trackRow(_ track: Track, showAnalyze: Bool = false) -> some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 11).fill(CueTheme.orange.opacity(0.12)).frame(width: 44, height: 44)
                .overlay(Image(systemName: "waveform").foregroundStyle(CueTheme.orange))
            VStack(alignment: .leading, spacing: 4) {
                Text(track.title ?? URL(fileURLWithPath: track.path).lastPathComponent)
                    .font(.system(size: 13, weight: .semibold)).foregroundStyle(.white).lineLimit(1)
                Text("\(track.artist ?? "Unknown artist") · \(track.bpm.map { String(format: "%.1f BPM", $0) } ?? "BPM pending") · \(track.key ?? "Key pending")")
                    .font(.system(size: 10)).foregroundStyle(CueTheme.muted).lineLimit(1)
                Text(track.status.uppercased()).font(.system(size: 8, weight: .bold, design: .monospaced)).tracking(1).foregroundStyle(CueTheme.olive)
            }
            Spacer(minLength: 4)
            if showAnalyze {
                Button("ANALYZE") { Task { await client.analyze(trackID: track.id) } }
                    .font(.system(size: 9, weight: .black, design: .monospaced))
                    .buttonStyle(.bordered).tint(CueTheme.orange)
            }
        }.padding(.vertical, 12)
    }
}
