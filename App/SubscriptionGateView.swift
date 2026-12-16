import SwiftUI
import Foundation
import UIKit

private struct SubscriptionStatusResponse: Decodable {
    let active: Bool
    let status: String
    let expiresAt: String?

    enum CodingKeys: String, CodingKey {
        case active, status
        case expiresAt = "expires_at"
    }
}

private struct SubscriptionRedeemResponse: Decodable {
    let status: String
}

private struct SubscriptionAPIError: Decodable {
    let error: String?
}

struct SubscriptionGateView: View {
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("almasih.subscription.device_id") private var deviceID = ""

    @State private var isAuthorized = false
    @State private var hasCheckedOnce = false
    @State private var isChecking = false
    @State private var isActivating = false
    @State private var inviteCode = ""
    @State private var ownerAccessKey = ""
    @State private var errorMessage = ""
    @State private var verificationWarning = ""
    @State private var expiryText = ""

    private let baseURL = "https://almasih-ios.aloshgamer9.workers.dev"
    private let gold = Color(red: 0.78, green: 0.62, blue: 0.30)

    var body: some View {
        Group {
            if isAuthorized {
                ZStack(alignment: .top) {
                    ContentView()
                    if !verificationWarning.isEmpty {
                        Text(verificationWarning)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .frame(maxWidth: .infinity)
                            .background(Color.orange.opacity(0.92))
                            .padding(.horizontal, 16)
                            .padding(.top, 5)
                    }
                }
            } else {
                activationScreen
            }
        }
        .task {
            #if DEBUG
            // UI automation only: keep simulator tests independent of live subscription data.
            // This bypass is excluded from Release builds and cannot authorize production users.
            if ProcessInfo.processInfo.arguments.contains("--ui-testing") || ProcessInfo.processInfo.environment["ALMASIH_UI_TESTING"] == "1" {
                isAuthorized = true
                hasCheckedOnce = true
                return
            }
            #endif

            if deviceID.isEmpty {
                deviceID = UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
            }

            if let savedOwnerKey = OwnerCredentialStore.load() {
                if await verifyOwnerAccessKey(savedOwnerKey) {
                    isAuthorized = true
                    hasCheckedOnce = true
                    return
                }
            }

            await checkSubscription(silent: false)

            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 30_000_000_000)
                if !Task.isCancelled {
                    await checkSubscription(silent: true)
                }
            }
        }
        .onChange(of: scenePhase) { newPhase in
            if newPhase == .active {
                Task { await checkSubscription(silent: true) }
            }
        }
    }

    private var activationScreen: some View {
        ZStack {
            Color(red: 0.025, green: 0.025, blue: 0.03).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 22) {
                    Spacer(minLength: 55)

                    ZStack {
                        Circle()
                            .fill(gold.opacity(0.12))
                            .frame(width: 104, height: 104)
                        Text("☦︎")
                            .font(.system(size: 58, weight: .medium))
                            .foregroundStyle(gold)
                    }

                    VStack(spacing: 8) {
                        Text("ALMASIH")
                            .font(.system(size: 27, weight: .heavy))
                            .tracking(4)
                            .foregroundStyle(.white)
                        Text("SUBSCRIPTION ACCESS")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(2)
                            .foregroundStyle(gold)
                        Text("أدخل رمز الاشتراك لتفعيل الوصول إلى التطبيق")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.white.opacity(0.78))
                            .multilineTextAlignment(.center)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("رمز الاشتراك")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(gold)

                        TextField("XXXX-XXXX-XXXX", text: $inviteCode)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .font(.system(size: 16, weight: .bold, design: .monospaced))
                            .multilineTextAlignment(.center)
                            .padding(15)
                            .background(Color.white.opacity(0.07))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(gold.opacity(0.45), lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 12))

                        Button {
                            Task { await activateSubscription() }
                        } label: {
                            HStack(spacing: 9) {
                                if isActivating {
                                    ProgressView().tint(.black)
                                } else {
                                    Image(systemName: "lock.open.fill")
                                }
                                Text(isActivating ? "جارٍ التفعيل..." : "تفعيل الاشتراك")
                            }
                            .font(.system(size: 13, weight: .heavy))
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .padding(15)
                            .background(gold)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                        .disabled(isActivating || inviteCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .opacity(isActivating || inviteCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.6 : 1)
                    }
                    .padding(18)
                    .background(Color.white.opacity(0.045))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(gold.opacity(0.22), lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    VStack(alignment: .leading, spacing: 10) {
                        Divider().overlay(Color.white.opacity(0.12))
                        Text("دخول المالك")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(gold)
                        SecureField("مفتاح إدارة المالك", text: $ownerAccessKey)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .textFieldStyle(.roundedBorder)
                            .accessibilityIdentifier("owner_access_key")
                        Button {
                            Task { await activateOwnerAccess() }
                        } label: {
                            Label("دخول المالك بدون اشتراك", systemImage: "crown.fill")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity)
                                .padding(13)
                                .background(gold)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                        .disabled(isActivating || ownerAccessKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    .padding(14)
                    .background(Color.white.opacity(0.035))
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                    if isChecking && !hasCheckedOnce {
                        ProgressView("جارٍ التحقق من الاشتراك...")
                            .tint(gold)
                            .foregroundStyle(.gray)
                    }

                    if !errorMessage.isEmpty {
                        Text(errorMessage)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.orange)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 8)
                    }

                    Button {
                        Task { await checkSubscription(silent: false) }
                    } label: {
                        Label("إعادة التحقق من الاشتراك", systemImage: "arrow.clockwise")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(gold)
                    }
                    .buttonStyle(.plain)
                    .disabled(isChecking || isActivating)

                    Spacer(minLength: 35)

                    Text("ALMASIH SYSTEM • Ali Qassim (Sheen)")
                        .font(.system(size: 9, weight: .medium))
                        .tracking(1)
                        .foregroundStyle(.gray)
                }
                .padding(24)
                .frame(maxWidth: 460)
                .frame(maxWidth: .infinity)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
    }

    @MainActor
    private func verifyOwnerAccessKey(_ key: String) async -> Bool {
        guard let url = URL(string: baseURL + "/owner/apps") else { return false }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 15
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else { return false }
            return (200...299).contains(http.statusCode)
        } catch {
            return false
        }
    }

    @MainActor
    private func activateOwnerAccess() async {
        let key = ownerAccessKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard key.count >= 24 else {
            errorMessage = "مفتاح المالك غير صالح."
            return
        }
        isActivating = true
        errorMessage = ""
        defer { isActivating = false }
        guard await verifyOwnerAccessKey(key) else {
            errorMessage = "تعذر التحقق من صلاحية المالك. تحقق من المفتاح واتصال الإنترنت."
            return
        }
        OwnerCredentialStore.save(key)
        ownerAccessKey = ""
        isAuthorized = true
        hasCheckedOnce = true
        errorMessage = ""
        verificationWarning = ""
    }

    @MainActor
    private func checkSubscription(silent: Bool) async {
        guard !deviceID.isEmpty, !isChecking else { return }

        isChecking = true
        defer {
            isChecking = false
            hasCheckedOnce = true
        }

        if let savedOwnerKey = OwnerCredentialStore.load(),
           await verifyOwnerAccessKey(savedOwnerKey) {
            isAuthorized = true
            verificationWarning = ""
            errorMessage = ""
            return
        }

        do {
            var components = URLComponents(string: baseURL + "/subscribe/status")
            components?.queryItems = [URLQueryItem(name: "device_id", value: deviceID)]
            guard let url = components?.url else { throw URLError(.badURL) }

            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.timeoutInterval = 15
            request.cachePolicy = .reloadIgnoringLocalCacheData

            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse,
                  (200...299).contains(http.statusCode) else {
                let apiError = try? JSONDecoder().decode(SubscriptionAPIError.self, from: data)
                throw NSError(
                    domain: "ALMASIHSubscription",
                    code: (response as? HTTPURLResponse)?.statusCode ?? -1,
                    userInfo: [NSLocalizedDescriptionKey: apiError?.error ?? "تعذر الاتصال بخادم الاشتراكات."]
                )
            }

            let result = try JSONDecoder().decode(SubscriptionStatusResponse.self, from: data)
            isAuthorized = result.active
            verificationWarning = ""

            if result.active {
                errorMessage = ""
                if let expiry = result.expiresAt {
                    expiryText = expiry
                }
            } else {
                expiryText = ""
                errorMessage = result.status == "expired"
                    ? "انتهت مدة اشتراكك. تواصل مع مالك المتجر."
                    : (result.status == "cancelled"
                        ? "تم إيقاف هذا الاشتراك من قبل المالك."
                        : "هذا الجهاز غير مفعّل. أدخل رمز اشتراك للمتابعة.")
            }
        } catch {
            if silent && isAuthorized {
                verificationWarning = "تعذر التحقق الآن؛ ستتم إعادة المحاولة تلقائياً."
            } else {
                errorMessage = "تعذر الاتصال بالخادم. تحقق من الإنترنت ثم أعد المحاولة."
            }
        }
    }

    @MainActor
    private func activateSubscription() async {
        let code = inviteCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !code.isEmpty else {
            errorMessage = "أدخل رمز الاشتراك أولاً."
            return
        }
        guard !deviceID.isEmpty else {
            errorMessage = "تعذر تحديد الجهاز. أعد فتح التطبيق."
            return
        }

        isActivating = true
        errorMessage = ""
        defer { isActivating = false }

        do {
            guard let url = URL(string: baseURL + "/subscribe/redeem") else {
                throw URLError(.badURL)
            }

            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.timeoutInterval = 20
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: [
                "code": code,
                "device_id": deviceID
            ])

            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse,
                  (200...299).contains(http.statusCode) else {
                let apiError = try? JSONDecoder().decode(SubscriptionAPIError.self, from: data)
                throw NSError(
                    domain: "ALMASIHSubscription",
                    code: (response as? HTTPURLResponse)?.statusCode ?? -1,
                    userInfo: [NSLocalizedDescriptionKey: apiError?.error ?? "رمز الاشتراك غير صالح أو مستخدم."]
                )
            }

            _ = try JSONDecoder().decode(SubscriptionRedeemResponse.self, from: data)
            inviteCode = ""
            await checkSubscription(silent: false)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
