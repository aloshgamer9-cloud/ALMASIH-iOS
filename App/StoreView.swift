import SwiftUI
import Foundation

private struct StoreAppRecord: Identifiable, Decodable {
    let id: String
    let name: String
    let version: String
    let description: String?
    let iconURL: String?
    let ipaURL: String

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case version
        case description
        case iconURL = "icon_url"
        case ipaURL = "ipa_url"
    }
}

private struct StoreAppsResponse: Decodable {
    let apps: [StoreAppRecord]
}

private struct StoreAPIError: Decodable {
    let error: String?
}

private struct SubscriptionActivation: Decodable {
    let status: String
    let durationDays: Int
    let expiresAt: String

    enum CodingKeys: String, CodingKey {
        case status
        case durationDays = "duration_days"
        case expiresAt = "expires_at"
    }
}

struct StoreView: View {
    let isArabic: Bool

    @AppStorage("almasihStoreDeviceID")
    private var deviceID = UUID().uuidString

    @AppStorage("almasihStoreExpiresAt")
    private var savedExpiresAt = ""

    @AppStorage("almasihStoreDuration")
    private var savedDuration = 0

    @State private var apps: [StoreAppRecord] = []
    @State private var inviteCode = ""
    @State private var isLoading = false
    @State private var isRedeeming = false
    @State private var errorMessage = ""
    @State private var infoMessage = ""

    private let accent = Color(red: 0.12, green: 0.88, blue: 0.42)
    private let baseURL = "https://almasih-ios.aloshgamer9.workers.dev"

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                storeHeader
                subscriptionCard
                appsHeader
                appList
                footer
            }
            .padding(16)
        }
        .background(Color.white.opacity(0.035))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .environment(
            \.layoutDirection,
            isArabic ? .rightToLeft : .leftToRight
        )
        .task {
            await loadApps()
        }
        .refreshable {
            await loadApps()
        }
    }

    private var storeHeader: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 15)
                    .fill(accent.opacity(0.14))
                    .frame(width: 52, height: 52)

                Image(systemName: "storefront.fill")
                    .font(.system(size: 23, weight: .bold))
                    .foregroundStyle(accent)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("ALMASIH")
                    .font(.system(size: 12, weight: .heavy))
                    .tracking(3)
                    .foregroundStyle(accent)

                Text(isArabic ? "المتجر الرسمي" : "OFFICIAL STORE")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)

                Text(isArabic ? "التطبيقات والتحديثات" : "APPS AND UPDATES")
                    .font(.system(size: 10, weight: .medium))
                    .tracking(1.2)
                    .foregroundStyle(.gray)
            }

            Spacer()

            Button {
                Task { await loadApps() }
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(accent)
                    .padding(11)
                    .background(accent.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 11))
            }
            .accessibilityIdentifier("store_refresh_button")
            .disabled(isLoading)
        }
        .padding(.bottom, 4)
    }

    private var subscriptionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(
                isArabic ? "تفعيل رمز الاشتراك" : "ACTIVATE SUBSCRIPTION",
                systemImage: "key.horizontal"
            )
            .font(.system(size: 13, weight: .bold))
            .foregroundStyle(accent)

            TextField(
                isArabic ? "أدخل رمز الدعوة" : "Enter invitation code",
                text: $inviteCode
            )
            .textInputAutocapitalization(.characters)
            .autocorrectionDisabled()
            .padding(13)
            .background(Color.black.opacity(0.35))
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .accessibilityIdentifier("store_redeem_code")

            Button {
                Task { await redeemSubscription() }
            } label: {
                HStack {
                    if isRedeeming {
                        ProgressView().tint(.black)
                    } else {
                        Image(systemName: "checkmark.seal.fill")
                    }
                    Text(isArabic ? "تفعيل الاشتراك" : "ACTIVATE")
                }
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity)
                .padding(13)
                .background(accent)
                .clipShape(RoundedRectangle(cornerRadius: 11))
            }
            .disabled(isRedeeming || inviteCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .accessibilityIdentifier("store_redeem_button")

            if !savedExpiresAt.isEmpty {
                Text(
                    isArabic
                    ? "آخر اشتراك مفعّل: \(savedDuration) يوم — \(savedExpiresAt)"
                    : "Last activated subscription: \(savedDuration) days — \(savedExpiresAt)"
                )
                .font(.system(size: 10))
                .foregroundStyle(accent)
                .textSelection(.enabled)
            }

            if !infoMessage.isEmpty {
                Text(infoMessage)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(accent)
                    .accessibilityIdentifier("store_status_message")
            }

            if !errorMessage.isEmpty {
                Text(errorMessage)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.orange)
                    .accessibilityIdentifier("store_error_message")
            }
        }
        .padding(15)
        .background(Color.white.opacity(0.055))
        .clipShape(RoundedRectangle(cornerRadius: 15))
    }

    private var appsHeader: some View {
        HStack {
            Text(isArabic ? "التطبيقات المتاحة" : "AVAILABLE APPS")
                .font(.system(size: 13, weight: .bold))
                .tracking(1)
                .foregroundStyle(accent)

            Spacer()

            Text("\(apps.count)")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(.gray)
        }
        .padding(.top, 4)
    }

    @ViewBuilder
    private var appList: some View {
        if isLoading && apps.isEmpty {
            ProgressView(isArabic ? "جارٍ تحميل المتجر..." : "Loading store...")
                .tint(accent)
                .frame(maxWidth: .infinity)
                .padding(28)
        } else if apps.isEmpty {
            VStack(spacing: 9) {
                Image(systemName: "shippingbox")
                    .font(.system(size: 30))
                    .foregroundStyle(.gray)

                Text(isArabic ? "لا توجد تطبيقات منشورة حالياً" : "No apps published yet")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)

                Text(isArabic ? "اسحب للأسفل لتحديث القائمة." : "Pull down to refresh the list.")
                    .font(.system(size: 10))
                    .foregroundStyle(.gray)
            }
            .frame(maxWidth: .infinity)
            .padding(25)
            .background(Color.white.opacity(0.045))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .accessibilityIdentifier("store_empty_state")
        } else {
            VStack(spacing: 11) {
                ForEach(apps) { app in
                    appCard(app)
                }
            }
        }
    }

    private func appCard(_ app: StoreAppRecord) -> some View {
        HStack(alignment: .top, spacing: 12) {
            appIcon(app.iconURL)

            VStack(alignment: .leading, spacing: 6) {
                Text(app.name)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .accessibilityIdentifier("store_app_name_\(app.id)")

                Text(isArabic ? "الإصدار \(app.version)" : "Version \(app.version)")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(accent)

                if let description = app.description, !description.isEmpty {
                    Text(description)
                        .font(.system(size: 11))
                        .foregroundStyle(.gray)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let url = secureIPAURL(app.ipaURL) {
                    Link(destination: url) {
                        Label(
                            isArabic ? "فتح رابط IPA" : "OPEN IPA LINK",
                            systemImage: "arrow.down.circle.fill"
                        )
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 9)
                        .background(accent)
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                    }
                    .accessibilityIdentifier("store_download_\(app.id)")
                } else {
                    Text(isArabic ? "رابط التحميل غير صالح" : "Invalid download link")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.orange)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.055))
        .overlay {
            RoundedRectangle(cornerRadius: 14)
                .stroke(accent.opacity(0.16), lineWidth: 1)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .accessibilityIdentifier("store_app_card_\(app.id)")
    }

    @ViewBuilder
    private func appIcon(_ rawURL: String?) -> some View {
        if let rawURL, let url = URL(string: rawURL), url.scheme?.lowercased() == "https" {
            AsyncImage(url: url) { phase in
                if let image = phase.image {
                    image.resizable().scaledToFill()
                } else {
                    iconPlaceholder
                }
            }
            .frame(width: 58, height: 58)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        } else {
            iconPlaceholder
        }
    }

    private var iconPlaceholder: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(accent.opacity(0.12))
                .frame(width: 58, height: 58)

            Image(systemName: "app.fill")
                .font(.system(size: 24))
                .foregroundStyle(accent)
        }
    }

    private var footer: some View {
        Text(
            isArabic
            ? "ملاحظة: تثبيت ملفات IPA يتطلب ملفاً موقعاً بشهادة iOS صالحة."
            : "Note: IPA installation requires a package signed with a valid iOS certificate."
        )
        .font(.system(size: 10))
        .foregroundStyle(.gray)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 3)
    }

    private func secureIPAURL(_ rawURL: String) -> URL? {
        guard let url = URL(string: rawURL),
              url.scheme?.lowercased() == "https",
              url.host != nil else {
            return nil
        }
        return url
    }

    @MainActor
    private func loadApps() async {
        guard let url = URL(string: baseURL + "/apps") else { return }
        isLoading = true
        errorMessage = ""

        defer { isLoading = false }

        do {
            var request = URLRequest(url: url)
            request.cachePolicy = .reloadIgnoringLocalCacheData
            request.timeoutInterval = 20

            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                throw URLError(.badServerResponse)
            }

            let result = try JSONDecoder().decode(StoreAppsResponse.self, from: data)
            apps = result.apps
        } catch {
            errorMessage = isArabic
                ? "تعذر تحميل المتجر. تحقق من اتصال الإنترنت والخادم."
                : "Could not load the store. Check your internet connection and server."
        }
    }

    @MainActor
    private func redeemSubscription() async {
        guard let url = URL(string: baseURL + "/subscribe/redeem") else { return }

        isRedeeming = true
        errorMessage = ""
        infoMessage = ""

        defer { isRedeeming = false }

        do {
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.timeoutInterval = 20
            request.httpBody = try JSONSerialization.data(withJSONObject: [
                "code": inviteCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased(),
                "device_id": deviceID
            ])

            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw URLError(.badServerResponse)
            }

            guard (200...299).contains(http.statusCode) else {
                let apiError = try? JSONDecoder().decode(StoreAPIError.self, from: data)
                throw StoreViewError.message(apiError?.error ?? "HTTP \(http.statusCode)")
            }

            let activation = try JSONDecoder().decode(SubscriptionActivation.self, from: data)
            savedExpiresAt = activation.expiresAt
            savedDuration = activation.durationDays
            inviteCode = ""
            infoMessage = isArabic
                ? "تم تفعيل الاشتراك بنجاح."
                : "Subscription activated successfully."
        } catch StoreViewError.message(let message) {
            errorMessage = isArabic ? "تعذر التفعيل: \(message)" : "Activation failed: \(message)"
        } catch {
            errorMessage = isArabic
                ? "تعذر الاتصال بالخادم. حاول مرة أخرى."
                : "Could not connect to the server. Please try again."
        }
    }
}

private enum StoreViewError: Error {
    case message(String)
}
