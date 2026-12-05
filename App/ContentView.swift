
import SwiftUI
import Network
import UIKit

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
            ("التشخيص", "stethoscope"),
            ("الإعدادات", "gearshape")
        ] : [
            ("Home", "house"),
            ("Modules", "square.grid.2x2"),
            ("Monitor", "waveform.path"),
            ("Tools", "wrench.and.screwdriver"),
            ("Diagnostics", "stethoscope"),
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
                    case 4:
                        SystemDiagnosticsView(
                            isNetworkConnected: isNetworkConnected,
                            isArabic: isArabic
                        )
                    case 5: SettingsView()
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

                statusRow(
                    icon: "cpu",
                    title: isArabic ? "التطبيق يعمل" : "APP IS RUNNING",
                    value: isArabic ? "جاهز" : "READY",
                    color: .green
                )

                statusRow(
                    icon: "wifi",
                    title: isArabic ? "اتصال الشبكة" : "NETWORK",
                    value: networkStatusText,
                    color: isNetworkConnected ? .green : .red
                )

                Button {
                    selectedTab = 4
                } label: {
                    HStack {
                        Image(systemName: "stethoscope")
                        Text(isArabic ? "فتح تشخيص النظام" : "OPEN SYSTEM DIAGNOSTICS")
                        Spacer()
                        Image(systemName: "arrow.right")
                    }
                    .font(.caption.bold())
                    .foregroundStyle(.black)
                    .padding()
                    .background(
                        Color(red: 0.83, green: 0.68, blue: 0.36)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }
            .padding()
        }
        .background(Color.white.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func statusRow(
        icon: String,
        title: String,
        value: String,
        color: Color
    ) -> some View {
        HStack {
            Image(systemName: icon)
            Text(title)
            Spacer()
            Text(value)
                .foregroundStyle(color)
        }
        .font(.caption.bold())
        .foregroundStyle(.white)
        .padding()
        .background(Color.white.opacity(0.07))
        .clipShape(RoundedRectangle(cornerRadius: 14))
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
                            .font(.system(size: 17))

                        Text(tabs[index].0)
                            .font(.system(size: 8))
                            .lineLimit(1)
                            .minimumScaleFactor(0.55)
                    }
                    .foregroundStyle(
                        selectedTab == index ? .white : .gray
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

// MARK: SYSTEM DIAGNOSTICS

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
        red: 0.83,
        green: 0.68,
        blue: 0.36
    )

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {

                VStack(alignment: .leading, spacing: 8) {
                    Text("☦︎")
                        .font(.system(size: 35))
                        .foregroundStyle(gold)

                    Text("SYSTEM DIAGNOSTICS")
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
                    title: isArabic ? "مساحة التخزين الكلية" : "TOTAL STORAGE",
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

    // MARK: Diagnostic Row

    private func diagnosticRow(
        icon: String,
        title: String,
        value: String,
        color: Color
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundStyle(gold)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.gray)

                Text(value)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(color)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()

            if hasRun {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(color)
            }
        }
        .padding()
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 13))
    }

    // MARK: Run Diagnostics

    private func runDiagnostics() {

        let device = UIDevice.current

        device.isBatteryMonitoringEnabled = true

        deviceInfo = device.model
        systemInfo = device.systemVersion

        let level = device.batteryLevel

        if level >= 0 {
            batteryLevel = "\(Int(level * 100))%"
        } else {
            batteryLevel = isArabic ? "غير متاح" : "UNAVAILABLE"
        }

        switch device.batteryState {
        case .charging:
            batteryState = isArabic ? "قيد الشحن" : "CHARGING"
        case .full:
            batteryState = isArabic ? "ممتلئة" : "FULL"
        case .unplugged:
            batteryState = isArabic ? "غير موصولة" : "UNPLUGGED"
        default:
            batteryState = isArabic ? "غير متاح" : "UNAVAILABLE"
        }

        do {
            let attributes = try FileManager.default.attributesOfFileSystem(
                forPath: NSHomeDirectory()
            )

            if let total = attributes[.systemSize] as? NSNumber,
               let free = attributes[.systemFreeSize] as? NSNumber {

                storageTotal = ByteCountFormatter.string(
                    fromByteCount: total.int64Value,
                    countStyle: .file
                )

                storageFree = ByteCountFormatter.string(
                    fromByteCount: free.int64Value,
                    countStyle: .file
                )
            } else {
                storageTotal = isArabic ? "غير متاح" : "UNAVAILABLE"
                storageFree = isArabic ? "غير متاح" : "UNAVAILABLE"
            }

        } catch {
            storageTotal = isArabic ? "تعذر القراءة" : "READ ERROR"
            storageFree = isArabic ? "تعذر القراءة" : "READ ERROR"
        }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: isArabic ? "ar" : "en")
        formatter.dateStyle = .medium
        formatter.timeStyle = .short

        testDate = formatter.string(from: Date())

        hasRun = true
    }

    // MARK: Report

    private var reportText: String {
        """
        ALMASIH SYSTEM DIAGNOSTICS

        Device: \(deviceInfo)
        iOS: \(systemInfo)
        Network: \(isNetworkConnected ? "Connected" : "Offline")
        Total Storage: \(storageTotal)
        Available Storage: \(storageFree)
        Battery: \(batteryLevel)
        Battery State: \(batteryState)
        Date: \(testDate)
        """
    }
}
