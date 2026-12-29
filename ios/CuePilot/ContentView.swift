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
            VStack(alignment: .leading, spacing: 17) {
                topBar
                connectionCard
                metricsSection
                workspaceSection
                recentSection
                Text(client.message)
                    .font(.footnote)
                    .foregroundStyle(CueTheme.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, 8)
            }
            .padding(.horizontal, 18)
            .padding(.top, 6)
            .padding(.bottom, 12)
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
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Image(systemName: "waveform.path")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(CueTheme.orange)
                    Text("CUEPILOT")
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .tracking(2.6)
                        .foregroundStyle(.white)
                }
                Text("DJ WORKSTATION")
                    .font(.system(size: 8, weight: .semibold, design: .monospaced))
                    .tracking(2)
                    .foregroundStyle(CueTheme.muted)
            }
            Spacer()
            Button { showingSettings = true } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(.ultraThinMaterial, in: Circle())
                    .overlay(Circle().strokeBorder(.white.opacity(0.09), lineWidth: 1))
                    .contentShape(Circle())
            }
            .buttonStyle(CuePressStyle())
            .accessibilityLabel("Settings")
        }
        .padding(.vertical, 4)
    }

    private var connectionCard: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                Label("WINDOWS AGENT", systemImage: "desktopcomputer")
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .tracking(1.1)
                    .foregroundStyle(CueTheme.orange)
                Spacer()
                HStack(spacing: 7) {
                    Circle()
                        .fill(client.isOnline ? Color(hex: 0xA7C66B) : CueTheme.bronze)
                        .frame(width: 7, height: 7)
                    Text(client.isOnline ? "ONLINE" : "OFFLINE")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .tracking(1)
                        .foregroundStyle(client.isOnline ? Color(hex: 0xB9D58A) : CueTheme.muted)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(.white.opacity(0.055), in: Capsule())
            }

            HStack(alignment: .center, spacing: 14) {
                VStack(alignment: .leading, spacing: 7) {
                    Text(client.isOnline ? "Ready to mix." : "Your studio, within reach.")
                        .font(.system(size: 23, weight: .bold, design: .rounded))
                        .tracking(-0.7)
                        .lineSpacing(0)
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(client.isOnline ? "The Windows engine is responding." : "Connect to your Windows agent to get started.")
                        .font(.subheadline)
                        .foregroundStyle(CueTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                ZStack {
                    Circle().stroke(CueTheme.orange.opacity(0.14), lineWidth: 1).frame(width: 52, height: 52)
                    Circle()
                        .trim(from: 0, to: client.isOnline ? 0.78 : 0.16)
                        .stroke(CueTheme.orange, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        .frame(width: 52, height: 52)
                        .rotationEffect(.degrees(-90))
                    Image(systemName: "waveform")
                        .font(.system(size: 19, weight: .medium))
                        .foregroundStyle(CueTheme.orange)
                }
                .accessibilityHidden(true)
            }

            Button {
                Task { await client.refresh() }
            } label: {
                HStack(spacing: 9) {
                    if client.isConnecting {
                        ProgressView().tint(.black).scaleEffect(0.82)
                    } else {
                        Image(systemName: "arrow.clockwise")
                    }
                    Text(client.isConnecting ? "CHECKING CONNECTION" : "REFRESH CONNECTION")
                    Spacer()
                    Image(systemName: "arrow.up.right")
                }
                .font(.system(size: 9, weight: .heavy, design: .monospaced))
                .tracking(0.8)
                .foregroundStyle(.black)
                .padding(.horizontal, 16)
                .frame(height: 42)
                .background(CueTheme.orange, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(CuePressStyle())
            .disabled(client.isConnecting)
        }
        .padding(16)
        .background {
            RoundedRectangle(cornerRadius: 25, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0x30271B), CueTheme.surface, CueTheme.surface],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(alignment: .topTrailing) {
                    Circle()
                        .fill(CueTheme.orange.opacity(0.08))
                        .frame(width: 150, height: 150)
                        .blur(radius: 38)
                        .offset(x: 45, y: -65)
                        .allowsHitTesting(false)
                }
        }
        .clipShape(RoundedRectangle(cornerRadius: 25, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 25, style: .continuous)
                .strokeBorder(CueTheme.orange.opacity(0.2), lineWidth: 1)
        }
    }

    @ViewBuilder
    private var metricsSection: some View {
        if let status = client.status {
            HStack(spacing: 10) {
                metricCard("CPU", value: String(format: "%.0f%%", status.cpu_percent), symbol: "cpu", tint: CueTheme.blue)
                metricCard("MEMORY", value: String(format: "%.0f%%", status.ram_percent), symbol: "memorychip", tint: CueTheme.bronze)
                metricCard("QUEUE", value: "\(status.job_count)", symbol: "waveform.path", tint: CueTheme.orange)
            }
            .transition(.opacity.combined(with: .move(edge: .top)))
        } else {
            HStack(spacing: 12) {
                Image(systemName: "chart.bar.xaxis")
                    .font(.system(size: 17))
                    .foregroundStyle(CueTheme.blue)
                Text("Live CPU, memory and queue metrics appear when the Windows agent connects.")
                    .font(.footnote)
                    .foregroundStyle(CueTheme.muted)
            }
            .padding(15)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(CueTheme.surface, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
        }
    }

    private var workspaceSection: some View {
        VStack(alignment: .leading, spacing: 13) {
            sectionTitle("Workspace", eyebrow: "YOUR MUSIC SYSTEM")
            HStack(spacing: 12) {
                workspaceTile("Library", detail: "Browse collection", symbol: "square.stack.3d.up.fill", tint: CueTheme.blue) {
                    withAnimation(motion) { selectedTab = 1 }
                }
                workspaceTile("Import", detail: "Spotify / YouTube", symbol: "arrow.down.circle.fill", tint: CueTheme.orange) {
                    withAnimation(motion) { selectedTab = 2 }
                }
            }
        }
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(alignment: .lastTextBaseline) {
                sectionTitle("Recently added", eyebrow: "YOUR COLLECTION")
                Spacer()
                Button("SEE ALL") {
                    withAnimation(motion) { selectedTab = 1 }
                }
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .tracking(1)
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
                .background(CueTheme.surface, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 19, style: .continuous).strokeBorder(CueTheme.separator, lineWidth: 1))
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
                pageHeader("Import desk", subtitle: "PLAYLIST METADATA", trailing: "SPOTIFY · YOUTUBE")
                VStack(alignment: .leading, spacing: 16) {
                    Label("PLAYLIST SOURCE", systemImage: "link")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .tracking(1)
                        .foregroundStyle(CueTheme.orange)
                    TextField("Paste playlist URL", text: $playlistURL, axis: .vertical)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .padding(15)
                        .background(CueTheme.background, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(CueTheme.separator, lineWidth: 1))
                        .accessibilityLabel("Playlist URL")
                    Button {
                        Task { await client.importPlaylist(provider: "spotify", url: playlistURL) }
                    } label: {
                        Label("Import from Spotify", systemImage: "waveform")
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                    }
                    .font(.system(size: 12, weight: .bold))
                    .buttonStyle(.borderedProminent)
                    .tint(CueTheme.orange)
                    .buttonStyle(CuePressStyle())
                    Button {
                        Task { await client.importPlaylist(provider: "youtube", url: playlistURL) }
                    } label: {
                        Label("Import from YouTube", systemImage: "play.rectangle")
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                    }
                    .font(.system(size: 12, weight: .bold))
                    .buttonStyle(.bordered)
                    .tint(CueTheme.blue)
                    .buttonStyle(CuePressStyle())
                    Text("CuePilot imports playlist metadata and matches it against audio already in your local library. It does not download music.")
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
        VStack(alignment: .leading, spacing: 5) {
            Text(eyebrow)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .tracking(1.5)
                .foregroundStyle(CueTheme.muted)
            Text(title)
                .font(.system(size: 21, weight: .bold, design: .rounded))
                .tracking(-0.35)
                .foregroundStyle(.white)
        }
    }

    private func metricCard(_ title: String, value: String, symbol: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(tint)
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded).monospacedDigit())
                .contentTransition(.numericText())
                .foregroundStyle(.white)
                .minimumScaleFactor(0.75)
                .lineLimit(1)
            Text(title)
                .font(.system(size: 8, weight: .bold, design: .monospaced))
                .tracking(1)
                .foregroundStyle(CueTheme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(CueTheme.surface, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous).strokeBorder(CueTheme.separator, lineWidth: 1))
    }

    private func workspaceTile(_ title: String, detail: String, symbol: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 15) {
                Image(systemName: symbol)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(tint)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.system(size: 16, weight: .bold, design: .rounded)).foregroundStyle(.white)
                    Text(detail).font(.caption).foregroundStyle(CueTheme.muted)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 112, alignment: .leading)
            .padding(16)
            .background(CueTheme.surface, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 19, style: .continuous).strokeBorder(CueTheme.separator, lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: 19, style: .continuous))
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
