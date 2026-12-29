import SwiftUI

private enum CueTheme {
    static let background = Color(hex: 0x101216)
    static let surface = Color(hex: 0x191D23)
    static let raised = Color(hex: 0x222831)
    static let orange = Color(hex: 0xFF9900)
    static let blue = Color(hex: 0x0066FF)
    static let olive = Color(hex: 0x808000)
    static let bronze = Color(hex: 0xB87614)
    static let muted = Color(hex: 0x9299A3)
    static let separator = Color.white.opacity(0.075)
}

private extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xff) / 255,
                  green: Double((hex >> 8) & 0xff) / 255,
                  blue: Double(hex & 0xff) / 255, opacity: 1)
    }
}

private struct CuePressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.spring(response: 0.26, dampingFraction: 0.78), value: configuration.isPressed)
    }
}

struct ContentView: View {
    @EnvironmentObject private var client: CuePilotClient
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selectedTab = 0
    @State private var showingSettings = false
    @State private var playlistURL = ""

    private var motion: Animation {
        reduceMotion ? .easeOut(duration: 0.16) : .spring(response: 0.36, dampingFraction: 0.86)
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack { dashboard }
                .tabItem { Label("Studio", systemImage: "waveform") }
                .tag(0)
            NavigationStack { library }
                .tabItem { Label("Library", systemImage: "square.stack.3d.up") }
                .tag(1)
            NavigationStack { imports }
                .tabItem { Label("Import", systemImage: "arrow.down.circle") }
                .tag(2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(CueTheme.background.ignoresSafeArea())
        .tint(CueTheme.orange)
        .preferredColorScheme(.dark)
        .toolbarBackground(.ultraThinMaterial, for: .tabBar)
                .sensoryFeedback(.selection, trigger: selectedTab)
        .sheet(isPresented: $showingSettings) {
            SettingsView()
                .environmentObject(client)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(28)
        }
        .task { await client.refresh() }
    }

    private var dashboard: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                topBar
                connectionCard
                metricsSection
                workspaceSection
                recentSection

                if !client.message.isEmpty {
                    Text(client.message)
                        .font(.footnote)
                        .foregroundStyle(CueTheme.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 28)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .background(CueTheme.background.ignoresSafeArea())
        .scrollIndicators(.hidden)
        .toolbar(.hidden, for: .navigationBar)
        .animation(motion, value: client.isOnline)
        .animation(motion, value: client.tracks.count)
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "waveform")
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(CueTheme.orange)
                .frame(width: 42, height: 42)
                .background(CueTheme.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 13, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text("CuePilot")
                    .font(.title2.weight(.bold))
                    .tracking(-0.4)
                    .foregroundStyle(.white)
                Text("DJ WORKSTATION")
                    .font(.caption2.weight(.medium))
                    .tracking(1.2)
                    .foregroundStyle(CueTheme.muted)
            }

            Spacer()

            Button {
                showingSettings = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(.thinMaterial, in: Circle())
                    .overlay(Circle().strokeBorder(.white.opacity(0.08), lineWidth: 1))
                    .contentShape(Circle())
            }
            .buttonStyle(CuePressStyle())
            .accessibilityLabel("Settings")
        }
        .padding(.vertical, 2)
    }

    private var connectionCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Circle()
                    .fill(client.isOnline ? Color.green : CueTheme.bronze)
                    .frame(width: 8, height: 8)
                Text(client.isOnline ? "CONNECTED" : "NOT CONNECTED")
                    .font(.caption2.weight(.semibold))
                    .tracking(0.9)
                    .foregroundStyle(client.isOnline ? Color.green : CueTheme.muted)
                Spacer()
                Text("WINDOWS AGENT")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(CueTheme.muted)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(client.isOnline ? "Your studio is ready" : "Connect your Windows agent")
                    .font(.title3.weight(.bold))
                    .tracking(-0.35)
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)

                Text(client.isOnline
                     ? "CuePilot is communicating with your music library."
                     : "Connect over your local network to manage your music and analysis jobs.")
                    .font(.subheadline)
                    .foregroundStyle(CueTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .lineSpacing(2)
            }

            Button {
                Task { await client.refresh() }
            } label: {
                HStack(spacing: 9) {
                    if client.isConnecting {
                        ProgressView().tint(.black)
                    } else {
                        Image(systemName: "arrow.clockwise")
                    }
                    Text(client.isConnecting ? "Checking…" : "Refresh connection")
                    Spacer()
                    Image(systemName: "arrow.right")
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.black)
                .padding(.horizontal, 16)
                .frame(height: 48)
                .background(CueTheme.orange, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(CuePressStyle())
            .disabled(client.isConnecting)
        }
        .padding(18)
        .background(CueTheme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(CueTheme.separator, lineWidth: 1)
        }
    }

    @ViewBuilder
    private var metricsSection: some View {
        if let status = client.status {
            VStack(alignment: .leading, spacing: 10) {
                sectionTitle("Agent status", eyebrow: "LIVE SYSTEM")
                HStack(spacing: 10) {
                    metricCard("CPU", value: String(format: "%.0f%%", status.cpu_percent), symbol: "cpu", tint: CueTheme.blue)
                    metricCard("MEMORY", value: String(format: "%.0f%%", status.ram_percent), symbol: "memorychip", tint: CueTheme.bronze)
                    metricCard("QUEUE", value: "\(status.job_count)", symbol: "waveform.path", tint: CueTheme.orange)
                }
            }
            .transition(.opacity.combined(with: .move(edge: .top)))
        } else {
            EmptyView()
        }
    }

    private var workspaceSection: some View {
        VStack(alignment: .leading, spacing: 11) {
            sectionTitle("Quick access", eyebrow: "YOUR WORKSPACE")
            HStack(spacing: 11) {
                workspaceTile("Library", detail: "Browse tracks", symbol: "square.stack.3d.up", tint: CueTheme.blue) {
                    withAnimation(motion) { selectedTab = 1 }
                }
                workspaceTile("Import", detail: "Add a playlist", symbol: "arrow.down.circle", tint: CueTheme.orange) {
                    withAnimation(motion) { selectedTab = 2 }
                }
            }
        }
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .firstTextBaseline) {
                sectionTitle("Recently added", eyebrow: "YOUR COLLECTION")
                Spacer()
                Button("See all") {
                    withAnimation(motion) { selectedTab = 1 }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(CueTheme.orange)
                .buttonStyle(CuePressStyle())
            }
            if client.tracks.isEmpty {
                emptyState
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(client.tracks.prefix(4))) { track in
                        trackRow(track)
                        if track.id != client.tracks.prefix(4).last?.id {
                            Rectangle().fill(CueTheme.separator).frame(height: 1).padding(.leading, 58)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .background(CueTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(CueTheme.separator, lineWidth: 1))
            }
        }
    }

    private var library: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                pageHeader("Library", subtitle: "LOCAL COLLECTION", trailing: "\(client.tracks.count) TRACKS")
                if client.tracks.isEmpty {
                    emptyState
                } else {
                    VStack(spacing: 0) {
                        ForEach(client.tracks) { track in
                            trackRow(track, showAnalyze: true)
                            Rectangle().fill(CueTheme.separator).frame(height: 1).padding(.leading, 58)
                        }
                    }
                    .padding(.horizontal, 14)
                    .background(CueTheme.surface, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 16)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .background(CueTheme.background.ignoresSafeArea())
        .scrollIndicators(.hidden)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { Task { await client.refresh() } } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .tint(CueTheme.orange)
            }
        }
    }

    private var imports: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                pageHeader("Import music", subtitle: "TRACK & PLAYLIST LINKS", trailing: "SPOTIFY · YOUTUBE")
                VStack(alignment: .leading, spacing: 16) {
                    Label("PASTE A LINK", systemImage: "link")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .tracking(1)
                        .foregroundStyle(CueTheme.orange)
                    TextField("Spotify track / playlist or YouTube video URL", text: $playlistURL, axis: .vertical)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .padding(15)
                        .background(CueTheme.background, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(CueTheme.separator, lineWidth: 1))
                        .accessibilityLabel("Playlist URL")
                    Button {
                        Task { await client.importLink(provider: "spotify", url: playlistURL) }
                    } label: {
                        Label("Import Spotify track / playlist", systemImage: "waveform")
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                    }
                    .font(.system(size: 12, weight: .bold))
                    .buttonStyle(.borderedProminent)
                    .tint(CueTheme.orange)
                    .buttonStyle(CuePressStyle())
                    Button {
                        Task { await client.importLink(provider: "youtube", url: playlistURL) }
                    } label: {
                        Label("Import YouTube video", systemImage: "play.rectangle")
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                    }
                    .font(.system(size: 12, weight: .bold))
                    .buttonStyle(.bordered)
                    .tint(CueTheme.blue)
                    .buttonStyle(CuePressStyle())
                    Text("Spotify links import track or playlist metadata. YouTube links import one video at a time using yt-dlp metadata extraction. CuePilot matches these entries to audio already in your local library; it does not rip or download music.")
                        .font(.footnote)
                        .foregroundStyle(CueTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(19)
                .background(CueTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(CueTheme.separator, lineWidth: 1))
                Text(client.message)
                    .font(.footnote)
                    .foregroundStyle(CueTheme.muted)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 20)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
        }
        .background(CueTheme.background.ignoresSafeArea())
        .scrollIndicators(.hidden)
        .toolbar(.hidden, for: .navigationBar)
    }

    private func pageHeader(_ title: String, subtitle: String, trailing: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(subtitle)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .tracking(1.8)
                .foregroundStyle(CueTheme.orange)
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(title)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .tracking(-0.7)
                    .foregroundStyle(.white)
                Spacer(minLength: 4)
                Text(trailing)
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(CueTheme.muted)
                    .lineLimit(1)
            }
        }
    }

    private func sectionTitle(_ title: String, eyebrow: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(eyebrow)
                .font(.caption2.weight(.semibold))
                .tracking(1.0)
                .foregroundStyle(CueTheme.muted)
            Text(title)
                .font(.headline.weight(.bold))
                .foregroundStyle(.white)
        }
    }

    private func metricCard(_ title: String, value: String, symbol: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 5) {
                Image(systemName: symbol)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(tint)
                Text(title)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(CueTheme.muted)
            }
            Text(value)
                .font(.title3.weight(.bold).monospacedDigit())
                .contentTransition(.numericText())
                .foregroundStyle(.white)
                .minimumScaleFactor(0.75)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(13)
        .background(CueTheme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(CueTheme.separator, lineWidth: 1))
    }

    private func workspaceTile(_ title: String, detail: String, symbol: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 11) {
                Image(systemName: symbol)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 38, height: 38)
                    .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(CueTheme.muted)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(CueTheme.muted)
            }
            .padding(13)
            .frame(maxWidth: .infinity, minHeight: 66)
            .background(CueTheme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(CueTheme.separator, lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(CuePressStyle())
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: "opticaldisc")
                .font(.system(size: 27, weight: .light))
                .foregroundStyle(CueTheme.orange)
            Text("Your library is waiting")
                .font(.headline)
                .foregroundStyle(.white)
            Text("Connect to your Windows agent and add your local music collection to see tracks here.")
                .font(.footnote)
                .foregroundStyle(CueTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(19)
        .background(CueTheme.surface, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 19, style: .continuous).strokeBorder(CueTheme.separator, lineWidth: 1))
    }

    private func trackRow(_ track: Track, showAnalyze: Bool = false) -> some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(CueTheme.orange.opacity(0.12))
                .frame(width: 44, height: 44)
                .overlay {
                    Image(systemName: "waveform")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(CueTheme.orange)
                }
            VStack(alignment: .leading, spacing: 4) {
                Text(track.title ?? URL(fileURLWithPath: track.path).lastPathComponent)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text("\(track.artist ?? "Unknown artist") · \(track.bpm.map { String(format: "%.1f BPM", $0) } ?? "BPM pending") · \(track.key ?? "Key pending")")
                    .font(.system(size: 10))
                    .foregroundStyle(CueTheme.muted)
                    .lineLimit(1)
                Text(track.status.uppercased())
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(Color(hex: 0xB5C46A))
            }
            Spacer(minLength: 4)
            if showAnalyze {
                Button("Analyze") {
                    Task { await client.analyze(trackID: track.id) }
                }
                .font(.system(size: 10, weight: .bold))
                .buttonStyle(.bordered)
                .tint(CueTheme.orange)
                .buttonStyle(CuePressStyle())
            }
        }
        .padding(.vertical, 12)
    }
}
