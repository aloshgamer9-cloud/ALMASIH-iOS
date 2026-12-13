import SwiftUI
import Foundation

private struct OwnerApp: Identifiable, Decodable {
    let id: String
    let name: String
    let version: String
    let description: String?
    let iconURL: String?
    let ipaURL: String

    enum CodingKeys: String, CodingKey {
        case id, name, version, description
        case iconURL = "icon_url"
        case ipaURL = "ipa_url"
    }
}

private struct OwnerAppsResponse: Decodable {
    let apps: [OwnerApp]
}

private struct OwnerSubscription: Identifiable, Decodable {
    let id: String
    let inviteCode: String
    let durationDays: Int
    let expiresAt: String?
    let isActive: Int

    enum CodingKeys: String, CodingKey {
        case id
        case inviteCode = "invite_code"
        case durationDays = "duration_days"
        case expiresAt = "expires_at"
        case isActive = "is_active"
    }
}

private struct OwnerSubscriptionsResponse: Decodable {
    let subscriptions: [OwnerSubscription]
}

private struct CreatedInvite: Decodable {
    let inviteCode: String
    let durationDays: Int

    enum CodingKeys: String, CodingKey {
        case inviteCode = "invite_code"
        case durationDays = "duration_days"
    }
}

private struct OwnerAPIError: Decodable {
    let error: String?
}

struct StoreView: View {
    let isArabic: Bool

    @State private var ownerToken = ""
    @State private var isLoggedIn = false
    @State private var isBusy = false
    @State private var apps: [OwnerApp] = []
    @State private var subscriptions: [OwnerSubscription] = []
    @State private var appName = ""
    @State private var appVersion = ""
    @State private var appDescription = ""
    @State private var iconURL = ""
    @State private var ipaURL = ""
    @State private var durationDays = "30"
    @State private var newInviteCode = ""
    @State private var statusMessage = ""
    @State private var errorMessage = ""

    private let accent = Color(red: 0.78, green: 0.62, blue: 0.30)
    private let baseURL = "https://almasih-ios.aloshgamer9.workers.dev"

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                header

                if isLoggedIn {
                    ownerDashboard
                } else {
                    loginPanel
                }

                developerFooter
            }
            .padding(16)
        }
        .background(Color.white.opacity(0.035))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .environment(\.layoutDirection, isArabic ? .rightToLeft : .leftToRight)
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(systemName: "storefront.fill")
                .font(.system(size: 25, weight: .bold))
                .foregroundStyle(accent)
                .frame(width: 54, height: 54)
                .background(accent.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 14))

            VStack(alignment: .leading, spacing: 5) {
                Text("ALMASIH STORE")
                    .font(.system(size: 11, weight: .heavy))
                    .tracking(2)
                    .foregroundStyle(accent)

                Text(isArabic ? "المتجر الخاص" : "PRIVATE STORE")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)

                Text(isArabic ? "إدارة التطبيقات والاشتراكات" : "APP AND SUBSCRIPTION MANAGEMENT")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.gray)
            }
            Spacer()
        }
    }

    private var loginPanel: some View {
        VStack(alignment: .leading, spacing: 13) {
            Label(
                isArabic ? "دخول المالك" : "OWNER LOGIN",
                systemImage: "lock.shield.fill"
            )
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(accent)

            Text(
                isArabic
                ? "هذه لوحة خاصة لإدارة متجر ALMASIH."
                : "Private administration for the ALMASIH Store."
            )
            .font(.system(size: 12))
            .foregroundStyle(.gray)

            SecureField(
                isArabic ? "مفتاح المالك" : "Owner access key",
                text: $ownerToken
            )
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .padding(14)
            .background(Color.black.opacity(0.4))
            .clipShape(RoundedRectangle(cornerRadius: 11))
            .accessibilityIdentifier("store_owner_token")

            Button {
                Task { await login() }
            } label: {
                actionLabel(
                    isArabic ? "دخول إلى المتجر" : "ENTER STORE",
                    icon: "lock.open.fill"
                )
            }
            .disabled(isBusy || ownerToken.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .accessibilityIdentifier("store_owner_login")

            messageViews
        }
        .padding(16)
        .background(Color.white.opacity(0.055))
        .clipShape(RoundedRectangle(cornerRadius: 15))
    }

    private var ownerDashboard: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Label(
                    isArabic ? "لوحة إدارة المتجر" : "STORE DASHBOARD",
                    systemImage: "square.grid.2x2.fill"
                )
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(accent)

                Spacer()

                Button(isArabic ? "خروج" : "LOG OUT") {
                    ownerToken = ""
                    isLoggedIn = false
                    apps = []
                    subscriptions = []
                    statusMessage = ""
                    errorMessage = ""
                }
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.white)
                .accessibilityIdentifier("store_owner_logout")
            }

            addAppPanel
            invitePanel
            publishedAppsPanel
            subscriptionsPanel
            messageViews
        }
    }

    private var addAppPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            panelTitle(
                isArabic ? "إضافة تطبيق IPA" : "ADD IPA APP",
                icon: "plus.app.fill"
            )

            inputField(isArabic ? "اسم التطبيق" : "App name", text: $appName, id: "store_app_name")
            inputField(isArabic ? "الإصدار" : "Version", text: $appVersion, id: "store_app_version")
            inputField(isArabic ? "وصف التطبيق" : "Description", text: $appDescription, id: "store_app_description")
            inputField(isArabic ? "رابط الأيقونة HTTPS (اختياري)" : "Icon HTTPS URL (optional)", text: $iconURL, id: "store_app_icon_url")
            inputField(isArabic ? "رابط ملف IPA المباشر HTTPS" : "Direct IPA HTTPS URL", text: $ipaURL, id: "store_app_ipa_url")

            Text(
                isArabic
                ? "أدخل رابط HTTPS مباشر لملف IPA؛ الخادم الحالي يحفظ الرابط ولا يرفع ملفاً من الهاتف."
                : "Enter a direct HTTPS link to the IPA. The current server stores the link; it does not upload a file from the phone."
            )
            .font(.system(size: 10))
            .foregroundStyle(.gray)

            Button {
                Task { await addApp() }
            } label: {
                actionLabel(
                    isArabic ? "نشر التطبيق في المتجر" : "PUBLISH APP",
                    icon: "arrow.up.circle.fill"
                )
            }
            .disabled(isBusy)
            .accessibilityIdentifier("store_publish_app")
        }
        .padding(15)
        .background(Color.white.opacity(0.055))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var invitePanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            panelTitle(
                isArabic ? "رموز الاشتراك" : "SUBSCRIPTION CODES",
                icon: "ticket.fill"
            )

            inputField(
                isArabic ? "مدة الاشتراك بالأيام" : "Duration in days",
                text: $durationDays,
                id: "store_invite_duration"
            )
            .keyboardType(.numberPad)

            Button {
                Task { await createInvite() }
            } label: {
                actionLabel(
                    isArabic ? "إنشاء رمز دعوة" : "CREATE INVITE CODE",
                    icon: "key.fill"
                )
            }
            .disabled(isBusy)
            .accessibilityIdentifier("store_create_invite")

            if !newInviteCode.isEmpty {
                Text(newInviteCode)
                    .font(.system(size: 14, weight: .heavy, design: .monospaced))
                    .foregroundStyle(accent)
                    .textSelection(.enabled)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .background(Color.black.opacity(0.35))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .accessibilityIdentifier("store_new_invite_code")
            }
        }
        .padding(15)
        .background(Color.white.opacity(0.055))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var publishedAppsPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                panelTitle(
                    isArabic ? "التطبيقات المنشورة" : "PUBLISHED APPS",
                    icon: "square.stack.3d.up.fill"
                )
                Spacer()
                Button {
                    Task { await refreshDashboard() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .foregroundStyle(accent)
                }
                .accessibilityIdentifier("store_refresh_apps")
            }

            if apps.isEmpty {
                emptyLabel(isArabic ? "لا توجد تطبيقات منشورة." : "No apps published.")
            } else {
                ForEach(apps) { app in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 12) {
                            if let icon = app.iconURL, let url = URL(string: icon) {
                                AsyncImage(url: url) { image in
                                    image.resizable().scaledToFill()
                                } placeholder: {
                                    Image(systemName: "app.fill")
                                        .foregroundStyle(accent)
                                }
                                .frame(width: 48, height: 48)
                                .clipShape(RoundedRectangle(cornerRadius: 11))
                            } else {
                                Image(systemName: "app.fill")
                                    .font(.system(size: 23))
                                    .foregroundStyle(accent)
                                    .frame(width: 48, height: 48)
                                    .background(accent.opacity(0.12))
                                    .clipShape(RoundedRectangle(cornerRadius: 11))
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text(app.name)
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(.white)
                                Text(app.version)
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(accent)
                            }
                            Spacer()
                        }

                        if let description = app.description, !description.isEmpty {
                            Text(description)
                                .font(.system(size: 10))
                                .foregroundStyle(.gray)
                        }

                        Text(app.ipaURL)
                            .font(.system(size: 9))
                            .foregroundStyle(.gray)
                            .lineLimit(2)
                            .textSelection(.enabled)

                        Button(role: .destructive) {
                            Task { await deleteApp(app) }
                        } label: {
                            Label(
                                isArabic ? "حذف التطبيق" : "DELETE APP",
                                systemImage: "trash"
                            )
                            .font(.system(size: 10, weight: .bold))
                        }
                        .accessibilityIdentifier("store_delete_\(app.id)")
                    }
                    .padding(11)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.black.opacity(0.3))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
        }
        .padding(15)
        .background(Color.white.opacity(0.055))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var subscriptionsPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                panelTitle(
                    isArabic ? "الاشتراكات" : "SUBSCRIPTIONS",
                    icon: "person.badge.key.fill"
                )
                Spacer()
                Button {
                    Task { await loadSubscriptions() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .foregroundStyle(accent)
                }
                .accessibilityIdentifier("store_refresh_subscriptions")
            }

            if subscriptions.isEmpty {
                emptyLabel(isArabic ? "لا توجد رموز اشتراك." : "No subscription codes.")
            } else {
                ForEach(subscriptions) { item in
                    VStack(alignment: .leading, spacing: 5) {
                        Text(item.inviteCode)
                            .font(.system(size: 12, weight: .heavy, design: .monospaced))
                            .foregroundStyle(accent)
                            .textSelection(.enabled)

                        Text(
                            isArabic
                            ? "المدة: \(item.durationDays) يوم"
                            : "Duration: \(item.durationDays) days"
                        )
                        .font(.system(size: 10))
                        .foregroundStyle(.white)

                        Text(
                            isArabic
                            ? "الحالة: \(item.isActive == 1 ? "فعال" : "موقوف")"
                            : "Status: \(item.isActive == 1 ? "Active" : "Inactive")"
                        )
                        .font(.system(size: 10))
                        .foregroundStyle(.gray)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.black.opacity(0.3))
                    .clipShape(RoundedRectangle(cornerRadius: 9))
                }
            }
        }
        .padding(15)
        .background(Color.white.opacity(0.055))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var developerFooter: some View {
        VStack(spacing: 12) {
            Rectangle()
                .fill(accent.opacity(0.45))
                .frame(height: 1)

            VStack(spacing: 4) {
                Text(isArabic ? "تطوير وإشراف" : "DEVELOPED BY")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(2)
                    .foregroundStyle(accent)
                Text("Ali Qassim (Sheen)")
                    .font(.system(size: 16, weight: .heavy))
                    .foregroundStyle(.white)
                Text("ALMASIH SYSTEM")
                    .font(.system(size: 9, weight: .medium))
                    .tracking(2)
                    .foregroundStyle(.gray)
            }

            HStack(spacing: 10) {
                socialLink(
                    title: "Telegram",
                    icon: "paperplane.fill",
                    url: "https://t.me/zye0p"
                )
                socialLink(
                    title: "Instagram",
                    icon: "camera.fill",
                    url: "https://www.instagram.com/0de.z?evlk=enJoaDE5ajUzanV4&utm_source=qr"
                )
                socialLink(
                    title: "WhatsApp",
                    icon: "message.fill",
                    url: "https://wa.me/_0de?s=p"
                )
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(Color.black.opacity(0.55))
        .overlay(
            RoundedRectangle(cornerRadius: 15)
                .stroke(accent.opacity(0.35), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 15))
    }

    private func socialLink(title: String, icon: String, url: String) -> some View {
        Group {
            if let destination = URL(string: url) {
                Link(destination: destination) {
                    VStack(spacing: 6) {
                        Image(systemName: icon)
                            .font(.system(size: 17, weight: .semibold))
                        Text(title)
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundStyle(accent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(accent.opacity(0.10))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
        }
    }

    private var messageViews: some View {
        VStack(alignment: .leading, spacing: 6) {
            if isBusy {
                ProgressView(isArabic ? "يرجى الانتظار..." : "Please wait...")
                    .tint(accent)
            }
            if !statusMessage.isEmpty {
                Text(statusMessage)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(accent)
                    .accessibilityIdentifier("store_success_message")
            }
            if !errorMessage.isEmpty {
                Text(errorMessage)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.orange)
                    .accessibilityIdentifier("store_error_message")
            }
        }
    }

    private func panelTitle(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(accent)
    }

    private func inputField(_ placeholder: String, text: Binding<String>, id: String) -> some View {
        TextField(placeholder, text: text)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .padding(12)
            .background(Color.black.opacity(0.38))
            .clipShape(RoundedRectangle(cornerRadius: 9))
            .accessibilityIdentifier(id)
    }

    private func emptyLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11))
            .foregroundStyle(.gray)
            .padding(.vertical, 5)
    }

    private func actionLabel(_ title: String, icon: String) -> some View {
        HStack {
            if isBusy {
                ProgressView().tint(.black)
            } else {
                Image(systemName: icon)
            }
            Text(title)
        }
        .font(.system(size: 12, weight: .bold))
        .foregroundStyle(.black)
        .frame(maxWidth: .infinity)
        .padding(13)
        .background(accent)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    @MainActor
    private func login() async {
        errorMessage = ""
        statusMessage = ""
        isBusy = true
        defer { isBusy = false }

        do {
            let data = try await send(path: "/owner/apps", method: "GET")
            let result = try JSONDecoder().decode(OwnerAppsResponse.self, from: data)
            apps = result.apps
            isLoggedIn = true
            statusMessage = isArabic ? "تم تسجيل الدخول." : "Signed in successfully."
            await loadSubscriptions()
        } catch {
            errorMessage = isArabic
                ? "تعذر الدخول: \(error.localizedDescription)"
                : "Login failed: \(error.localizedDescription)"
        }
    }

    @MainActor
    private func addApp() async {
        guard !appName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !appVersion.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              let ipa = URL(string: ipaURL), ipa.scheme?.lowercased() == "https", ipa.host != nil else {
            errorMessage = isArabic
                ? "أدخل الاسم والإصدار ورابط IPA صحيح يبدأ بـ HTTPS."
                : "Enter the app name, version, and a valid HTTPS IPA URL."
            return
        }

        isBusy = true
        errorMessage = ""
        statusMessage = ""
        defer { isBusy = false }

        do {
            let body: [String: Any] = [
                "name": appName.trimmingCharacters(in: .whitespacesAndNewlines),
                "version": appVersion.trimmingCharacters(in: .whitespacesAndNewlines),
                "description": appDescription,
                "icon_url": iconURL,
                "ipa_url": ipaURL.trimmingCharacters(in: .whitespacesAndNewlines)
            ]
            _ = try await send(path: "/owner/apps", method: "POST", body: body)
            appName = ""
            appVersion = ""
            appDescription = ""
            iconURL = ""
            ipaURL = ""
            statusMessage = isArabic ? "تم نشر التطبيق في المتجر." : "App published to the store."
            await loadApps()
        } catch {
            errorMessage = isArabic
                ? "تعذرت إضافة التطبيق: \(error.localizedDescription)"
                : "Could not add app: \(error.localizedDescription)"
        }
    }

    @MainActor
    private func createInvite() async {
        guard let days = Int(durationDays), (1...3650).contains(days) else {
            errorMessage = isArabic ? "أدخل مدة من 1 إلى 3650 يوماً." : "Enter a duration from 1 to 3650 days."
            return
        }

        isBusy = true
        errorMessage = ""
        statusMessage = ""
        defer { isBusy = false }

        do {
            let data = try await send(
                path: "/owner/invites",
                method: "POST",
                body: ["duration_days": days]
            )
            let result = try JSONDecoder().decode(CreatedInvite.self, from: data)
            newInviteCode = result.inviteCode
            statusMessage = isArabic ? "تم إنشاء رمز الدعوة." : "Invite code created."
            await loadSubscriptions()
        } catch {
            errorMessage = isArabic
                ? "تعذر إنشاء الرمز: \(error.localizedDescription)"
                : "Could not create code: \(error.localizedDescription)"
        }
    }

    @MainActor
    private func deleteApp(_ app: OwnerApp) async {
        isBusy = true
        errorMessage = ""
        statusMessage = ""
        defer { isBusy = false }

        do {
            _ = try await send(path: "/owner/apps/\(app.id)", method: "DELETE")
            statusMessage = isArabic ? "تم حذف التطبيق." : "App deleted."
            await loadApps()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func refreshDashboard() async {
        await loadApps()
        await loadSubscriptions()
    }

    @MainActor
    private func loadApps() async {
        do {
            let data = try await send(path: "/owner/apps", method: "GET")
            apps = try JSONDecoder().decode(OwnerAppsResponse.self, from: data).apps
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func loadSubscriptions() async {
        do {
            let data = try await send(path: "/owner/subscriptions", method: "GET")
            subscriptions = try JSONDecoder().decode(OwnerSubscriptionsResponse.self, from: data).subscriptions
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func send(path: String, method: String, body: [String: Any]? = nil) async throws -> Data {
        guard let url = URL(string: baseURL + path) else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 25
        request.setValue("Bearer \(ownerToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        if let body {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }

        guard (200...299).contains(http.statusCode) else {
            let apiError = try? JSONDecoder().decode(OwnerAPIError.self, from: data)
            let message = apiError?.error ?? "HTTP \(http.statusCode)"
            throw NSError(
                domain: "ALMASIHStore",
                code: http.statusCode,
                userInfo: [NSLocalizedDescriptionKey: message]
            )
        }

        return data
    }
}
