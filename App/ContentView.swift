import SwiftUI
import Network
import UIKit

struct ContentView: View {
    @AppStorage("appLanguage") private var appLanguage = "ar"
    @State private var selectedTab = 0
    @State private var showDeveloperIntro = true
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
            ("التشخيص", "stethoscope"),
            ("الإعدادات", "gearshape"),
            ("المتجر", "bag")
        ] : [
            ("Home", "house"),
            ("Modules", "square.grid.2x2"),
            ("Monitor", "waveform.path"),
            ("Tools", "wrench.and.screwdriver"),
            ("Diagnostics", "stethoscope"),
            ("Settings", "gearshape"),
            ("Store", "bag")
        ]
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 16) {
                header

                Group {
                    switch selectedTab {
                    case 0:
                        homeContent
                    case 1:
                        ModulesView()
                    case 2:
                        MonitorView()
                    case 3:
                        ToolsView()
                    case 4:
                        SystemDiagnosticsView(
                            isNetworkConnected: isNetworkConnected,
                            isArabic: isArabic
                        )
                    case 5:
                        SettingsView()
                    case 6:
                        StoreHomeView()
                    default:
                        homeContent
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                bottomNavigation
            }

            if showDeveloperIntro {
                developerIntro
                    .padding(.horizontal, 18)
                    .padding(.bottom, 10)
                    .transition(.opacity)
                    .zIndex(10)
            }
        }
        .environment(
            \.layoutDirection,
            isArabic ? .rightToLeft : .leftToRight
        )
        .preferredColorScheme(.dark)
        .onAppear {
            startNetworkMonitoring()
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
                withAnimation(.easeOut(duration: 0.35)) {
                    showDeveloperIntro = false
                }
            }
        }
        .onDisappear {
            stopNetworkMonitoring()
        }
    }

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

                Text(
                    isArabic
                    ? "منصة iOS المتقدمة"
                    : "ADVANCED iOS PLATFORM"
                )
                .font(.system(size: 9))
                .tracking(2)
                .foregroundStyle(.gray)

                Text("VERSION 1.1.0 • BUILD 44")
                    .font(.system(
                        size: 8,
                        weight: .bold,
                        design: .monospaced
                    ))
                    .tracking(1.2)
                    .foregroundStyle(gold)
                    .accessibilityIdentifier("build_44_marker")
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

    private var gold: Color {
        Color(red: 0.12, green: 0.88, blue: 0.42)
    }

    private var networkStatusText: String {
        if isArabic {
            return isNetworkConnected ? "متصل بالشبكة" : "غير متصل"
        }

        return isNetworkConnected ? "NETWORK CONNECTED" : "OFFLINE"
    }

    private var homeContent: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("☦︎")
                        .font(.system(size: 36))
                        .foregroundStyle(gold)

                    Text(isArabic ? "مرحباً بك في ALMASIH" : "WELCOME TO ALMASIH")
                        .font(.system(size: 21, weight: .heavy))
                        .foregroundStyle(.white)

                    Text(isArabic
                         ? "منصة التحكم والمراقبة"
                         : "CONTROL & MONITORING PLATFORM")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.5)
                        .foregroundStyle(.gray)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white.opacity(0.05))
                .clipShape(RoundedRectangle(cornerRadius: 18))

                Button {
                    selectedTab = 6
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: "bag.fill")
                            .font(.system(size: 25))
                            .foregroundStyle(gold)
                        VStack(alignment: .leading, spacing: 5) {
                            Text(isArabic ? "متجر ALMASIH" : "ALMASIH STORE")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(.white)
                            Text(isArabic
                                 ? "التطبيقات المضافة وتطبيقات المتجر في مكان واحد"
                                 : "Your apps and store catalog in one place")
                                .font(.system(size: 10))
                                .foregroundStyle(.gray)
                        }
                        Spacer()
                        Image(systemName: "chevron.left")
                            .foregroundStyle(gold)
                    }
                    .padding(17)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)

                HStack(spacing: 12) {
                    homeShortcut(
                        title: isArabic ? "الوحدات" : "MODULES",
                        icon: "square.grid.2x2",
                        tab: 1
                    )
                    homeShortcut(
                        title: isArabic ? "المراقبة" : "MONITOR",
                        icon: "waveform.path",
                        tab: 2
                    )
                    homeShortcut(
                        title: isArabic ? "الأدوات" : "TOOLS",
                        icon: "wrench.and.screwdriver",
                        tab: 3
                    )
                }
            }
            .padding(.vertical, 12)
        }
    }

    private func homeShortcut(title: String, icon: String, tab: Int) -> some View {
        Button {
            selectedTab = tab
        } label: {
            VStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 21))
                    .foregroundStyle(gold)
                Text(title)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 88)
            .background(Color.white.opacity(0.055))
            .clipShape(RoundedRectangle(cornerRadius: 15))
        }
        .buttonStyle(.plain)
    }

    private var developerIntro: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 16) {
                Text("☦︎")
                    .font(.system(size: 62, weight: .regular))
                    .foregroundStyle(gold)

                Text("ALMASIH")
                    .font(.system(size: 29, weight: .heavy))
                    .tracking(5)
                    .foregroundStyle(.white)

                Rectangle()
                    .fill(gold.opacity(0.75))
                    .frame(width: 92, height: 1)

                Text(isArabic ? "واجهة المطور" : "DEVELOPER")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(3)
                    .foregroundStyle(gold)

                Text("Ali Qassim")
                    .font(.system(size: 23, weight: .bold))
                    .foregroundStyle(.white)

                Text("[ Sheen ]")
                    .font(.system(size: 13, weight: .semibold))
                    .tracking(2)
                    .foregroundStyle(.gray)

                Text(isArabic ? "منصة التحكم والمراقبة" : "CONTROL & MONITORING PLATFORM")
                    .font(.system(size: 9, weight: .medium))
                    .tracking(1.5)
                    .foregroundStyle(.gray)
                    .padding(.top, 8)
            }
            .padding(28)
        }
        .accessibilityIdentifier("developer_intro_screen")
    }

    private var bottomNavigation: some View {
        HStack(spacing: 0) {
            ForEach(0..<tabs.count, id: \.self) { index in
                Button {
                    selectedTab = index
                } label: {
                    VStack(spacing: 7) {
                        Image(systemName: tabs[index].1)
                            .font(.system(size: 17))

                        Text(tabs[index].0)
                            .font(.system(size: 8))
                            .lineLimit(1)
                            .minimumScaleFactor(0.55)
                    }
                    .foregroundStyle(
                        selectedTab == index ? gold : .gray
                    )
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

struct SystemDiagnosticsView: View {
    let isNetworkConnected: Bool
    let isArabic: Bool

    @State private var hasRun = false
    @State private var batteryLevel = "—"
    @State private var batteryState = "—"
    @State private var storageTotal = "—"
    @State private var storageFree = "—"
    @State private var deviceInfo = ""
    @State private var systemInfo = ""
    @State private var testDate = ""

    private let gold = Color(
        red: 0.12,
        green: 0.88,
        blue: 0.42
    )

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("☦︎")
                        .font(.system(size: 35))
                        .foregroundStyle(gold)

                    Text(
                        isArabic
                        ? "تشخيص النظام"
                        : "SYSTEM DIAGNOSTICS"
                    )
                    .font(.title2.bold())
                    .tracking(2)
                    .foregroundStyle(.white)

                    Text(
                        isArabic
                        ? "مركز فحص وتشخيص الجهاز"
                        : "DEVICE DIAGNOSTICS CENTER"
                    )
                    .font(.caption)
                    .foregroundStyle(.gray)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color.white.opacity(0.05))
                .clipShape(RoundedRectangle(cornerRadius: 16))

                Text(isArabic ? "نتائج الفحص" : "DIAGNOSTIC RESULTS")
                    .font(.caption.bold())
                    .tracking(2)
                    .foregroundStyle(gold)

                diagnosticRow(
                    icon: "wifi",
                    title: isArabic ? "اتصال الشبكة" : "NETWORK",
                    value: hasRun
                        ? (isNetworkConnected
                            ? (isArabic ? "متصل" : "CONNECTED")
                            : (isArabic ? "غير متصل" : "OFFLINE"))
                        : (isArabic ? "بانتظار الفحص" : "NOT TESTED"),
                    color: hasRun
                        ? (isNetworkConnected ? .green : .red)
                        : .gray
                )

                diagnosticRow(
                    icon: "iphone",
                    title: isArabic ? "الجهاز" : "DEVICE",
                    value: hasRun ? deviceInfo : "—",
                    color: hasRun ? .green : .gray
                )

                diagnosticRow(
                    icon: "gearshape",
                    title: isArabic ? "إصدار النظام" : "iOS VERSION",
                    value: hasRun ? systemInfo : "—",
                    color: hasRun ? .green : .gray
                )

                diagnosticRow(
                    icon: "internaldrive",
                    title: isArabic ? "التخزين الكلي" : "TOTAL STORAGE",
                    value: storageTotal,
                    color: hasRun ? .green : .gray
                )

                diagnosticRow(
                    icon: "externaldrive",
                    title: isArabic ? "المساحة المتاحة" : "AVAILABLE STORAGE",
                    value: storageFree,
                    color: hasRun ? .green : .gray
                )

                diagnosticRow(
                    icon: "battery.100",
                    title: isArabic ? "مستوى البطارية" : "BATTERY LEVEL",
                    value: batteryLevel,
                    color: hasRun ? .green : .gray
                )

                diagnosticRow(
                    icon: "bolt",
                    title: isArabic ? "حالة البطارية" : "BATTERY STATE",
                    value: batteryState,
                    color: hasRun ? .green : .gray
                )

                Button {
                    runDiagnostics()
                } label: {
                    HStack {
                        Image(systemName: "stethoscope")
                        Text(
                            isArabic
                            ? "بدء فحص النظام"
                            : "START DIAGNOSTICS"
                        )
                    }
                    .font(.headline.bold())
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(gold)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                if hasRun {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(isArabic ? "التقرير" : "REPORT")
                            .font(.caption.bold())
                            .foregroundStyle(gold)

                        Text(
                            isArabic
                            ? "اكتمل جمع معلومات الجهاز المتاحة."
                            : "Device information collection completed."
                        )
                        .font(.caption)
                        .foregroundStyle(.white)

                        Text(testDate)
                            .font(.system(size: 10))
                            .foregroundStyle(.gray)

                        ShareLink(item: reportText) {
                            Label(
                                isArabic ? "مشاركة التقرير" : "SHARE REPORT",
                                systemImage: "square.and.arrow.up"
                            )
                            .font(.caption.bold())
                            .foregroundStyle(gold)
                            .padding(.top, 5)
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }
            .padding()
        }
        .background(Color.white.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func diagnosticRow(
        icon: String,
        title: String,
        value: String,
        color: Color
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 17))
                .foregroundStyle(gold)
                .frame(width: 30)

            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white)

            Spacer()

            Text(value)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(color)
                .multilineTextAlignment(.trailing)
        }
        .padding(14)
        .background(Color.white.opacity(0.045))
        .clipShape(RoundedRectangle(cornerRadius: 13))
    }

    private var reportText: String {
        """
        ALMASIH SYSTEM REPORT
        Date: \(testDate)
        Device: \(deviceInfo)
        iOS: \(systemInfo)
        Network: \(isNetworkConnected ? "Connected" : "Offline")
        Battery: \(batteryLevel)
        Battery State: \(batteryState)
        Total Storage: \(storageTotal)
        Available Storage: \(storageFree)
        """
    }

    private func runDiagnostics() {
        UIDevice.current.isBatteryMonitoringEnabled = true

        let device = UIDevice.current
        deviceInfo = device.model
        systemInfo = "\(device.systemName) \(device.systemVersion)"

        let level = device.batteryLevel
        batteryLevel = level >= 0
            ? "\(Int(level * 100))%"
            : (isArabic ? "غير متاح" : "Unavailable")

        switch device.batteryState {
        case .charging:
            batteryState = isArabic ? "قيد الشحن" : "Charging"
        case .full:
            batteryState = isArabic ? "ممتلئة" : "Full"
        case .unplugged:
            batteryState = isArabic ? "غير موصولة" : "Unplugged"
        default:
            batteryState = isArabic ? "غير معروف" : "Unknown"
        }

        let fileURL = URL(fileURLWithPath: NSHomeDirectory())
        let values = try? fileURL.resourceValues(
            forKeys: [
                .volumeTotalCapacityKey,
                .volumeAvailableCapacityKey
            ]
        )

        if let total = values?.volumeTotalCapacity {
            storageTotal = ByteCountFormatter.string(
                fromByteCount: Int64(total),
                countStyle: .file
            )
        } else {
            storageTotal = isArabic ? "غير متاح" : "Unavailable"
        }

        if let free = values?.volumeAvailableCapacity {
            storageFree = ByteCountFormatter.string(
                fromByteCount: Int64(free),
                countStyle: .file
            )
        } else {
            storageFree = isArabic ? "غير متاح" : "Unavailable"
        }

        testDate = DateFormatter.localizedString(
            from: Date(),
            dateStyle: .medium,
            timeStyle: .short
        )

        hasRun = true
    }
}