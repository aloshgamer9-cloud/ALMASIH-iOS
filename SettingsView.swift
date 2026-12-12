import SwiftUI

private enum SettingsDestination: String, Identifiable {
    case tools
    case diagnostics
    case monitor
    case modules

    var id: String { rawValue }
}

struct SettingsView: View {
    @AppStorage("appLanguage") private var appLanguage = "ar"
    let isNetworkConnected: Bool
    @State private var activeDestination: SettingsDestination?

    private let accent = Color(red: 0.12, green: 0.88, blue: 0.42)

    private var isArabic: Bool { appLanguage == "ar" }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("ALMASIH")
                            .font(.system(size: 12, weight: .heavy))
                            .tracking(3)
                            .foregroundStyle(accent)

                        Text(isArabic ? "الإعدادات" : "SETTINGS")
                            .font(.largeTitle.bold())
                            .foregroundStyle(.white)

                        Text(isArabic ? "مركز التحكم بجميع أقسام المنصة" : "Central control for all platform sections")
                            .font(.subheadline)
                            .foregroundStyle(.gray)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text(isArabic ? "مراكز النظام" : "SYSTEM CENTERS")
                            .font(.caption.bold())
                            .tracking(1.5)
                            .foregroundStyle(accent)

                        destinationRow(
                            title: isArabic ? "الأدوات" : "Tools",
                            subtitle: isArabic ? "فحص الشبكة وسرعة الاتصال وأدوات الجهاز" : "Network checks, connection speed and device tools",
                            icon: "wrench.and.screwdriver",
                            destination: .tools,
                            identifier: "settings_section_tools"
                        )

                        destinationRow(
                            title: isArabic ? "التشخيص" : "Diagnostics",
                            subtitle: isArabic ? "فحص معلومات النظام وإنشاء تقرير" : "System checks and diagnostic reports",
                            icon: "stethoscope",
                            destination: .diagnostics,
                            identifier: "settings_section_diagnostics"
                        )

                        destinationRow(
                            title: isArabic ? "المراقبة" : "Monitor",
                            subtitle: isArabic ? "البطارية والتخزين والذاكرة والشبكة" : "Battery, storage, memory and network",
                            icon: "waveform.path",
                            destination: .monitor,
                            identifier: "settings_section_monitor"
                        )

                        destinationRow(
                            title: isArabic ? "الوحدات" : "Modules",
                            subtitle: isArabic ? "وحدات النظام والشبكة والأمان" : "System, network and security modules",
                            icon: "square.grid.2x2",
                            destination: .modules,
                            identifier: "settings_section_modules"
                        )
                    }
                    .padding(16)
                    .background(Color.white.opacity(0.055))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(accent.opacity(0.22), lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 18))

                    VStack(alignment: .leading, spacing: 14) {
                        Label(isArabic ? "اللغة" : "Language", systemImage: "globe")
                            .font(.headline)
                            .foregroundStyle(accent)

                        Picker(isArabic ? "اختر اللغة" : "Choose Language", selection: $appLanguage) {
                            Text("العربية").tag("ar")
                            Text("English").tag("en")
                        }
                        .pickerStyle(.segmented)
                        .accessibilityIdentifier("language_picker")
                    }
                    .padding(16)
                    .background(Color.white.opacity(0.06))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(accent.opacity(0.22), lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    VStack(alignment: .leading, spacing: 0) {
                        Text(isArabic ? "معلومات التطبيق" : "APP INFORMATION")
                            .font(.caption.bold())
                            .tracking(1.5)
                            .foregroundStyle(accent)
                            .padding(.bottom, 12)

                        settingRow(isArabic ? "اسم التطبيق" : "App Name", "ALMASIH")
                        Divider().overlay(Color.white.opacity(0.08))
                        settingRow(isArabic ? "الإصدار" : "Version", "1.1.0")
                        Divider().overlay(Color.white.opacity(0.08))
                        settingRow(isArabic ? "رقم البناء" : "Build", "44")
                        Divider().overlay(Color.white.opacity(0.08))
                        settingRow(isArabic ? "النظام المدعوم" : "Supported iOS", "iOS 16+")
                    }
                    .padding(16)
                    .background(Color.white.opacity(0.06))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(accent.opacity(0.22), lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.shield")
                            .foregroundStyle(accent)
                        Text(isArabic ? "ALMASIH • أدوات النظام المتاحة وفق صلاحيات iOS" : "ALMASIH • System tools within iOS permissions")
                            .font(.caption)
                            .foregroundStyle(.gray)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 6)
                }
                .padding()
            }
        }
        .environment(\.layoutDirection, isArabic ? .rightToLeft : .leftToRight)
        .preferredColorScheme(.dark)
        .sheet(item: $activeDestination) { destination in
            SettingsDestinationSheet(
                destination: destination,
                isNetworkConnected: isNetworkConnected,
                isArabic: isArabic
            )
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
    }

    private func destinationRow(
        title: String,
        subtitle: String,
        icon: String,
        destination: SettingsDestination,
        identifier: String
    ) -> some View {
        Button {
            activeDestination = destination
        } label: {
            HStack(spacing: 13) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(accent)
                    .frame(width: 44, height: 44)
                    .background(accent.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.gray)
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: 4)

                Image(systemName: isArabic ? "chevron.left" : "chevron.right")
                    .font(.caption.bold())
                    .foregroundStyle(accent)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white.opacity(0.045))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }

    private func settingRow(_ title: String, _ value: String) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.gray)
            Spacer(minLength: 12)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 12)
    }
}

private struct SettingsDestinationSheet: View {
    let destination: SettingsDestination
    let isNetworkConnected: Bool
    let isArabic: Bool

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(isArabic ? "مركز ALMASIH" : "ALMASIH CENTER")
                    .font(.caption.bold())
                    .tracking(1.2)
                    .foregroundStyle(Color(red: 0.12, green: 0.88, blue: 0.42))

                Spacer()

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.gray)
                }
                .accessibilityIdentifier("settings_destination_close")
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)

            Group {
                switch destination {
                case .tools:
                    ToolsView()
                case .diagnostics:
                    SystemDiagnosticsView(
                        isNetworkConnected: isNetworkConnected,
                        isArabic: isArabic
                    )
                case .monitor:
                    MonitorView()
                case .modules:
                    ModulesView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color.black.ignoresSafeArea())
        .environment(\.layoutDirection, isArabic ? .rightToLeft : .leftToRight)
        .preferredColorScheme(.dark)
    }
}
