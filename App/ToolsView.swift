
import SwiftUI
import Foundation
import Network
import UIKit
import Combine
import Darwin

private let almasihGreen = Color(
    red: 0.20,
    green: 0.78,
    blue: 0.42
)

private struct ALMASIHTool: Identifiable {
    let id: Int
    let title: String
    let icon: String
}

private final class NetworkStatusObserver: ObservableObject {
    @Published var networkStatus = "—"
    @Published var internetStatus = "—"
    @Published var responseTime = "—"
    @Published var isChecking = false

    @Published var downloadSpeed = "—"
    @Published var uploadSpeed = "—"
    @Published var isSpeedTesting = false
    @Published var speedTestMessage = "—"

    private var monitor: NWPathMonitor?
    private var internetTask: URLSessionDataTask?
    private var speedTasks: [URLSessionDataTask] = []

    private let backendURL = "https://almasih-ios.aloshgamer9.workers.dev"
    private let testBytes = 524288

    func start(isArabic: Bool) {
        monitor?.cancel()

        let newMonitor = NWPathMonitor()
        monitor = newMonitor

        newMonitor.pathUpdateHandler = { [weak self] path in
            let result: String

            if path.status == .satisfied {
                if path.usesInterfaceType(.wifi) {
                    result = isArabic ? "متصل عبر Wi-Fi" : "Connected via Wi-Fi"
                } else if path.usesInterfaceType(.cellular) {
                    result = isArabic ? "متصل عبر بيانات الهاتف" : "Connected via Cellular"
                } else {
                    result = isArabic ? "متصل بالشبكة" : "Connected"
                }
            } else {
                result = isArabic ? "غير متصل" : "Disconnected"
            }

            DispatchQueue.main.async {
                self?.networkStatus = result
            }
        }

        newMonitor.start(
            queue: DispatchQueue(label: "ALMASIH.NetworkMonitor")
        )
    }

    func checkInternet(isArabic: Bool) {
        internetTask?.cancel()

        isChecking = true
        internetStatus = isArabic ? "جاري الفحص..." : "Checking..."
        responseTime = "—"

        guard let url = URL(
            string: "https://www.apple.com/library/test/success.html"
        ) else {
            isChecking = false
            internetStatus = isArabic ? "تعذر بدء الفحص" : "Unable to start test"
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 8

        let startTime = Date()

        internetTask = URLSession.shared.dataTask(
            with: request
        ) { [weak self] _, response, error in
            let elapsed = Date().timeIntervalSince(startTime) * 1000

            DispatchQueue.main.async {
                guard let self else { return }

                self.isChecking = false

                if error != nil {
                    self.internetStatus = isArabic
                        ? "تعذر الوصول إلى الإنترنت"
                        : "Internet unavailable"
                    self.responseTime = "—"
                    return
                }

                guard let http = response as? HTTPURLResponse else {
                    self.internetStatus = isArabic
                        ? "استجابة غير صالحة"
                        : "Invalid response"
                    self.responseTime = "—"
                    return
                }

                self.responseTime = String(format: "%.0f ms", elapsed)

                self.internetStatus = (200...399).contains(http.statusCode)
                    ? (isArabic ? "الإنترنت يعمل" : "Internet is working")
                    : (isArabic
                        ? "رمز الاستجابة: \(http.statusCode)"
                        : "Response code: \(http.statusCode)")
            }
        }

        internetTask?.resume()
    }

    func runSpeedTest(isArabic: Bool) {
        speedTasks.forEach { $0.cancel() }
        speedTasks.removeAll()

        isSpeedTesting = true
        downloadSpeed = "—"
        uploadSpeed = "—"
        speedTestMessage = isArabic
            ? "جاري اختبار السرعة..."
            : "Testing speed..."

        guard let downloadURL = URL(
            string: "\(backendURL)/speed/download?bytes=\(testBytes)"
        ) else {
            finishSpeedTest(
                message: isArabic ? "رابط الخادم غير صالح" : "Invalid server URL"
            )
            return
        }

        var request = URLRequest(url: downloadURL)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 20

        let downloadStart = Date()

        let downloadTask = URLSession.shared.dataTask(
            with: request
        ) { [weak self] data, response, error in
            guard let self else { return }

            guard error == nil,
                  let data,
                  let http = response as? HTTPURLResponse,
                  http.statusCode == 200,
                  data.count == self.testBytes else {
                DispatchQueue.main.async {
                    self.finishSpeedTest(
                        message: isArabic
                            ? "فشل اختبار التنزيل"
                            : "Download test failed"
                    )
                }
                return
            }

            let elapsed = max(Date().timeIntervalSince(downloadStart), 0.001)
            let speed = Double(data.count) * 8 / elapsed / 1_000_000

            DispatchQueue.main.async {
                guard self.isSpeedTesting else { return }

                self.downloadSpeed = String(format: "%.2f Mbps", speed)
                self.speedTestMessage = isArabic
                    ? "جاري اختبار الرفع..."
                    : "Testing upload..."
            }

            guard let uploadURL = URL(
                string: "\(self.backendURL)/speed/upload"
            ) else {
                DispatchQueue.main.async {
                    self.finishSpeedTest(
                        message: isArabic
                            ? "رابط الرفع غير صالح"
                            : "Invalid upload URL"
                    )
                }
                return
            }

            var uploadRequest = URLRequest(url: uploadURL)
            uploadRequest.httpMethod = "POST"
            uploadRequest.setValue(
                "application/octet-stream",
                forHTTPHeaderField: "Content-Type"
            )
            uploadRequest.httpBody = Data(
                repeating: 65,
                count: self.testBytes
            )
            uploadRequest.timeoutInterval = 20

            let uploadStart = Date()

            let uploadTask = URLSession.shared.dataTask(
                with: uploadRequest
            ) { uploadData, uploadResponse, uploadError in
                guard uploadError == nil,
                      let uploadData,
                      let uploadHTTP = uploadResponse as? HTTPURLResponse,
                      uploadHTTP.statusCode == 200,
                      let json = try? JSONSerialization.jsonObject(
                        with: uploadData
                      ) as? [String: Any],
                      let receivedBytes = json["receivedBytes"] as? Int,
                      receivedBytes == self.testBytes,
                      json["status"] as? String == "success" else {
                    DispatchQueue.main.async {
                        self.finishSpeedTest(
                            message: isArabic
                                ? "فشل التحقق من بيانات الرفع"
                                : "Upload verification failed"
                        )
                    }
                    return
                }

                let uploadElapsed = max(
                    Date().timeIntervalSince(uploadStart),
                    0.001
                )

                let result = Double(receivedBytes) * 8 /
                    uploadElapsed / 1_000_000

                DispatchQueue.main.async {
                    guard self.isSpeedTesting else { return }

                    self.uploadSpeed = String(format: "%.2f Mbps", result)
                    self.finishSpeedTest(
                        message: isArabic
                            ? "اكتمل الاختبار بنجاح"
                            : "Test completed successfully"
                    )
                }
            }

            DispatchQueue.main.async {
                guard self.isSpeedTesting else {
                    uploadTask.cancel()
                    return
                }

                self.speedTasks.append(uploadTask)
                uploadTask.resume()
            }
        }

        speedTasks.append(downloadTask)
        downloadTask.resume()
    }

    private func finishSpeedTest(message: String) {
        speedTestMessage = message
        isSpeedTesting = false
    }

    func stop() {
        monitor?.cancel()
        monitor = nil

        internetTask?.cancel()
        internetTask = nil

        speedTasks.forEach { $0.cancel() }
        speedTasks.removeAll()

        isChecking = false
        isSpeedTesting = false
    }

    deinit {
        monitor?.cancel()
        internetTask?.cancel()
        speedTasks.forEach { $0.cancel() }
    }
}

// MARK: - Tools Main View

struct ToolsView: View {
    @AppStorage("appLanguage") private var appLanguage = "ar"

    private var isArabic: Bool {
        appLanguage == "ar"
    }

    private var tools: [ALMASIHTool] {
        let names = isArabic
            ? [
                "فحص الاتصال والشبكة",
                "معلومات الجهاز",
                "مساحة التخزين",
                "حالة البطارية",
                "إعدادات التطبيق"
            ]
            : [
                "Network Check",
                "Device Information",
                "Storage",
                "Battery Status",
                "App Settings"
            ]

        let icons = [
            "wifi",
            "iphone",
            "internaldrive",
            "battery.100",
            "gearshape"
        ]

        return names.enumerated().map { index, name in
            ALMASIHTool(id: index, title: name, icon: icons[index])
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Text("TOOLS")
                            .font(.largeTitle.bold())
                            .tracking(3)
                            .foregroundColor(.white)

                        Text(
                            isArabic
                                ? "مركز أدوات ALMASIH"
                                : "ALMASIH Tools Center"
                        )
                        .foregroundColor(.gray)

                        ForEach(tools) { tool in
                            NavigationLink {
                                ToolDetailView(
                                    tool: tool,
                                    isArabic: isArabic
                                )
                            } label: {
                                HStack(spacing: 15) {
                                    Image(systemName: tool.icon)
                                        .font(.title2)
                                        .foregroundColor(almasihGreen)
                                        .frame(width: 48, height: 48)
                                        .background(almasihGreen.opacity(0.16))
                                        .clipShape(
                                            RoundedRectangle(cornerRadius: 12)
                                        )

                                    Text(tool.title)
                                        .font(.headline)
                                        .foregroundColor(.white)

                                    Spacer()

                                    Image(systemName: "chevron.left")
                                        .foregroundColor(almasihGreen)
                                }
                                .padding()
                                .frame(maxWidth: .infinity)
                                .background(almasihGreen.opacity(0.08))
                                .clipShape(
                                    RoundedRectangle(cornerRadius: 16)
                                )
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("tool_button_\(tool.id)")
                        }
                    }
                    .padding()
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .environment(
            \.layoutDirection,
            isArabic ? .rightToLeft : .leftToRight
        )
        .preferredColorScheme(.dark)
    }
}

// MARK: - Tool Details

private struct ToolDetailView: View {
    let tool: ALMASIHTool
    let isArabic: Bool

    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var network = NetworkStatusObserver()

    @State private var batteryLevel: Float = -1
    @State private var batteryState = UIDevice.BatteryState.unknown
    @State private var batteryLastUpdated: Date?

    @State private var totalStorage: Int64 = 0
    @State private var availableStorage: Int64 = 0
    @State private var storageAvailable = false

    private var batteryPercentage: String {
        guard batteryLevel.isFinite,
              batteryLevel >= 0,
              batteryLevel <= 1 else {
            return isArabic ? "غير متاح" : "Unavailable"
        }

        return "\(Int((batteryLevel * 100).rounded()))%"
    }

    private var usedStorage: Int64 {
        max(0, totalStorage - availableStorage)
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 22) {
                    Image(systemName: tool.icon)
                        .font(.system(size: 45))
                        .foregroundColor(almasihGreen)
                        .padding(.top, 25)

                    switch tool.id {
                    case 0:
                        networkInformation
                    case 1:
                        deviceInformation
                    case 2:
                        storageInformation
                    case 3:
                        batteryInformation
                    case 4:
                        settingsInformation
                    default:
                        Text(
                            isArabic
                                ? "الأداة غير متاحة"
                                : "Tool unavailable"
                        )
                        .foregroundColor(.white)
                    }
                }
                .padding()
            }
        }
        .navigationTitle(tool.title)
        .navigationBarTitleDisplayMode(.inline)
        .environment(
            \.layoutDirection,
            isArabic ? .rightToLeft : .leftToRight
        )
        .preferredColorScheme(.dark)
        .onAppear {
            if tool.id == 0 {
                network.start(isArabic: isArabic)
                network.checkInternet(isArabic: isArabic)
            }

            if tool.id == 2 {
                refreshStorage()
            }

            if tool.id == 3 {
                UIDevice.current.isBatteryMonitoringEnabled = true
                refreshBattery()

                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    guard UIDevice.current.isBatteryMonitoringEnabled else {
                        return
                    }
                    refreshBattery()
                }
            }
        }
        .onDisappear {
            network.stop()

            if tool.id == 3 {
                UIDevice.current.isBatteryMonitoringEnabled = false
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: UIDevice.batteryLevelDidChangeNotification
            )
        ) { _ in
            if tool.id == 3 {
                refreshBattery()
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: UIDevice.batteryStateDidChangeNotification
            )
        ) { _ in
            if tool.id == 3 {
                refreshBattery()
            }
        }
        .onChange(of: scenePhase) { newPhase in
            guard tool.id == 3 else { return }

            if newPhase == .active {
                UIDevice.current.isBatteryMonitoringEnabled = true

                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    guard UIDevice.current.isBatteryMonitoringEnabled else {
                        return
                    }
                    refreshBattery()
                }
            }
        }
    }

    // MARK: Network

    private var networkInformation: some View {
        VStack(spacing: 18) {
            infoRow(
                isArabic ? "حالة الشبكة" : "Network Status",
                network.networkStatus,
                identifier: "network_status"
            )

            infoRow(
                isArabic ? "حالة الإنترنت" : "Internet Status",
                network.internetStatus,
                identifier: "network_internet_status"
            )

            infoRow(
                isArabic ? "زمن استجابة HTTPS" : "HTTPS Response Time",
                network.responseTime,
                identifier: "network_response_time"
            )

            Button {
                network.checkInternet(isArabic: isArabic)
            } label: {
                HStack {
                    if network.isChecking {
                        ProgressView().tint(.white)
                    }

                    Text(
                        isArabic
                            ? "إعادة فحص الاتصال"
                            : "Check Connection Again"
                    )
                }
                .frame(maxWidth: .infinity)
                .padding()
                .foregroundColor(.white)
                .background(almasihGreen.opacity(0.20))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .disabled(network.isChecking)
            .accessibilityIdentifier("network_check_button")

            Divider().overlay(Color.gray.opacity(0.4))

            Text(
                isArabic
                    ? "اختبار سرعة الإنترنت"
                    : "Internet Speed Test"
            )
            .font(.headline)
            .foregroundColor(.white)

            infoRow(
                isArabic ? "سرعة التنزيل" : "Download Speed",
                network.downloadSpeed,
                identifier: "download_speed"
            )

            infoRow(
                isArabic ? "سرعة الرفع" : "Upload Speed",
                network.uploadSpeed,
                identifier: "upload_speed"
            )

            Text(network.speedTestMessage)
                .font(.caption)
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)

            Button {
                network.runSpeedTest(isArabic: isArabic)
            } label: {
                HStack {
                    if network.isSpeedTesting {
                        ProgressView().tint(.white)
                    }

                    Text(
                        isArabic
                            ? "بدء اختبار السرعة"
                            : "Start Speed Test"
                    )
                }
                .frame(maxWidth: .infinity)
                .padding()
                .foregroundColor(.white)
                .background(almasihGreen.opacity(0.20))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .disabled(network.isSpeedTesting)
            .accessibilityIdentifier("speed_test_button")

            Text(
                isArabic
                    ? "اختبار السرعة يستخدم خادم ALMASIH ويرسل ويستقبل بيانات اختبار محدودة."
                    : "The speed test uses the ALMASIH server and transfers a limited test payload."
            )
            .font(.caption)
            .foregroundColor(.gray)
            .multilineTextAlignment(.center)

            Text(
                isArabic
                    ? "زمن استجابة HTTPS ليس Ping حقيقياً."
                    : "HTTPS response time is not true ICMP ping."
            )
            .font(.caption2)
            .foregroundColor(.gray)
            .multilineTextAlignment(.center)
        }
    }

    // MARK: Device Information

    private var deviceInformation: some View {
        VStack(spacing: 16) {
            infoRow(
                isArabic ? "نوع الجهاز" : "Device Type",
                UIDevice.current.model
            )

            infoRow(
                isArabic ? "معرّف طراز الجهاز" : "Device Model Identifier",
                deviceModelIdentifier
            )

            infoRow(
                isArabic ? "نظام التشغيل" : "Operating System",
                UIDevice.current.systemName
            )

            infoRow(
                isArabic ? "إصدار النظام" : "System Version",
                UIDevice.current.systemVersion
            )

            infoRow(
                isArabic ? "عدد الأنوية المنطقية" : "Logical CPU Cores",
                "\(ProcessInfo.processInfo.processorCount)"
            )

            infoRow(
                isArabic ? "الأنوية المتاحة حالياً" : "Active CPU Cores",
                "\(ProcessInfo.processInfo.activeProcessorCount)"
            )

            infoRow(
                isArabic ? "الذاكرة الفيزيائية" : "Physical Memory",
                formatBytes(
                    Int64(ProcessInfo.processInfo.physicalMemory)
                )
            )

            infoRow(
                isArabic ? "حالة حرارة الجهاز" : "Thermal State",
                thermalStateText
            )
        }
    }

    private var deviceModelIdentifier: String {
        var systemInfo = utsname()
        uname(&systemInfo)

        let machineSize = MemoryLayout.size(
            ofValue: systemInfo.machine
        )

        return withUnsafePointer(to: &systemInfo.machine) { pointer in
            pointer.withMemoryRebound(
                to: CChar.self,
                capacity: machineSize
            ) {
                String(cString: $0)
            }
        }
    }

    private var thermalStateText: String {
        switch ProcessInfo.processInfo.thermalState {
        case .nominal:
            return isArabic ? "طبيعية" : "Nominal"
        case .fair:
            return isArabic ? "معتدلة" : "Fair"
        case .serious:
            return isArabic ? "مرتفعة" : "Serious"
        case .critical:
            return isArabic ? "حرجة" : "Critical"
        @unknown default:
            return isArabic ? "غير معروفة" : "Unknown"
        }
    }

    // MARK: Storage

    private var storageInformation: some View {
        VStack(spacing: 16) {
            if storageAvailable {
                infoRow(
                    isArabic ? "السعة الكلية" : "Total Capacity",
                    formatBytes(totalStorage)
                )

                infoRow(
                    isArabic ? "المساحة المستخدمة" : "Used Capacity",
                    formatBytes(usedStorage)
                )

                infoRow(
                    isArabic ? "المساحة المتاحة" : "Available Capacity",
                    formatBytes(availableStorage)
                )

                if totalStorage > 0 {
                    ProgressView(
                        value: Double(usedStorage),
                        total: Double(totalStorage)
                    )
                    .tint(almasihGreen)

                    Text(
                        isArabic
                            ? "هذه قراءة لسعة وحدة التخزين التي يعرضها iOS، وقد تختلف عن السعة التسويقية للجهاز."
                            : "This is the storage capacity reported by iOS and may differ from the device's advertised capacity."
                    )
                    .font(.caption)
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                }
            } else {
                Text(
                    isArabic
                        ? "تعذر قراءة معلومات التخزين"
                        : "Unable to read storage information"
                )
                .foregroundColor(.gray)
            }

            Button {
                refreshStorage()
            } label: {
                Text(
                    isArabic
                        ? "تحديث التخزين"
                        : "Refresh Storage"
                )
                .frame(maxWidth: .infinity)
                .padding()
                .foregroundColor(.white)
                .background(almasihGreen.opacity(0.20))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    private func refreshStorage() {
        do {
            let url = URL(fileURLWithPath: NSHomeDirectory())

            let values = try url.resourceValues(forKeys: [
                .volumeTotalCapacityKey,
                .volumeAvailableCapacityKey
            ])

            guard let total = values.volumeTotalCapacity,
                  let available = values.volumeAvailableCapacity,
                  total > 0 else {
                storageAvailable = false
                return
            }

            totalStorage = Int64(total)
            availableStorage = Int64(available)
            storageAvailable = true
        } catch {
            storageAvailable = false
        }
    }

    // MARK: Battery

    private var batteryInformation: some View {
        VStack(spacing: 16) {
            infoRow(
                isArabic ? "مستوى البطارية" : "Battery Level",
                batteryPercentage,
                identifier: "battery_percentage"
            )

            infoRow(
                isArabic ? "حالة الشحن" : "Charging State",
                batteryStateText,
                identifier: "battery_state"
            )

            infoRow(
                isArabic ? "وقت آخر قراءة" : "Last Reading Time",
                batteryLastUpdatedText,
                identifier: "battery_last_updated"
            )

            Button {
                refreshBattery()
            } label: {
                Text(
                    isArabic
                        ? "تحديث قراءة البطارية"
                        : "Refresh Battery Reading"
                )
                .frame(maxWidth: .infinity)
                .padding()
                .foregroundColor(.white)
                .background(almasihGreen.opacity(0.20))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .accessibilityIdentifier("battery_refresh_button")

            Text(
                isArabic
                    ? "هذه قراءة البطارية التي يتيحها iOS للتطبيق. قد تتأخر عن شريط الحالة، ولا توفر Apple واجهة عامة تضمن تطابقهما لحظياً."
                    : "This is the battery reading exposed by iOS. It may lag behind the status bar; Apple provides no public API guaranteeing an exact live match."
            )
            .font(.caption)
            .foregroundColor(.gray)
            .multilineTextAlignment(.center)
        }
    }

    private var batteryLastUpdatedText: String {
        guard let batteryLastUpdated else {
            return isArabic ? "لم تتم القراءة بعد" : "Not read yet"
        }

        return batteryLastUpdated.formatted(
            date: .omitted,
            time: .shortened
        )
    }

    private var batteryStateText: String {
        switch batteryState {
        case .charging:
            return isArabic ? "قيد الشحن" : "Charging"
        case .full:
            return isArabic ? "ممتلئة" : "Full"
        case .unplugged:
            return isArabic ? "غير موصولة بالشاحن" : "Unplugged"
        case .unknown:
            return isArabic ? "غير معروف" : "Unknown"
        @unknown default:
            return isArabic ? "غير معروف" : "Unknown"
        }
    }

    private func refreshBattery() {
        guard tool.id == 3 else { return }

        let device = UIDevice.current

        if !device.isBatteryMonitoringEnabled {
            device.isBatteryMonitoringEnabled = true
        }

        let level = device.batteryLevel

        if level.isFinite && level >= 0 && level <= 1 {
            batteryLevel = level
            batteryLastUpdated = Date()
        } else {
            batteryLevel = -1
            batteryLastUpdated = nil
        }

        batteryState = device.batteryState
    }

    // MARK: App Settings

    private var settingsInformation: some View {
        VStack(spacing: 18) {
            Text(
                isArabic
                    ? "إعدادات تطبيق ALMASIH"
                    : "ALMASIH App Settings"
            )
            .foregroundColor(.white)
            .font(.headline)

            Button {
                guard let url = URL(
                    string: UIApplication.openSettingsURLString
                ) else {
                    return
                }

                UIApplication.shared.open(url)
            } label: {
                HStack {
                    Image(systemName: "gearshape")

                    Text(
                        isArabic
                            ? "فتح إعدادات التطبيق"
                            : "Open App Settings"
                    )
                }
                .frame(maxWidth: .infinity)
                .padding()
                .foregroundColor(.white)
                .background(almasihGreen.opacity(0.20))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    // MARK: Shared UI

    private func infoRow(
        _ title: String,
        _ value: String,
        identifier: String? = nil
    ) -> some View {
        HStack {
            Text(title)
                .foregroundColor(.gray)

            Spacer()

            Text(value)
                .foregroundColor(.white)
                .multilineTextAlignment(.trailing)
                .accessibilityIdentifier(identifier ?? "")
        }
        .padding()
        .background(almasihGreen.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func formatBytes(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useGB, .useMB]
        formatter.countStyle = .file

        return formatter.string(fromByteCount: bytes)
    }
}
