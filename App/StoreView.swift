import SwiftUI
import Foundation
import UniformTypeIdentifiers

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

private struct UploadIPAResponse: Decodable {
    let ipaURL: String
    let fileName: String
    let size: Int

    enum CodingKeys: String, CodingKey {
        case ipaURL = "ipa_url"
        case fileName = "file_name"
        case size
    }
}

private struct OwnerAPIError: Decodable {
    let error: String?
}

struct StoreView: View {
    let isArabic: Bool
    let initialCategory: String

    @State private var ownerToken = ""
    @State private var showOwnerLogin = false
    @State private var catalogApps: [OwnerApp] = []
    @State private var selectedDetailApp: OwnerApp?
    @State private var catalogSearch = ""
    @State private var selectedCategory = "all"
    @AppStorage("almasih_store_favorite_app_ids") private var favoriteAppIDsStorage = ""
    @State private var catalogBusy = false
    @State private var catalogError = ""
    @State private var isLoggedIn = false
    @State private var isBusy = false
    @State private var apps: [OwnerApp] = []
    @State private var subscriptions: [OwnerSubscription] = []
    @State private var subscriptionDurationDrafts: [String: String] = [:]
    @State private var pendingSubscriptionAction: OwnerSubscription?
    @State private var showSubscriptionConfirmation = false
    @State private var editingAppID: String?
    @State private var appName = ""
    @State private var appVersion = ""
    @State private var appDescription = ""
    @State private var iconURL = ""
    @State private var ipaURL = ""
    @State private var selectedIPAURL: URL?
    @State private var showingIPAImporter = false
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
                } else if showOwnerLogin {
                    loginPanel
                    Button {
                        showOwnerLogin = false
                        errorMessage = ""
                    } label: {
                        Label(isArabic ? "العودة إلى واجهة المتجر" : "BACK TO STORE", systemImage: "arrow.uturn.backward")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(accent)
                            .frame(maxWidth: .infinity)
                            .padding(12)
                            .background(accent.opacity(0.10))
                    }
                    .buttonStyle(.plain)
                } else {
                    publicStorefront
                }

                developerFooter
            }
            .padding(16)
        }
        .refreshable {
            if !isLoggedIn && !showOwnerLogin {
                await loadPublicCatalog()
            } else if isLoggedIn {
                await refreshDashboard()
            }
        }
        .background(Color(red: 0.035, green: 0.03, blue: 0.025))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .environment(\.layoutDirection, isArabic ? .rightToLeft : .leftToRight)
        .preferredColorScheme(.dark)
        .fileImporter(
            isPresented: $showingIPAImporter,
            allowedContentTypes: [UTType(filenameExtension: "ipa") ?? .data],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                selectedIPAURL = urls.first
                errorMessage = ""
            case .failure(let error):
                errorMessage = isArabic
                    ? "تعذر اختيار الملف: \(error.localizedDescription)"
                    : "Could not select file: \(error.localizedDescription)"
            }
        }
        .sheet(item: $selectedDetailApp) { app in
            StoreAppDetailView(app: app, isArabic: isArabic, category: categoryLabel(categoryFor(app)))
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .onAppear {
            selectedCategory = initialCategory
        }
        .task {
            if !isLoggedIn && !showOwnerLogin {
                await loadPublicCatalog()
            }
        }
    }

    private var publicStorefront: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Text(isArabic ? "اكتشف تطبيقات ALMASIH" : "DISCOVER ALMASIH APPS")
                    .font(.system(size: 22, weight: .heavy))
                    .foregroundStyle(.white)
                Text(isArabic ? "متجر التطبيقات • إصدارات وروابط التحميل" : "APPLICATION MARKETPLACE • RELEASES & DOWNLOADS")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(accent)
                Text(isArabic ? "تصفح التطبيقات المنشورة واختر التطبيق لعرض تفاصيله." : "Browse published apps and open an app to view its details.")
                    .font(.system(size: 11))
                    .foregroundStyle(.gray)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                LinearGradient(
                    colors: [accent.opacity(0.20), Color.black.opacity(0.65)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(accent.opacity(0.35), lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 14))

            HStack(spacing: 9) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(accent)
                TextField(isArabic ? "ابحث عن تطبيق..." : "Search apps...", text: $catalogSearch)
                    .font(.system(size: 12))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .accessibilityIdentifier("store_catalog_search")
                if !catalogSearch.isEmpty {
                    Button { catalogSearch = "" } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.gray)
                    }
                }
            }
            .padding(12)
            .background(Color.white.opacity(0.055))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.08), lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 10))

            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 82), spacing: 8)],
                alignment: .leading,
                spacing: 8
            ) {
                categoryChip("all", isArabic ? "الكل" : "ALL")
                categoryChip("social", isArabic ? "التواصل" : "SOCIAL")
                categoryChip("entertainment", isArabic ? "الترفيه" : "ENTERTAINMENT")
                categoryChip("games", isArabic ? "الألعاب" : "GAMES")
                categoryChip("tools", isArabic ? "الأدوات" : "TOOLS")
                categoryChip("other", isArabic ? "أخرى" : "OTHER")
                categoryChip("favorites", isArabic ? "المفضلة" : "FAVORITES")
            }

            HStack {
                Label(isArabic ? "التطبيقات المتاحة" : "AVAILABLE APPS", systemImage: "square.grid.2x2.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(accent)
                Text(isArabic ? "\(visibleCatalogApps.count) تطبيق" : "\(visibleCatalogApps.count) APPS")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.gray)
                Spacer()
                Button {
                    Task { await loadPublicCatalog() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .foregroundStyle(accent)
                        .padding(8)
                        .background(accent.opacity(0.10))
                }
                .buttonStyle(.plain)
                .disabled(catalogBusy)
                .accessibilityIdentifier("store_public_refresh")
            }

            if catalogBusy && catalogApps.isEmpty {
                ProgressView(isArabic ? "تحميل المتجر..." : "Loading store...")
                    .tint(accent)
                    .frame(maxWidth: .infinity)
                    .padding(25)
            } else if !catalogError.isEmpty && catalogApps.isEmpty {
                VStack(spacing: 9) {
                    Image(systemName: "wifi.slash").font(.system(size: 24)).foregroundStyle(accent)
                    Text(catalogError).font(.system(size: 11)).foregroundStyle(.gray).multilineTextAlignment(.center)
                    Button(isArabic ? "إعادة المحاولة" : "TRY AGAIN") {
                        Task { await loadPublicCatalog() }
                    }
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(accent)
                }
                .frame(maxWidth: .infinity)
                .padding(22)
                .background(Color.white.opacity(0.04))
            } else if visibleCatalogApps.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "square.stack.3d.up").font(.system(size: 25)).foregroundStyle(accent)
                    Text(isArabic ? "ما لكينا تطبيقات تطابق بحثك بهذا القسم." : "No apps match your search in this category.")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.gray)
                        .multilineTextAlignment(.center)
                    Button {
                        catalogSearch = ""
                        selectedCategory = "all"
                    } label: {
                        Text(isArabic ? "عرض كل التطبيقات" : "SHOW ALL APPS")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 9)
                            .background(accent)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("store_show_all_apps")
                }
                .frame(maxWidth: .infinity)
                .padding(24)
                .background(Color.white.opacity(0.04))
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(visibleCatalogApps) { app in
                        publicAppCard(app)
                    }
                }
            }

            Button {
                showOwnerLogin = true
            } label: {
                Label(isArabic ? "دخول إدارة المتجر" : "STORE OWNER ACCESS", systemImage: "lock.shield")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.gray)
                    .frame(maxWidth: .infinity)
                    .padding(12)
                    .overlay(RoundedRectangle(cornerRadius: 9).stroke(Color.white.opacity(0.10), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("store_owner_access")
        }
    }

    private var visibleCatalogApps: [OwnerApp] {
        catalogApps.filter { app in
            let query = catalogSearch.trimmingCharacters(in: .whitespacesAndNewlines)
            let matchesSearch = query.isEmpty ||
                app.name.localizedCaseInsensitiveContains(query) ||
                (app.description ?? "").localizedCaseInsensitiveContains(query)
            let category = categoryFor(app)
            let matchesCategory = selectedCategory == "all" || selectedCategory == "favorites" || selectedCategory == category
            let matchesFavorites = selectedCategory != "favorites" || favoriteAppIDs.contains(app.id)
            return matchesSearch && matchesCategory && matchesFavorites
        }
    }

    private var favoriteAppIDs: Set<String> {
        Set(favoriteAppIDsStorage.split(separator: ",").map(String.init))
    }

    private func toggleFavorite(_ app: OwnerApp) {
        var ids = favoriteAppIDs
        if ids.contains(app.id) { ids.remove(app.id) } else { ids.insert(app.id) }
        favoriteAppIDsStorage = ids.sorted().joined(separator: ",")
    }
    private func categoryFor(_ app: OwnerApp) -> String {
        let text = (app.name + " " + (app.description ?? "")).lowercased()
        if ["telegram", "whatsapp", "instagram", "facebook", "messenger", "snapchat", "discord", "signal", "تواصل", "مراسلة", "دردشة"].contains(where: { text.contains($0) }) {
            return "social"
        }
        if ["game", "gaming", "لعبة", "العاب", "ألعاب", "لعب"].contains(where: { text.contains($0) }) {
            return "games"
        }
        if ["movie", "music", "video", "stream", "ترفيه", "أفلام", "موسيقى", "مشاهدة", "netflix", "youtube", "spotify", "فيديو"].contains(where: { text.contains($0) }) {
            return "entertainment"
        }
        if ["tool", "utility", "vpn", "browser", "أداة", "أدوات", "متصفح", "cleaner", "file manager", "ملفات", "تنظيف"].contains(where: { text.contains($0) }) {
            return "tools"
        }
        return "other"
    }

    private func categoryChip(_ key: String, _ title: String) -> some View {
        Button {
            selectedCategory = key
        } label: {
            HStack(spacing: 5) {
                if key == "favorites" {
                    Image(systemName: "heart.fill").font(.system(size: 8, weight: .bold))
                }
                Text(title)
            }
                .font(.system(size: 9, weight: .heavy))
                .foregroundStyle(selectedCategory == key ? .black : accent)
                .padding(.horizontal, 13)
                .padding(.vertical, 10)
                .background(selectedCategory == key ? accent : accent.opacity(0.09))
                .overlay(Capsule().stroke(accent.opacity(0.35), lineWidth: 1))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("store_category_\(key)")
    }

    private func publicAppCard(_ app: OwnerApp) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 11) {
                appIcon(app, size: 54)
                VStack(alignment: .leading, spacing: 5) {
                    Text(app.name)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                    Text((isArabic ? "الإصدار " : "VERSION ") + app.version)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(accent)
                    Text(categoryLabel(categoryFor(app)))
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.gray)
                }
                Spacer()
                Button {
                    toggleFavorite(app)
                } label: {
                    Image(systemName: favoriteAppIDs.contains(app.id) ? "heart.fill" : "heart")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(favoriteAppIDs.contains(app.id) ? accent : .gray)
                        .padding(9)
                        .background(accent.opacity(0.08))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(favoriteAppIDs.contains(app.id) ? (isArabic ? "إزالة من المفضلة" : "Remove from favorites") : (isArabic ? "إضافة إلى المفضلة" : "Add to favorites"))
                .accessibilityIdentifier("store_favorite_\(app.id)")
            }
            if let description = app.description, !description.isEmpty {
                Text(description)
                    .font(.system(size: 10))
                    .foregroundStyle(.gray)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .lineLimit(2)
            }
            Button {
                selectedDetailApp = app
            } label: {
                Label(isArabic ? "تفاصيل التطبيق" : "APP DETAILS", systemImage: "info.circle")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(accent)
                    .frame(maxWidth: .infinity)
                    .padding(9)
                    .background(accent.opacity(0.09))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("store_app_details_\(app.id)")
            if let url = URL(string: app.ipaURL), url.scheme?.lowercased() == "https" {
                Link(destination: url) {
                    Label(isArabic ? "فتح رابط التحميل" : "OPEN DOWNLOAD LINK", systemImage: "arrow.down.circle.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .padding(11)
                        .background(accent)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
        }
        .padding(13)
        .background(Color.white.opacity(0.045))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(accent.opacity(0.18), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func appIcon(_ app: OwnerApp, size: CGFloat) -> some View {
        Group {
            if let icon = app.iconURL, let url = URL(string: icon), url.scheme == "https" {
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                    } else {
                        Image(systemName: "app.fill").resizable().scaledToFit().padding(13).foregroundStyle(accent)
                    }
                }
            } else {
                Image(systemName: "app.fill")
                    .resizable()
                    .scaledToFit()
                    .padding(13)
                    .foregroundStyle(accent)
                    .background(accent.opacity(0.10))
            }
        }
        .frame(width: size, height: size)
        .background(Color.black.opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(accent.opacity(0.25), lineWidth: 1))
    }

    private func categoryLabel(_ key: String) -> String {
        switch key {
        case "social": return isArabic ? "التواصل الاجتماعي" : "SOCIAL"
        case "entertainment": return isArabic ? "الترفيه" : "ENTERTAINMENT"
        case "games": return isArabic ? "الألعاب" : "GAMES"
        case "tools": return isArabic ? "الأدوات" : "TOOLS"
        default: return isArabic ? "عام" : "GENERAL"
        }
    }

    @MainActor
    private func loadPublicCatalog() async {
        guard let url = URL(string: baseURL + "/apps") else { return }
        catalogBusy = true
        catalogError = ""
        defer { catalogBusy = false }
        do {
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.timeoutInterval = 20
            request.cachePolicy = .reloadIgnoringLocalCacheData
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                throw URLError(.badServerResponse)
            }
            catalogApps = try JSONDecoder().decode(OwnerAppsResponse.self, from: data).apps
        } catch {
            catalogError = isArabic
                ? "تعذر تحميل التطبيقات. تحقق من اتصال الإنترنت وحاول مجدداً."
                : "Could not load apps. Check your connection and try again."
        }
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

                Text(isArabic ? "متجر التطبيقات" : "APPLICATION MARKETPLACE")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)

                Text(isArabic ? "تطبيقاتك المفضلة في مكان واحد" : "YOUR APPS IN ONE PLACE")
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
                editingAppID == nil ? (isArabic ? "إضافة تطبيق IPA" : "ADD IPA APP") : (isArabic ? "تعديل بيانات التطبيق" : "EDIT APP DETAILS"),
                icon: "plus.app.fill"
            )

            inputField(isArabic ? "اسم التطبيق" : "App name", text: $appName, id: "store_app_name")
            inputField(isArabic ? "الإصدار" : "Version", text: $appVersion, id: "store_app_version")
            inputField(isArabic ? "وصف التطبيق" : "Description", text: $appDescription, id: "store_app_description")
            inputField(isArabic ? "رابط الأيقونة HTTPS (اختياري)" : "Icon HTTPS URL (optional)", text: $iconURL, id: "store_app_icon_url")

            Button {
                showingIPAImporter = true
            } label: {
                actionLabel(
                    isArabic ? "اختيار ملف IPA من الآيفون" : "CHOOSE IPA FROM IPHONE",
                    icon: "doc.badge.plus"
                )
            }
            .disabled(isBusy)
            .accessibilityIdentifier("store_choose_ipa")

            if let selectedIPAURL {
                Label(selectedIPAURL.lastPathComponent, systemImage: "doc.fill")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(accent)
                    .lineLimit(2)
            }

            Text(isArabic ? "أو أدخل رابط IPA مباشر إذا كان الملف مستضافاً مسبقاً:" : "Or provide a direct IPA link if it is already hosted:")
                .font(.system(size: 10))
                .foregroundStyle(.gray)
            inputField(isArabic ? "رابط IPA HTTPS (اختياري عند اختيار ملف)" : "IPA HTTPS URL (optional when a file is selected)", text: $ipaURL, id: "store_app_ipa_url")

            Text(
                isArabic
                ? "الرفع المباشر يستخدم مساحة GitHub Releases المجانية. الحد الأقصى للملف 40 ميغابايت ويتطلب إعداد GITHUB_TOKEN مرة واحدة في الخادم."
                : "Direct upload uses free GitHub Releases storage. Files are limited to 40 MB and require one-time GITHUB_TOKEN setup on the server."
            )
            .font(.system(size: 10))
            .foregroundStyle(.gray)

            Button {
                Task { await addApp() }
            } label: {
                actionLabel(
                    editingAppID == nil ? (isArabic ? "نشر التطبيق في المتجر" : "PUBLISH APP") : (isArabic ? "حفظ التعديلات" : "SAVE CHANGES"),
                    icon: "arrow.up.circle.fill"
                )
            }
            .disabled(isBusy)
            .accessibilityIdentifier("store_publish_app")

            if editingAppID != nil {
                Button(isArabic ? "إلغاء التعديل" : "CANCEL EDIT") {
                    editingAppID = nil
                    appName = ""
                    appVersion = ""
                    appDescription = ""
                    iconURL = ""
                    ipaURL = ""
                    selectedIPAURL = nil
                }
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.gray)
                .frame(maxWidth: .infinity)
                .padding(8)
            }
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

                        HStack(spacing: 18) {
                            Button {
                                beginEditing(app)
                            } label: {
                                Label(isArabic ? "تعديل" : "EDIT", systemImage: "pencil")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(accent)
                            }
                            .accessibilityIdentifier("store_edit_\(app.id)")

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
                    isArabic ? "إدارة الاشتراكات" : "SUBSCRIPTION MANAGEMENT",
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
                    VStack(alignment: .leading, spacing: 9) {
                        HStack {
                            Text(item.inviteCode)
                                .font(.system(size: 12, weight: .heavy, design: .monospaced))
                                .foregroundStyle(accent)
                                .textSelection(.enabled)
                            Spacer()
                            Text(item.isActive == 1
                                 ? (isArabic ? "فعال" : "ACTIVE")
                                 : (isArabic ? "موقوف" : "INACTIVE"))
                                .font(.system(size: 9, weight: .heavy))
                                .foregroundStyle(item.isActive == 1 ? accent : .orange)
                        }

                        Text(isArabic
                             ? "المدة الحالية: \(item.durationDays) يوم"
                             : "Current duration: \(item.durationDays) days")
                            .font(.system(size: 10))
                            .foregroundStyle(.white)

                        Text(isArabic
                             ? "الانتهاء: \(item.expiresAt ?? "لم يُفعّل بعد")"
                             : "Expires: \(item.expiresAt ?? "Not activated")")
                            .font(.system(size: 9))
                            .foregroundStyle(.gray)
                            .textSelection(.enabled)

                        HStack(spacing: 8) {
                            TextField(
                                isArabic ? "المدة بالأيام" : "Duration in days",
                                text: Binding(
                                    get: { subscriptionDurationDrafts[item.id] ?? String(item.durationDays) },
                                    set: { subscriptionDurationDrafts[item.id] = $0 }
                                )
                            )
                            .keyboardType(.numberPad)
                            .padding(10)
                            .background(Color.black.opacity(0.4))
                            .clipShape(RoundedRectangle(cornerRadius: 8))

                            Button {
                                let rawValue = subscriptionDurationDrafts[item.id] ?? String(item.durationDays)
                                guard let value = Int(rawValue), (1...3650).contains(value) else {
                                    errorMessage = isArabic
                                        ? "أدخل مدة صحيحة من يوم واحد إلى 3650 يوماً."
                                        : "Enter a valid duration from 1 to 3650 days."
                                    return
                                }
                                Task { await updateSubscription(item, durationDays: value, isActive: nil) }
                            } label: {
                                Image(systemName: "calendar.badge.clock")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(.black)
                                    .padding(11)
                                    .background(accent)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                            .accessibilityLabel(isArabic ? "حفظ مدة الاشتراك" : "Save subscription duration")
                        }

                        Button {
                            pendingSubscriptionAction = item
                            showSubscriptionConfirmation = true
                        } label: {
                            Label(
                                item.isActive == 1
                                    ? (isArabic ? "إيقاف الاشتراك" : "CANCEL SUBSCRIPTION")
                                    : (isArabic ? "إعادة تفعيل الاشتراك" : "REACTIVATE SUBSCRIPTION"),
                                systemImage: item.isActive == 1 ? "pause.circle.fill" : "play.circle.fill"
                            )
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(item.isActive == 1 ? .orange : accent)
                            .frame(maxWidth: .infinity)
                            .padding(10)
                            .background(Color.white.opacity(0.045))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("store_subscription_toggle_\(item.id)")
                    }
                    .padding(11)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.black.opacity(0.3))
                    .clipShape(RoundedRectangle(cornerRadius: 9))
                }
            }
        }
        .confirmationDialog(
            isArabic ? "تأكيد تغيير حالة الاشتراك" : "Confirm subscription status change",
            isPresented: $showSubscriptionConfirmation,
            titleVisibility: .visible
        ) {
            if let item = pendingSubscriptionAction {
                Button(isArabic ? "تأكيد" : "Confirm") {
                    Task {
                        await updateSubscription(
                            item,
                            durationDays: nil,
                            isActive: item.isActive != 1
                        )
                    }
                }
                Button(isArabic ? "إلغاء" : "Cancel", role: .cancel) {
                    pendingSubscriptionAction = nil
                }
            }
        } message: {
            Text(isArabic
                 ? "سيتم تطبيق التغيير على الاشتراك في قاعدة بيانات الخادم."
                 : "This change will be applied to the subscription on the server.")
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
              !appVersion.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = isArabic
                ? "أدخل اسم التطبيق والإصدار."
                : "Enter the app name and version."
            return
        }

        let externalIPA = ipaURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if selectedIPAURL == nil {
            guard let ipa = URL(string: externalIPA),
                  ipa.scheme?.lowercased() == "https",
                  ipa.host != nil else {
                errorMessage = isArabic
                    ? "اختر ملف IPA أو أدخل رابط HTTPS صحيح."
                    : "Choose an IPA file or enter a valid HTTPS URL."
                return
            }
        }

        isBusy = true
        errorMessage = ""
        statusMessage = ""
        defer { isBusy = false }

        do {
            let publishedIPAURL: String
            if selectedIPAURL != nil {
                statusMessage = isArabic ? "جارٍ رفع ملف IPA..." : "Uploading IPA..."
                publishedIPAURL = try await uploadSelectedIPA()
            } else {
                publishedIPAURL = externalIPA
            }

            let body: [String: Any] = [
                "name": appName.trimmingCharacters(in: .whitespacesAndNewlines),
                "version": appVersion.trimmingCharacters(in: .whitespacesAndNewlines),
                "description": appDescription,
                "icon_url": iconURL,
                "ipa_url": publishedIPAURL
            ]
            _ = try await send(path: editingAppID.map { "/owner/apps/\($0)" } ?? "/owner/apps", method: editingAppID == nil ? "POST" : "PUT", body: body)
            appName = ""
            appVersion = ""
            appDescription = ""
            iconURL = ""
            ipaURL = ""
            selectedIPAURL = nil
            let wasEditing = editingAppID != nil
            editingAppID = nil
            statusMessage = wasEditing
                ? (isArabic ? "تم حفظ تعديلات التطبيق." : "App changes saved.")
                : (isArabic ? "تم رفع ونشر التطبيق في المتجر." : "App uploaded and published to the store.")
            await loadApps()
            await loadPublicCatalog()
        } catch {
            errorMessage = isArabic
                ? "تعذرت إضافة التطبيق: \(error.localizedDescription)"
                : "Could not add app: \(error.localizedDescription)"
        }
    }

    private func uploadSelectedIPA() async throws -> String {
        guard let fileURL = selectedIPAURL else {
            throw URLError(.fileDoesNotExist)
        }

        let hasAccess = fileURL.startAccessingSecurityScopedResource()
        defer {
            if hasAccess {
                fileURL.stopAccessingSecurityScopedResource()
            }
        }

        let fileData = try Data(contentsOf: fileURL)
        let maxBytes = 40 * 1024 * 1024
        guard !fileData.isEmpty, fileData.count <= maxBytes else {
            throw NSError(
                domain: "ALMASIHStore",
                code: 413,
                userInfo: [NSLocalizedDescriptionKey: isArabic
                    ? "حجم ملف IPA يجب ألا يتجاوز 40 ميغابايت."
                    : "The IPA file must be 40 MB or smaller."]
            )
        }

        let boundary = "ALMASIH-\(UUID().uuidString)"
        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(fileURL.lastPathComponent)\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: application/octet-stream\r\n\r\n".data(using: .utf8)!)
        body.append(fileData)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)

        guard let url = URL(string: baseURL + "/owner/upload-ipa") else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 180
        request.setValue("Bearer \(ownerToken)", forHTTPHeaderField: "Authorization")
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        let (data, response) = try await URLSession.shared.upload(for: request, from: body)
        guard let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        guard (200...299).contains(http.statusCode) else {
            let apiError = try? JSONDecoder().decode(OwnerAPIError.self, from: data)
            throw NSError(
                domain: "ALMASIHStore",
                code: http.statusCode,
                userInfo: [NSLocalizedDescriptionKey: apiError?.error ?? "HTTP \(http.statusCode)"]
            )
        }
        return try JSONDecoder().decode(UploadIPAResponse.self, from: data).ipaURL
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

    private func beginEditing(_ app: OwnerApp) {
        editingAppID = app.id
        appName = app.name
        appVersion = app.version
        appDescription = app.description ?? ""
        iconURL = app.iconURL ?? ""
        ipaURL = app.ipaURL
        selectedIPAURL = nil
        statusMessage = isArabic ? "عدّل البيانات ثم احفظ التغييرات." : "Edit the details, then save your changes."
        errorMessage = ""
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
    private func updateSubscription(
        _ item: OwnerSubscription,
        durationDays: Int?,
        isActive: Bool?
    ) async {
        if let durationDays, !(1...3650).contains(durationDays) {
            errorMessage = isArabic
                ? "أدخل مدة من يوم واحد إلى 3650 يوماً."
                : "Enter a duration from 1 to 3650 days."
            return
        }

        guard durationDays != nil || isActive != nil else {
            errorMessage = isArabic ? "لا يوجد تغيير لحفظه." : "There is no change to save."
            return
        }

        var body: [String: Any] = [:]
        if let durationDays { body["duration_days"] = durationDays }
        if let isActive { body["is_active"] = isActive }

        isBusy = true
        errorMessage = ""
        statusMessage = ""
        defer { isBusy = false }

        do {
            _ = try await send(
                path: "/owner/subscriptions/\(item.id)",
                method: "PUT",
                body: body
            )
            if let durationDays {
                subscriptionDurationDrafts[item.id] = String(durationDays)
            }
            pendingSubscriptionAction = nil
            statusMessage = isArabic
                ? "تم تحديث الاشتراك بنجاح."
                : "Subscription updated successfully."
            await loadSubscriptions()
        } catch {
            errorMessage = isArabic
                ? "تعذر تحديث الاشتراك: \(error.localizedDescription)"
                : "Could not update subscription: \(error.localizedDescription)"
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

private struct StoreAppDetailView: View {
    let app: OwnerApp
    let isArabic: Bool
    let category: String

    @Environment(\.dismiss) private var dismiss
    private let gold = Color(red: 0.78, green: 0.62, blue: 0.30)

    var body: some View {
        ZStack {
            Color(red: 0.035, green: 0.03, blue: 0.025).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 17) {
                    HStack {
                        Spacer()
                        Button { dismiss() } label: {
                            Image(systemName: "xmark").font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white).padding(10)
                                .background(Color.white.opacity(0.08)).clipShape(Circle())
                        }
                    }
                    HStack(spacing: 14) {
                        detailIcon
                        VStack(alignment: .leading, spacing: 6) {
                            Text(app.name).font(.system(size: 20, weight: .heavy)).foregroundStyle(.white)
                            Text((isArabic ? "الإصدار " : "VERSION ") + app.version)
                                .font(.system(size: 11, weight: .bold)).foregroundStyle(gold)
                            Text(category).font(.system(size: 10, weight: .medium)).foregroundStyle(.gray)
                        }
                        Spacer(minLength: 0)
                    }
                    Rectangle().fill(gold.opacity(0.35)).frame(height: 1)
                    VStack(alignment: .leading, spacing: 8) {
                        Text(isArabic ? "حول التطبيق" : "ABOUT THIS APP")
                            .font(.system(size: 11, weight: .heavy)).foregroundStyle(gold)
                        Text(app.description?.isEmpty == false ? app.description! : (isArabic ? "لا يوجد وصف مضاف لهذا التطبيق." : "No description provided."))
                            .font(.system(size: 12)).foregroundStyle(.white.opacity(0.82))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let url = URL(string: app.ipaURL), url.scheme?.lowercased() == "https" {
                        Link(destination: url) {
                            Label(isArabic ? "فتح رابط ملف التطبيق" : "OPEN APP FILE LINK", systemImage: "arrow.down.circle.fill")
                                .font(.system(size: 12, weight: .heavy)).foregroundStyle(.black)
                                .frame(maxWidth: .infinity).padding(14).background(gold)
                                .clipShape(RoundedRectangle(cornerRadius: 11))
                        }
                    } else {
                        Text(isArabic ? "رابط التحميل غير متاح حالياً." : "Download link is currently unavailable.")
                            .font(.system(size: 11)).foregroundStyle(.orange)
                    }
                    Text(isArabic ? "ملاحظة: فتح ملف IPA لا يعني تثبيته تلقائياً؛ قد تحتاج إلى طريقة توقيع وتثبيت متوافقة مع iOS." : "Note: Opening an IPA file does not install it automatically; a compatible iOS signing and installation method may be required.")
                        .font(.system(size: 10)).foregroundStyle(.gray)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(20)
            }
        }
        .environment(\.layoutDirection, isArabic ? .rightToLeft : .leftToRight)
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private var detailIcon: some View {
        if let raw = app.iconURL, let url = URL(string: raw), url.scheme?.lowercased() == "https" {
            AsyncImage(url: url) { phase in
                if let image = phase.image { image.resizable().scaledToFill() }
                else { Image(systemName: "app.fill").resizable().scaledToFit().padding(17).foregroundStyle(gold) }
            }
            .frame(width: 76, height: 76).background(gold.opacity(0.10))
            .clipShape(RoundedRectangle(cornerRadius: 17))
        } else {
            Image(systemName: "app.fill").resizable().scaledToFit().padding(17)
                .foregroundStyle(gold).frame(width: 76, height: 76)
                .background(gold.opacity(0.10)).clipShape(RoundedRectangle(cornerRadius: 17))
        }
    }
}