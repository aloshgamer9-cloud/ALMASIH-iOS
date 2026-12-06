import SwiftUI
import UIKit

struct ManagedApp: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var scheme: String
    var note: String
}

struct AppCenterView: View {
    let isArabic: Bool

    @AppStorage("almasihManagedApps")
    private var savedApps = "[]"

    @State private var searchText = ""
    @State private var showingAdd = false
    @State private var showingInfo = false
    @State private var showingOpenError = false
    @State private var openErrorMessage = ""

    private let gold = Color(
        red: 0.12,
        green: 0.88,
        blue: 0.42
    )

    private let background = Color(
        red: 0.025,
        green: 0.025,
        blue: 0.03
    )

    private var apps: [ManagedApp] {
        guard let data = savedApps.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(
                [ManagedApp].self,
                from: data
              ) else {
            return []
        }

        return decoded
    }

    private var filteredApps: [ManagedApp] {
        let query = searchText.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !query.isEmpty else {
            return apps
        }

        return apps.filter {
            $0.name.localizedCaseInsensitiveContains(query) ||
            $0.note.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        ZStack {
            background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    header
                    heroCard
                    quickActions
                    searchBar
                    applicationsSection
                    managementCard
                    footer
                }
                .padding(.horizontal, 17)
                .padding(.top, 16)
                .padding(.bottom, 30)
            }
        }
        .sheet(isPresented: $showingAdd) {
            AddManagedAppView(isArabic: isArabic) {
                name, scheme, note in

                addApp(
                    name: name,
                    scheme: scheme,
                    note: note
                )
            }
        }
        .alert(
            isArabic ? "تعذّر فتح التطبيق" : "Unable to Open App",
            isPresented: $showingOpenError
        ) {
            Button(isArabic ? "حسناً" : "OK", role: .cancel) { }
        } message: {
            Text(openErrorMessage)
        }
        .alert(
            isArabic ? "معلومات إدارة التطبيقات" : "App Management Information",
            isPresented: $showingInfo
        ) {
            Button(isArabic ? "حسناً" : "OK", role: .cancel) { }
        } message: {
            Text(
                isArabic
                ? "يعرض هذا المركز التطبيقات التي تضيفها بنفسك. لا يسمح iOS للتطبيقات العادية بعرض جميع التطبيقات المثبتة أو حذف تطبيقات أخرى أو مسح بياناتها مباشرة. لإدارة التطبيقات انتقل إلى الإعدادات ثم عام ثم مساحة تخزين iPhone."
                : "This center displays applications you add manually. iOS does not allow ordinary apps to list every installed app, delete other apps, or erase their data directly. To manage apps, open Settings, General, then iPhone Storage."
            )
        }
        .environment(
            \.layoutDirection,
            isArabic ? .rightToLeft : .leftToRight
        )
        .preferredColorScheme(.dark)
        .onAppear {
            discoverSupportedApps()
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 15)
                    .fill(gold.opacity(0.13))
                    .frame(width: 49, height: 49)

                Text("☦︎")
                    .font(.system(size: 29))
                    .foregroundColor(gold)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("ALMASIH")
                    .font(.system(size: 13, weight: .heavy))
                    .tracking(3)
                    .foregroundColor(gold)

                Text(
                    isArabic
                    ? "مركز التطبيقات"
                    : "APPLICATION CENTER"
                )
                .font(.system(size: 19, weight: .bold))
                .foregroundColor(.white)
            }

            Spacer()

            Button {
                showingInfo = true
            } label: {
                Image(systemName: "info.circle")
                    .font(.system(size: 21))
                    .foregroundColor(gold)
                    .frame(width: 43, height: 43)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 13))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Hero

    private var heroCard: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 23)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.035, green: 0.20, blue: 0.10),
                            Color(red: 0.025, green: 0.09, blue: 0.05),
                            Color(red: 0.055, green: 0.055, blue: 0.06)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Circle()
                .fill(gold.opacity(0.10))
                .frame(width: 170, height: 170)
                .blur(radius: 35)
                .offset(x: 210, y: -65)

            VStack(alignment: .leading, spacing: 17) {
                HStack {
                    VStack(alignment: .leading, spacing: 7) {
                        Text(
                            isArabic
                            ? "مساحتك الرقمية"
                            : "YOUR DIGITAL SPACE"
                        )
                        .font(.system(size: 11, weight: .bold))
                        .tracking(2)
                        .foregroundColor(gold)

                        Text(
                            isArabic
                            ? "كل تطبيقاتك\nفي مكان واحد"
                            : "Your Apps.\nOne Place."
                        )
                        .font(.system(size: 27, weight: .heavy))
                        .foregroundColor(.white)
                        .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer()

                    Image(systemName: "square.grid.2x2.fill")
                        .font(.system(size: 43))
                        .foregroundColor(gold.opacity(0.8))
                }

                Divider()
                    .overlay(Color.white.opacity(0.12))

                HStack {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(
                            isArabic
                            ? "التطبيقات المحفوظة"
                            : "SAVED APPLICATIONS"
                        )
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.gray)

                        Text("\(apps.count)")
                            .font(.system(size: 30, weight: .heavy))
                            .foregroundColor(.white)
                    }

                    Spacer()

                    Button {
                        showingAdd = true
                    } label: {
                        Label(
                            isArabic ? "إضافة تطبيق" : "ADD APP",
                            systemImage: "plus"
                        )
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.black)
                        .padding(.horizontal, 15)
                        .padding(.vertical, 12)
                        .background(gold)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(19)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 23)
                .stroke(gold.opacity(0.25), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 23))
    }

    // MARK: - Quick Actions

    private var quickActions: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle(
                isArabic ? "الوصول السريع" : "QUICK ACCESS"
            )

            HStack(spacing: 11) {
                quickAction(
                    icon: "plus.app",
                    title: isArabic ? "إضافة تطبيق" : "Add App"
                ) {
                    showingAdd = true
                }

                quickAction(
                    icon: "arrow.clockwise",
                    title: isArabic ? "فحص التطبيقات" : "Scan Apps"
                ) {
                    searchText = ""
                    discoverSupportedApps()
                }

                quickAction(
                    icon: "gearshape",
                    title: isArabic ? "الإعدادات" : "Settings"
                ) {
                    openAppSettings()
                }
            }
        }
    }

    private func quickAction(
        icon: String,
        title: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 21, weight: .semibold))
                    .foregroundColor(gold)

                Text(title)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 83)
            .background(Color.white.opacity(0.055))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.white.opacity(0.07), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Search

    private var searchBar: some View {
        HStack(spacing: 11) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(gold)

            TextField(
                isArabic ? "ابحث عن تطبيق..." : "Search applications...",
                text: $searchText
            )
            .font(.system(size: 13))
            .foregroundColor(.white)
            .tint(gold)
            .autocorrectionDisabled()
        }
        .padding(.horizontal, 15)
        .frame(height: 49)
        .background(Color.white.opacity(0.055))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.07), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - Applications

    private var applicationsSection: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                sectionTitle(
                    isArabic ? "قائمة التطبيقات" : "APPLICATIONS"
                )

                Spacer()

                Text("\(filteredApps.count)")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(gold)
            }

            if filteredApps.isEmpty {
                emptyState
            } else {
                ForEach(filteredApps) { app in
                    appCard(app)
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 13) {
            Image(systemName: "square.stack.3d.up")
                .font(.system(size: 38))
                .foregroundColor(gold.opacity(0.85))

            Text(
                isArabic
                ? "لا توجد تطبيقات محفوظة"
                : "No Saved Applications"
            )
            .font(.system(size: 15, weight: .bold))
            .foregroundColor(.white)

            Text(
                isArabic
                ? "أضف تطبيقاتك هنا للوصول إليها بسرعة."
                : "Add your applications here for quick access."
            )
            .font(.system(size: 11))
            .foregroundColor(.gray)
            .multilineTextAlignment(.center)

            Button {
                showingAdd = true
            } label: {
                Label(
                    isArabic ? "إضافة أول تطبيق" : "Add First App",
                    systemImage: "plus"
                )
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.black)
                .padding(.horizontal, 17)
                .padding(.vertical, 11)
                .background(gold)
                .clipShape(RoundedRectangle(cornerRadius: 11))
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
        .padding(.horizontal, 15)
        .background(Color.white.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private func appCard(_ app: ManagedApp) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 13)
                    .fill(gold.opacity(0.13))
                    .frame(width: 48, height: 48)

                Image(systemName: "app.fill")
                    .font(.system(size: 22))
                    .foregroundColor(gold)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(app.name)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)

                Text(
                    app.note.isEmpty
                    ? (isArabic ? "تطبيق محفوظ" : "Saved application")
                    : app.note
                )
                .font(.system(size: 10))
                .foregroundColor(.gray)
                .lineLimit(1)
            }

            Spacer(minLength: 3)

            Button {
                openApp(app)
            } label: {
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(gold)
                    .frame(width: 35, height: 35)
                    .background(gold.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(
                isArabic ? "فتح التطبيق" : "Open application"
            )

            Button(role: .destructive) {
                removeApp(app)
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 13))
                    .foregroundColor(.red.opacity(0.9))
                    .frame(width: 35, height: 35)
                    .background(Color.red.opacity(0.09))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(
                isArabic ? "إزالة من القائمة" : "Remove from list"
            )
        }
        .padding(12)
        .background(Color.white.opacity(0.045))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Management

    private var managementCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 9) {
                Image(systemName: "iphone")
                    .font(.system(size: 17))
                    .foregroundColor(gold)

                Text(
                    isArabic
                    ? "إدارة جهاز iPhone"
                    : "IPHONE MANAGEMENT"
                )
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.white)
            }

            Text(
                isArabic
                ? "لإدارة التطبيقات المثبتة أو حذفها أو مراجعة مساحة التخزين، استخدم إعدادات iPhone."
                : "Use iPhone Settings to manage installed apps, delete apps, or review storage."
            )
            .font(.system(size: 11))
            .foregroundColor(.gray)
            .fixedSize(horizontal: false, vertical: true)

            Button {
                showingInfo = true
            } label: {
                HStack {
                    Text(
                        isArabic
                        ? "معرفة حدود إدارة التطبيقات"
                        : "About app management limits"
                    )

                    Spacer()

                    Image(systemName: "chevron.left")
                }
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(gold)
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.045))
        .overlay(
            RoundedRectangle(cornerRadius: 17)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 17))
    }

    private var footer: some View {
        VStack(spacing: 5) {
            Text("☦︎  ALMASIH")
                .font(.system(size: 11, weight: .bold))
                .tracking(2)
                .foregroundColor(gold.opacity(0.8))

            Text(
                isArabic
                ? "مركز التطبيقات"
                : "APPLICATION CENTER"
            )
            .font(.system(size: 9))
            .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 5)
    }

    // MARK: - Helpers

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 12, weight: .heavy))
            .tracking(1)
            .foregroundColor(.white)
    }

    private func discoverSupportedApps() {
        // iOS only allows checking URL schemes explicitly declared in Info.plist.
        // This is a supported-app scan, not a complete inventory of the device.
        let catalog: [(name: String, englishName: String, scheme: String)] = [
            ("يوتيوب", "YouTube", "youtube"),
            ("إنستغرام", "Instagram", "instagram"),
            ("تيك توك", "TikTok", "tiktok"),
            ("واتساب", "WhatsApp", "whatsapp"),
            ("تيليجرام", "Telegram", "tg"),
            ("سناب شات", "Snapchat", "snapchat"),
            ("فيسبوك", "Facebook", "fb"),
            ("إكس", "X", "twitter"),
            ("سبوتيفاي", "Spotify", "spotify"),
            ("خرائط Google", "Google Maps", "comgooglemaps")
        ]

        var updated = apps
        var didChange = false

        for item in catalog {
            guard let url = URL(string: "\(item.scheme)://"),
                  UIApplication.shared.canOpenURL(url) else {
                continue
            }

            let alreadySaved = updated.contains {
                $0.scheme.caseInsensitiveCompare(item.scheme) == .orderedSame
            }

            guard !alreadySaved else { continue }

            updated.append(
                ManagedApp(
                    name: isArabic ? item.name : item.englishName,
                    scheme: item.scheme,
                    note: isArabic ? "تم اكتشافه على الجهاز" : "Detected on this device"
                )
            )
            didChange = true
        }

        if didChange {
            save(updated)
        }
    }

    private func addApp(
        name: String,
        scheme: String,
        note: String
    ) {
        var updated = apps

        updated.append(
            ManagedApp(
                name: name,
                scheme: scheme,
                note: note
            )
        )

        save(updated)
    }

    private func removeApp(_ app: ManagedApp) {
        save(apps.filter { $0.id != app.id })
    }

    private func save(_ updated: [ManagedApp]) {
        guard let data = try? JSONEncoder().encode(updated),
              let json = String(data: data, encoding: .utf8) else {
            return
        }

        savedApps = json
    }

    // MARK: - Open Application

    private func openApp(_ app: ManagedApp) {
        let value = app.scheme.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !value.isEmpty else {
            showOpenError(
                isArabic
                ? "لم تتم إضافة رابط تشغيل لهذا التطبيق."
                : "No launch URL was added for this application."
            )
            return
        }

        let address = value.contains("://")
            ? value
            : "\(value)://"

        guard let url = URL(string: address) else {
            showOpenError(
                isArabic
                ? "رابط التشغيل غير صالح."
                : "The launch URL is invalid."
            )
            return
        }

        UIApplication.shared.open(url) { success in
            guard !success else { return }

            DispatchQueue.main.async {
                self.showOpenError(
                    self.isArabic
                    ? "تعذّر فتح التطبيق. تأكد من رابط التشغيل."
                    : "Unable to open the app. Check its launch URL."
                )
            }
        }
    }

    private func showOpenError(_ message: String) {
        openErrorMessage = message
        showingOpenError = true
    }

    private func openAppSettings() {
        guard let url = URL(
            string: UIApplication.openSettingsURLString
        ) else {
            return
        }

        UIApplication.shared.open(url)
    }
}

// MARK: - Add Application

private struct AddManagedAppView: View {
    let isArabic: Bool
    let onSave: (String, String, String) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var scheme = ""
    @State private var note = ""

    private let gold = Color(
        red: 0.12,
        green: 0.88,
        blue: 0.42
    )

    private var cleanName: String {
        name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(
                    red: 0.025,
                    green: 0.025,
                    blue: 0.03
                )
                .ignoresSafeArea()

                Form {
                    Section {
                        TextField(
                            isArabic ? "اسم التطبيق" : "Application name",
                            text: $name
                        )

                        TextField(
                            isArabic
                            ? "رابط التشغيل (اختياري)"
                            : "Launch URL scheme (optional)",
                            text: $scheme
                        )
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                        TextField(
                            isArabic
                            ? "ملاحظة (اختياري)"
                            : "Note (optional)",
                            text: $note
                        )
                    } header: {
                        Text(
                            isArabic
                            ? "بيانات التطبيق"
                            : "APPLICATION DETAILS"
                        )
                        .foregroundColor(gold)
                    } footer: {
                        Text(
                            isArabic
                            ? "مثال: example أو example://. يجب أن يدعم التطبيق رابط التشغيل هذا."
                            : "Example: example or example://. The application must support this URL scheme."
                        )
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle(
                isArabic ? "إضافة تطبيق" : "Add Application"
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(isArabic ? "إلغاء" : "Cancel") {
                        dismiss()
                    }
                    .foregroundColor(gold)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(isArabic ? "حفظ" : "Save") {
                        guard !cleanName.isEmpty else {
                            return
                        }

                        onSave(
                            cleanName,
                            scheme.trimmingCharacters(
                                in: .whitespacesAndNewlines
                            ),
                            note.trimmingCharacters(
                                in: .whitespacesAndNewlines
                            )
                        )

                        dismiss()
                    }
                    .foregroundColor(gold)
                    .disabled(cleanName.isEmpty)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}