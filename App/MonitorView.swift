import SwiftUI
import UIKit
import Network

private final class ALMASIHMonitorNetwork: ObservableObject {
    @Published var status = "—"

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "ALMASIH.Monitor.Network")

    init() {
        monitor.pathUpdateHandler = { [weak self] path in
            let value: String

            if path.status != .satisfied {
                value = "offline"
            } else if path.usesInterfaceType(.wifi) {
                value = "wifi"
            } else if path.usesInterfaceType(.cellular) {
                value = "cellular"
            } else {
                value = "connected"
            }

            DispatchQueue.main.async {
                self?.status = value
            }
        }

        monitor.start(queue: queue)
    }

    deinit {
        monitor.cancel()
    }
}

private struct ALMASIHMonitorSnapshot: Codable, Identifiable {
    let id: UUID
    let date: Date
    let battery: String
    let charging: String
    let network: String
    let storageFree: String
    let thermal: String

    init(
        date: Date = Date(),
        battery: String,
        charging: String,
        network: String,
        storageFree: String,
        thermal: String
    ) {
        self.id = UUID()
        self.date = date
        self.battery = battery
        self.charging = charging
        self.network = network
        self.storageFree = storageFree
        self.thermal = thermal
    }
}

struct MonitorView: View {
    @AppStorage("appLanguage") private var appLanguage = "ar"
    @AppStorage("almasih.monitor.history") private var historyJSON = "[]"

    @StateObject private var network = ALMASIHMonitorNetwork()

    @State private var batteryLevel = "—"
    @State private var batteryState = "—"
    @State private var totalStorage = "—"
    @State private var usedStorage = "—"
    @State private var freeStorage = "—"
    @State private var memory = "—"
    @State private var cpuCores = "—"
    @State private var thermalState = "—"
    @State private var lastUpdated = "—"

    private var isArabic: Bool {
        appLanguage == "ar"
    }

    private var history: [ALMASIHMonitorSnapshot] {
        guard let data = historyJSON.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(
                [ALMASIHMonitorSnapshot].self,
                from: data
              ) else {
            return []
        }

        return decoded.sorted { $0.date > $1.date }
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 7) {
                        Text("ALMASIH")
                            .font(.caption.bold())
                            .tracking(3)
                            .foregroundStyle(accent)

                        Text(isArabic ? "مراقبة حالة الجهاز" : "Device Status Monitor")
                            .font(.largeTitle.bold())
                            .foregroundStyle(.white)

                        Text(
                            isArabic
                            ? "حالة الجهاز وموارده المتاحة"
                            : "Device status and available system metrics"
                        )
                        .font(.subheadline)
                        .foregroundStyle(.gray)
                    }

                    HStack(spacing: 10) {
                        Circle()
                            .fill(network.status == "offline" ? Color.red : accent)
                            .frame(width: 8, height: 8)

                        Text(networkStatusText)
                            .font(.caption.bold())
                            .foregroundStyle(.white)

                        Spacer()

                        Text(isArabic ? "مراقبة الشبكة" : "NETWORK MONITOR")
                            .font(.system(size: 9, weight: .bold))
                            .tracking(1)
                            .foregroundStyle(accent)
                    }
                    .padding(14)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                    sectionTitle(isArabic ? "البطارية" : "BATTERY")
                    monitorCard(
                        title: isArabic ? "مستوى البطارية" : "Battery Level",
                        value: batteryLevel,
                        symbol: "battery.100",
                        identifier: "monitor_battery_level"
                    )
                    monitorCard(
                        title: isArabic ? "حالة الشحن" : "Charging Status",
                        value: batteryState,
                        symbol: "bolt.fill",
                        identifier: "monitor_battery_state"
                    )

                    sectionTitle(isArabic ? "موارد الجهاز" : "DEVICE RESOURCES")
                    monitorCard(
                        title: isArabic ? "التخزين الكلي" : "Total Storage",
                        value: totalStorage,
                        symbol: "internaldrive",
                        identifier: "monitor_storage_total"
                    )
                    monitorCard(
                        title: isArabic ? "المساحة المستخدمة" : "Used Storage",
                        value: usedStorage,
                        symbol: "externaldrive.fill",
                        identifier: "monitor_storage_used"
                    )
                    monitorCard(
                        title: isArabic ? "المساحة المتاحة" : "Available Storage",
                        value: freeStorage,
                        symbol: "externaldrive",
                        identifier: "monitor_storage_free"
                    )
                    monitorCard(
                        title: isArabic ? "الذاكرة الفيزيائية" : "Physical Memory",
                        value: memory,
                        symbol: "memorychip",
                        identifier: "monitor_memory"
                    )
                    monitorCard(
                        title: isArabic ? "أنوية المعالج المنطقية" : "Logical CPU Cores",
                        value: cpuCores,
                        symbol: "cpu",
                        identifier: "monitor_cpu_cores"
                    )
                    monitorCard(
                        title: isArabic ? "الحالة الحرارية" : "Thermal State",
                        value: thermalState,
                        symbol: "thermometer.medium",
                        identifier: "monitor_thermal"
                    )

                    sectionTitle(isArabic ? "معلومات النظام" : "SYSTEM INFORMATION")
                    monitorCard(
                        title: isArabic ? "نوع الجهاز" : "Device Model",
                        value: UIDevice.current.model,
                        symbol: "iphone",
                        identifier: "monitor_device"
                    )
                    monitorCard(
                        title: isArabic ? "إصدار النظام" : "System Version",
                        value: "iOS \(UIDevice.current.systemVersion)",
                        symbol: "gear",
                        identifier: "monitor_system"
                    )

                    Button {
                        refreshAllAndSave()
                    } label: {
                        Label(
                            isArabic ? "تحديث وحفظ قراءة" : "Refresh & Save Snapshot",
                            systemImage: "arrow.clockwise"
                        )
                        .font(.headline.bold())
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(accent)
                        .clipShape(RoundedRectangle(cornerRadius: 13))
                    }
                    .accessibilityIdentifier("monitor_refresh_button")

                    Text(
                        (isArabic ? "آخر تحديث: " : "Last updated: ") + lastUpdated
                    )
                    .font(.caption2)
                    .foregroundStyle(.gray)

                    historySection

                    Text(
                        isArabic
                        ? "تعرض هذه الشاشة المعلومات التي يسمح iOS للتطبيق بقراءتها. قد تتأخر قراءة البطارية، ولا يستطيع التطبيق التحكم ببطارية النظام أو قراءة تفاصيل التطبيقات الأخرى."
                        : "This screen shows information exposed by iOS. Battery readings may be delayed; the app cannot control the system battery or inspect other apps' private data."
                    )
                    .font(.caption)
                    .foregroundStyle(.gray)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 4)
                }
                .padding()
            }
        }
        .environment(\.layoutDirection, isArabic ? .rightToLeft : .leftToRight)
        .preferredColorScheme(.dark)
        .onAppear {
            UIDevice.current.isBatteryMonitoringEnabled = true
            refreshValues()
        }
        .onDisappear {
            UIDevice.current.isBatteryMonitoringEnabled = false
        }
        .onReceive(NotificationCenter.default.publisher(
            for: UIDevice.batteryLevelDidChangeNotification
        )) { _ in
            refreshBattery()
        }
        .onReceive(NotificationCenter.default.publisher(
            for: UIDevice.batteryStateDidChangeNotification
        )) { _ in
            refreshBattery()
        }
    }

    private var accent: Color {
        Color(red: 0.12, green: 0.88, blue: 0.42)
    }

    private var networkStatusText: String {
        switch network.status {
        case "offline":
            return isArabic ? "غير متصل" : "Offline"
        case "wifi":
            return isArabic ? "متصل عبر Wi-Fi" : "Connected via Wi-Fi"
        case "cellular":
            return isArabic ? "متصل عبر بيانات الهاتف" : "Connected via Cellular"
        case "connected":
            return isArabic ? "متصل بالشبكة" : "Connected"
        default:
            return isArabic ? "جارٍ تحديد حالة الشبكة" : "Checking network"
        }
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                sectionTitle(isArabic ? "سجل الفحوصات" : "CHECK HISTORY")
                Spacer()
                if !history.isEmpty {
                    Button(isArabic ? "مسح السجل" : "Clear") {
                        historyJSON = "[]"
                    }
                    .font(.caption)
                    .foregroundStyle(.red)
                    .accessibilityIdentifier("monitor_clear_history_button")
                }
            }

            if history.isEmpty {
                Text(
                    isArabic
                    ? "لا توجد قراءات محفوظة بعد. اضغط تحديث وحفظ قراءة لإضافة أول نتيجة."
                    : "No saved readings yet. Tap Refresh & Save Snapshot to add the first result."
                )
                .font(.caption)
                .foregroundStyle(.gray)
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white.opacity(0.05))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                ForEach(history.prefix(8)) { item in
                    VStack(alignment: .leading, spacing: 7) {
                        Text(item.date.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption.bold())
                            .foregroundStyle(accent)

                        HStack {
                            historyValue(isArabic ? "البطارية" : "Battery", item.battery)
                            Spacer()
                            historyValue(isArabic ? "التخزين المتاح" : "Free storage", item.storageFree)
                        }

                        HStack {
                            historyValue(isArabic ? "الشبكة" : "Network", localizedNetwork(item.network))
                            Spacer()
                            historyValue(isArabic ? "الحرارة" : "Thermal", item.thermal)
                        }
                    }
                    .padding(13)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.05))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .accessibilityIdentifier("monitor_history_section")
    }

    private func localizedNetwork(_ value: String) -> String {
        guard isArabic else {
            switch value {
            case "wifi": return "Wi-Fi"
            case "cellular": return "Cellular"
            case "offline": return "Offline"
            default: return "Connected"
            }
        }

        switch value {
        case "wifi": return "Wi-Fi"
        case "cellular": return "بيانات الهاتف"
        case "offline": return "غير متصل"
        default: return "متصل"
        }
    }

    private func historyValue(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 9))
                .foregroundStyle(.gray)
            Text(value)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.caption.bold())
            .tracking(1.5)
            .foregroundStyle(accent)
    }

    private func refreshAllAndSave() {
        refreshValues()

        let snapshot = ALMASIHMonitorSnapshot(
            battery: batteryLevel,
            charging: batteryState,
            network: network.status,
            storageFree: freeStorage,
            thermal: thermalState
        )

        var updated = history
        updated.insert(snapshot, at: 0)
        updated = Array(updated.prefix(30))

        if let data = try? JSONEncoder().encode(updated),
           let json = String(data: data, encoding: .utf8) {
            historyJSON = json
        }
    }

    private func refreshValues() {
        refreshBattery()
        refreshStorage()

        let process = ProcessInfo.processInfo
        memory = ByteCountFormatter.string(
            fromByteCount: Int64(process.physicalMemory),
            countStyle: .memory
        )
        cpuCores = "\(process.processorCount)"

        switch process.thermalState {
        case .nominal:
            thermalState = isArabic ? "طبيعية" : "Nominal"
        case .fair:
            thermalState = isArabic ? "معتدلة" : "Fair"
        case .serious:
            thermalState = isArabic ? "مرتفعة" : "Serious"
        case .critical:
            thermalState = isArabic ? "حرجة" : "Critical"
        @unknown default:
            thermalState = isArabic ? "غير معروفة" : "Unknown"
        }

        lastUpdated = Date().formatted(date: .omitted, time: .shortened)
    }

    private func refreshBattery() {
        let device = UIDevice.current
        let level = device.batteryLevel

        batteryLevel = level >= 0 && level <= 1
            ? "\(Int((level * 100).rounded()))%"
            : (isArabic ? "غير متاح" : "Unavailable")

        switch device.batteryState {
        case .charging:
            batteryState = isArabic ? "قيد الشحن" : "Charging"
        case .full:
            batteryState = isArabic ? "ممتلئة" : "Full"
        case .unplugged:
            batteryState = isArabic ? "غير موصولة بالشاحن" : "Unplugged"
        default:
            batteryState = isArabic ? "غير معروف" : "Unknown"
        }

        lastUpdated = Date().formatted(date: .omitted, time: .shortened)
    }

    private func refreshStorage() {
        do {
            let url = URL(fileURLWithPath: NSHomeDirectory())
            let values = try url.resourceValues(forKeys: [
                .volumeTotalCapacityKey,
                .volumeAvailableCapacityKey
            ])

            guard let total = values.volumeTotalCapacity,
                  let free = values.volumeAvailableCapacity,
                  total > 0 else {
                setStorageUnavailable()
                return
            }

            let used = max(0, total - free)
            totalStorage = ByteCountFormatter.string(
                fromByteCount: Int64(total),
                countStyle: .file
            )
            usedStorage = ByteCountFormatter.string(
                fromByteCount: Int64(used),
                countStyle: .file
            )
            freeStorage = ByteCountFormatter.string(
                fromByteCount: Int64(free),
                countStyle: .file
            )
        } catch {
            setStorageUnavailable()
        }
    }

    private func setStorageUnavailable() {
        let unavailable = isArabic ? "غير متاح" : "Unavailable"
        totalStorage = unavailable
        usedStorage = unavailable
        freeStorage = unavailable
    }

    private func monitorCard(
        title: String,
        value: String,
        symbol: String,
        identifier: String
    ) -> some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(accent)
                .frame(width: 46, height: 46)
                .background(accent.opacity(0.13))
                .clipShape(RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.gray)

                Text(value)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .accessibilityIdentifier(identifier)
            }

            Spacer(minLength: 4)
        }
        .padding()
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
