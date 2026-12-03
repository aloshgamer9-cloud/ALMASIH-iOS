
import SwiftUI
import Network

struct ContentView: View {
    @AppStorage("appLanguage") private var appLanguage = "ar"
    @State private var selectedTab = 0
    @State private var isNetworkConnected = false
    @State private var networkMonitor: NWPathMonitor?

    private let networkQueue = DispatchQueue(label: "ALMASIH.HomeNetwork")

    private var isArabic: Bool {
        appLanguage == "ar"
    }

    private var tabs: [(String, String)] {
        isArabic ? [
            ("الرئيسية", "house"),
            ("الوحدات", "square.grid.2x2"),
            ("المراقبة", "waveform.path"),
            ("الأدوات", "wrench.and.screwdriver"),
            ("الإعدادات", "gearshape")
        ] : [
            ("Home", "house"),
            ("Modules", "square.grid.2x2"),
            ("Monitor", "waveform.path"),
            ("Tools", "wrench.and.screwdriver"),
            ("Settings", "gearshape")
        ]
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 16) {
                header

                Group {
                    switch selectedTab {
                    case 0: homeContent
                    case 1: ModulesView()
                    case 2: MonitorView()
                    case 3: ToolsView()
                    case 4: SettingsView()
                    default: homeContent
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                bottomNavigation
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 10)
        }
        .environment(
            \.layoutDirection,
            isArabic ? .rightToLeft : .leftToRight
        )
        .preferredColorScheme(.dark)
        .onAppear {
            startNetworkMonitoring()
        }
        .onDisappear {
            stopNetworkMonitoring()
        }
    }

    // MARK: Header

    private var header: some View {
        HStack {
            Text("☦︎")
                .font(.system(size: 34))
                .foregroundStyle(.white)

            VStack(alignment: .leading, spacing: 3) {
                Text("ALMASIH")
                    .font(.title2.bold())
                    .tracking(3)
                    .foregroundStyle(.white)

                Text(isArabic ? "منصة iOS المتقدمة" : "ADVANCED iOS PLATFORM")
                    .font(.system(size: 9))
                    .tracking(2)
                    .foregroundStyle(.gray)
            }

            Spacer()

            Circle()
                .fill(isNetworkConnected ? Color.green : Color.red)
                .frame(width: 8, height: 8)

            Text(networkStatusText)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.gray)
        }
        .padding(.top, 20)
    }

    private var networkStatusText: String {
        if isArabic {
            return isNetworkConnected ? "متصل بالشبكة" : "غير متصل"
        }

        return isNetworkConnected ? "NETWORK CONNECTED" : "OFFLINE"
    }

    // MARK: Home

    private var homeContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {

                VStack(spacing: 12) {
                    Text("☦︎")
                        .font(.system(size: 48))
                        .foregroundStyle(Color(red: 0.83, green: 0.68, blue: 0.36))

                    Text("ALMASIH")
                        .font(.system(size: 30, weight: .bold))
                        .tracking(4)
                        .foregroundStyle(.white)

                    Text(
                        isArabic
                        ? "منصة ALMASIH للتحكم والمراقبة"
                        : "ALMASIH CONTROL & MONITORING PLATFORM"
                    )
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color(red: 0.83, green: 0.68, blue: 0.36))

                    Text("DEVELOPER")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(3)
                        .foregroundStyle(.gray)
                        .padding(.top, 8)

                    Text("Ali Qassim [Sheen]")
                        .font(.headline.bold())
                        .foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 25)
                .padding(.horizontal, 12)
                .background(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.09),
                            Color(red: 0.20, green: 0.16, blue: 0.08).opacity(0.35),
                            Color.white.opacity(0.03)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(
                            Color(red: 0.65, green: 0.52, blue: 0.28).opacity(0.65),
                            lineWidth: 1
                        )
                }
                .clipShape(RoundedRectangle(cornerRadius: 20))

                Text(isArabic ? "مرحباً بك" : "Welcome")
                    .font(.largeTitle.bold())
                    .foregroundStyle(.white)

                Text(
                    isArabic
                    ? "منصة ALMASIH للمراقبة وأدوات الجهاز"
                    : "ALMASIH device monitoring and tools"
                )
                .foregroundStyle(.gray)

                Text(isArabic ? "حالة النظام" : "SYSTEM STATUS")
                    .font(.caption.bold())
                    .tracking(2)
                    .foregroundStyle(.gray)

                HStack {
                    Image(systemName: "cpu")
                    Text(isArabic ? "التطبيق يعمل" : "APP IS RUNNING")

                    Spacer()

                    Text(isArabic ? "جاهز" : "READY")
                        .foregroundStyle(.green)
                }
                .font(.caption.bold())
                .foregroundStyle(.white)
                .padding()
                .background(Color.white.opacity(0.07))
                .clipShape(RoundedRectangle(cornerRadius: 14))

                HStack {
                    Image(systemName: "wifi")
                    Text(isArabic ? "اتصال الشبكة" : "NETWORK")

                    Spacer()

                    Text(networkStatusText)
                        .foregroundStyle(isNetworkConnected ? .green : .red)
                }
                .font(.caption.bold())
                .foregroundStyle(.white)
                .padding()
                .background(Color.white.opacity(0.07))
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .padding()
        }
        .background(Color.white.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    // MARK: Bottom Navigation

    private var bottomNavigation: some View {
        HStack(spacing: 0) {
            ForEach(0..<tabs.count, id: \.self) { index in
                Button {
                    selectedTab = index
                } label: {
                    VStack(spacing: 7) {
                        Image(systemName: tabs[index].1)
                            .font(.system(size: 18))

                        Text(tabs[index].0)
                            .font(.system(size: 8))
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                    }
                    .foregroundStyle(selectedTab == index ? .white : .gray)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("tab_\(index)")
            }
        }
        .background(Color.white.opacity(0.07))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    // MARK: Network Monitoring

    private func startNetworkMonitoring() {
        stopNetworkMonitoring()

        let monitor = NWPathMonitor()
        networkMonitor = monitor

        monitor.pathUpdateHandler = { path in
            DispatchQueue.main.async {
                isNetworkConnected = path.status == .satisfied
            }
        }

        monitor.start(queue: networkQueue)
    }

    private func stopNetworkMonitoring() {
        networkMonitor?.cancel()
        networkMonitor = nil
    }
}
