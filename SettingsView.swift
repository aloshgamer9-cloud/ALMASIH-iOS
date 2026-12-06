import SwiftUI

struct SettingsView: View {
    @AppStorage("appLanguage") private var appLanguage = "ar"

    private let accent = Color(red: 0.12, green: 0.88, blue: 0.42)

    private var isArabic: Bool {
        appLanguage == "ar"
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("ALMASIH")
                            .font(.system(size: 12, weight: .heavy))
                            .tracking(3)
                            .foregroundStyle(accent)

                        Text(isArabic ? "الإعدادات" : "SETTINGS")
                            .font(.largeTitle.bold())
                            .foregroundStyle(.white)

                        Text(isArabic ? "تحكم بتفضيلات التطبيق" : "Manage your app preferences")
                            .font(.subheadline)
                            .foregroundStyle(.gray)
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        Label(
                            isArabic ? "اللغة" : "Language",
                            systemImage: "globe"
                        )
                        .font(.headline)
                        .foregroundStyle(accent)

                        Picker(
                            isArabic ? "اختر اللغة" : "Choose Language",
                            selection: $appLanguage
                        ) {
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

                        settingRow(
                            isArabic ? "اسم التطبيق" : "App Name",
                            "ALMASIH"
                        )

                        Divider().overlay(Color.white.opacity(0.08))

                        settingRow(
                            isArabic ? "الإصدار" : "Version",
                            "1.1.0"
                        )

                        Divider().overlay(Color.white.opacity(0.08))

                        settingRow(
                            isArabic ? "رقم البناء" : "Build",
                            "44"
                        )

                        Divider().overlay(Color.white.opacity(0.08))

                        settingRow(
                            isArabic ? "النظام المدعوم" : "Supported iOS",
                            "iOS 16+"
                        )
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

                        Text(
                            isArabic
                            ? "ALMASIH • أدوات النظام المتاحة وفق صلاحيات iOS"
                            : "ALMASIH • System tools within iOS permissions"
                        )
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
