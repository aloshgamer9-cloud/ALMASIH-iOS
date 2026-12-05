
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
            formatBytes(Int64(ProcessInfo.processInfo.physicalMemory))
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

    return withUnsafePointer(to: &systemInfo.machine) {
        $0.withMemoryRebound(
            to: CChar.self,
            capacity: MemoryLayout.size(ofValue: systemInfo.machine)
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
