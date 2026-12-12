import SwiftUI

struct StoreHomeView: View {
    @AppStorage("appLanguage") private var appLanguage = "ar"
    @StateObject private var store = ALMASIHStoreService()
    @State private var searchText = ""
    @State private var selectedCategory = "all"
    @State private var showAdmin = false
    @State private var selectedApp: StoreApp?
    @State private var invitationCode = ""
    @State private var redeeming = false
    @State private var redeemError: String?
    @State private var showOwnerEntry = false
    @State private var ownerKey = ""
    @State private var ownerActivating = false
    @State private var ownerError: String?
    private let accent = Color(red: 0.12, green: 0.88, blue: 0.42)
    private var isArabic: Bool { appLanguage == "ar" }

    private var visibleApps: [StoreApp] {
        store.apps.filter { app in
            let categoryMatch = selectedCategory == "all" ||
                (selectedCategory == "games" ? app.category == "game" : app.category == selectedCategory)
            let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            return categoryMatch && (query.isEmpty ||
                app.name.localizedCaseInsensitiveContains(query) ||
                app.description.localizedCaseInsensitiveContains(query))
        }
    }

    var body: some View {
        ZStack {
            Color(red: 0.025, green: 0.035, blue: 0.03).ignoresSafeArea()
            if store.session == nil {
                invitationEntry
            } else {
                catalog
            }
        }
        .environment(\.layoutDirection, isArabic ? .rightToLeft : .leftToRight)
        .onAppear { store.load() }
        .sheet(isPresented: $showAdmin) {
            StoreAdminView(isArabic: isArabic, ownerToken: store.session?.isOwner == true ? (store.session?.token ?? "") : "") { store.load() }
        }
        .sheet(item: $selectedApp) { app in
            StoreAppDetailView(app: app, isArabic: isArabic, accent: accent) {
                Task {
                    do { try await store.download(app) }
                    catch { store.errorMessage = error.localizedDescription }
                }
            }
        }
        .sheet(isPresented: Binding(
            get: { store.downloadedFileURL != nil },
            set: { if !$0 { store.downloadedFileURL = nil } }
        )) {
            NavigationStack {
                VStack(spacing: 18) {
                    Image(systemName: "checkmark.circle.fill").font(.system(size: 42)).foregroundStyle(accent)
                    Text(isArabic ? "تم تجهيز ملف IPA" : "IPA ready").font(.headline).foregroundStyle(.white)
                    if let fileURL = store.downloadedFileURL {
                        ShareLink(item: fileURL) {
                            Label(isArabic ? "مشاركة / حفظ الملف" : "Share / Save file", systemImage: "square.and.arrow.up")
                                .font(.system(size: 14, weight: .bold)).foregroundStyle(.black)
                                .frame(maxWidth: .infinity).padding(14).background(accent)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    Text(isArabic ? "التثبيت يحتاج إلى توقيع وطريقة توزيع متوافقة مع iOS." : "Installation requires compatible iOS signing and distribution.")
                        .font(.system(size: 11)).foregroundStyle(.gray).multilineTextAlignment(.center)
                }
                .padding(22).background(Color.black.ignoresSafeArea())
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(isArabic ? "إغلاق" : "Close") { store.downloadedFileURL = nil }
                    }
                }
            }
            .preferredColorScheme(.dark)
        }
    }

    private var invitationEntry: some View {
        ScrollView {
            VStack(spacing: 18) {
                Spacer(minLength: 35)
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 48)).foregroundStyle(accent)
                    .frame(width: 100, height: 100)
                    .background(accent.opacity(0.10))
                    .clipShape(RoundedRectangle(cornerRadius: 26))
                Text("ALMASIH STORE")
                    .font(.system(size: 19, weight: .black)).tracking(2).foregroundStyle(accent)
                Text(isArabic ? "متجر خاص بالمشتركين" : "PRIVATE MEMBERS STORE")
                    .font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                    .accessibilityIdentifier("store_membership_title")
                Text(isArabic ? "أدخل رمز الدعوة لتفعيل عضويتك لمدة 30 يوماً." : "Enter your invitation code to activate a 30-day membership.")
                    .font(.system(size: 12)).foregroundStyle(.gray).multilineTextAlignment(.center)
                TextField("ALM-XXXXXXXXXXXXXXXXXXXXXXXX", text: $invitationCode)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .font(.system(size: 15, weight: .semibold, design: .monospaced))
                    .multilineTextAlignment(.center)
                    .padding(15)
                    .background(Color.white.opacity(0.07))
                    .clipShape(RoundedRectangle(cornerRadius: 13))
                    .accessibilityIdentifier("store_invitation_code")
                Button {
                    redeem()
                } label: {
                    HStack {
                        if redeeming { ProgressView().tint(.black) }
                        Text(isArabic ? "تفعيل العضوية" : "ACTIVATE MEMBERSHIP")
                    }
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundStyle(.black).frame(maxWidth: .infinity).padding(15)
                    .background(accent).clipShape(RoundedRectangle(cornerRadius: 13))
                }
                .disabled(redeeming || invitationCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .accessibilityIdentifier("store_invitation_activate")
                if let redeemError {
                    Text(redeemError).font(.system(size: 11)).foregroundStyle(.orange)
                }
                Button { showOwnerEntry.toggle(); ownerError = nil } label: {
                    Label(isArabic ? "دخول المطوّر" : "DEVELOPER ACCESS", systemImage: "crown.fill")
                        .font(.system(size: 12, weight: .bold)).foregroundStyle(accent)
                        .frame(maxWidth: .infinity).padding(13).background(accent.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                if showOwnerEntry {
                    SecureField(isArabic ? "مفتاح المالك" : "Owner key", text: $ownerKey)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                        .padding(13).background(Color.white.opacity(0.07))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    Button { activateOwner() } label: {
                        HStack {
                            if ownerActivating { ProgressView().tint(.black) }
                            Text(isArabic ? "تفعيل دخول المطوّر" : "ACTIVATE OWNER ACCESS")
                        }
                        .font(.system(size: 12, weight: .heavy)).foregroundStyle(.black)
                        .frame(maxWidth: .infinity).padding(13).background(accent)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }.disabled(ownerActivating || ownerKey.count < 32)
                    if let ownerError { Text(ownerError).font(.system(size: 11)).foregroundStyle(.orange) }
                }
                Spacer(minLength: 35)
            }
            .padding(22)
        }
    }

    private var catalog: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 12) {
                    Text("☦︎").font(.system(size: 31, weight: .bold)).foregroundStyle(accent)
                        .frame(width: 50, height: 50).background(accent.opacity(0.13))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    VStack(alignment: .leading, spacing: 4) {
                        Text("ALMASIH STORE").font(.system(size: 15, weight: .heavy)).tracking(1.4).foregroundStyle(accent)
                        Text(isArabic ? "متجر تطبيقات المطور" : "Developer App Store")
                            .font(.system(size: 11, weight: .semibold)).foregroundStyle(.white)
                            .accessibilityIdentifier("store_home_title")
                    }
                    Spacer()
                    if store.session?.isOwner == true {
                        Button { showAdmin = true } label: {
                            Image(systemName: "lock.shield").font(.system(size: 18, weight: .semibold)).foregroundStyle(accent)
                                .frame(width: 42, height: 42).background(Color.white.opacity(0.06))
                                .clipShape(RoundedRectangle(cornerRadius: 13))
                        }
                    }
                    Button { store.signOut() } label: {
                        Image(systemName: "rectangle.portrait.and.arrow.right").foregroundStyle(.gray)
                            .frame(width: 36, height: 40)
                    }
                    .accessibilityLabel(isArabic ? "تسجيل الخروج" : "Sign out")
                }

                if let expiry = store.session?.expiresAt, store.session?.isOwner != true {
                    Text(isArabic ? "تنتهي العضوية: \(Date(timeIntervalSince1970: expiry / 1000).formatted(date: .numeric, time: .omitted))" :
                        "Membership expires: \(Date(timeIntervalSince1970: expiry / 1000).formatted(date: .numeric, time: .omitted))")
                        .font(.system(size: 10)).foregroundStyle(accent)
                } else if store.session?.isOwner == true {
                    Text(isArabic ? "دخول المطوّر • صلاحية المالك" : "Developer access • Owner")
                        .font(.system(size: 10, weight: .bold)).foregroundStyle(accent)
                }

                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass").foregroundStyle(accent)
                    TextField(isArabic ? "ابحث عن تطبيق أو لعبة..." : "Search apps or games...", text: $searchText)
                        .foregroundStyle(.white).tint(accent).autocorrectionDisabled()
                        .accessibilityIdentifier("store_search_field")
                }
                .padding(14).background(Color.white.opacity(0.06)).clipShape(RoundedRectangle(cornerRadius: 14))

                HStack(spacing: 9) {
                    categoryButton("all", isArabic ? "الكل" : "All")
                    categoryButton("app", isArabic ? "تطبيقات" : "Apps")
                    categoryButton("games", isArabic ? "ألعاب" : "Games")
                }

                HStack {
                    Text(isArabic ? "التطبيقات المنشورة" : "PUBLISHED APPS")
                        .font(.system(size: 12, weight: .heavy)).tracking(1).foregroundStyle(.white)
                    Spacer()
                    Text("\(visibleApps.count)").font(.system(size: 12, weight: .bold)).foregroundStyle(accent)
                    Button { store.load() } label: { Image(systemName: "arrow.clockwise").foregroundStyle(accent) }
                }

                if store.isLoading {
                    ProgressView(isArabic ? "جارٍ تحميل المتجر..." : "Loading store...")
                        .tint(accent).frame(maxWidth: .infinity).padding(30)
                } else if visibleApps.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "square.grid.2x2").font(.system(size: 34)).foregroundStyle(accent)
                        Text(isArabic ? "المتجر فارغ حالياً" : "The store is empty")
                            .font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                        Text(isArabic ? "ستظهر هنا التطبيقات والألعاب التي تنشرها." : "Apps and games you publish will appear here.")
                            .font(.system(size: 11)).foregroundStyle(.gray).multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity).padding(28)
                    .background(Color.white.opacity(0.045)).clipShape(RoundedRectangle(cornerRadius: 18))
                } else {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ForEach(visibleApps) { app in
                            Button { selectedApp = app } label: {
                                VStack(alignment: .leading, spacing: 9) {
                                    AsyncImage(url: URL(string: app.iconURL)) { image in
                                        image.resizable().scaledToFill()
                                    } placeholder: {
                                        RoundedRectangle(cornerRadius: 14).fill(accent.opacity(0.14))
                                            .overlay(Image(systemName: app.category == "game" ? "gamecontroller.fill" : "app.fill")
                                                .font(.system(size: 30)).foregroundStyle(accent))
                                    }
                                    .frame(width: 58, height: 58).clipShape(RoundedRectangle(cornerRadius: 14))
                                    Text(app.name).font(.system(size: 13, weight: .bold)).foregroundStyle(.white).lineLimit(1)
                                    Text("\(app.version) • \(app.category == "game" ? (isArabic ? "لعبة" : "Game") : (isArabic ? "تطبيق" : "App"))")
                                        .font(.system(size: 10)).foregroundStyle(.gray)
                                    Text(isArabic ? "التفاصيل" : "DETAILS").font(.system(size: 9, weight: .heavy)).foregroundStyle(accent)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading).padding(13)
                                .background(Color.white.opacity(0.05))
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.07)))
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                if let error = store.errorMessage { Text(error).font(.system(size: 11)).foregroundStyle(.orange) }
                Text("☦︎  ALMASIH STORE").font(.system(size: 10, weight: .bold)).tracking(1.5)
                    .foregroundStyle(accent.opacity(0.8)).frame(maxWidth: .infinity).padding(.top, 8)
            }
            .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 25)
        }
    }

    private func activateOwner() {
        ownerActivating = true
        ownerError = nil
        Task {
            do {
                try await store.activateOwner(ownerKey: ownerKey)
                ownerKey = ""
                showOwnerEntry = false
            } catch { ownerError = error.localizedDescription }
            ownerActivating = false
        }
    }

    private func redeem() {
        redeeming = true
        redeemError = nil
        Task {
            do {
                try await store.redeem(invitationCode: invitationCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased())
                invitationCode = ""
            } catch {
                redeemError = error.localizedDescription
            }
            redeeming = false
        }
    }

    private func categoryButton(_ id: String, _ title: String) -> some View {
        Button { selectedCategory = id } label: {
            Text(title).font(.system(size: 11, weight: .bold))
                .foregroundStyle(selectedCategory == id ? .black : .white)
                .padding(.horizontal, 15).padding(.vertical, 10)
                .background(selectedCategory == id ? accent : Color.white.opacity(0.07))
                .clipShape(RoundedRectangle(cornerRadius: 11))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("store_category_\(id)")
    }
}

private struct StoreAppDetailView: View {
    let app: StoreApp
    let isArabic: Bool
    let accent: Color
    let onDownload: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.025, green: 0.035, blue: 0.03).ignoresSafeArea()
                VStack(spacing: 15) {
                    AsyncImage(url: URL(string: app.iconURL)) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        Image(systemName: app.category == "game" ? "gamecontroller.fill" : "app.fill")
                            .font(.system(size: 48)).foregroundStyle(accent)
                    }
                    .frame(width: 92, height: 92).clipShape(RoundedRectangle(cornerRadius: 22))
                    Text(app.name).font(.system(size: 21, weight: .heavy)).foregroundStyle(.white)
                    Text("\(app.version) • \(app.category)").font(.system(size: 12)).foregroundStyle(accent)
                    Text(app.description).font(.system(size: 13)).foregroundStyle(.gray).multilineTextAlignment(.center)
                    Button(action: onDownload) {
                        Label(isArabic ? "تنزيل ملف IPA" : "Download IPA", systemImage: "arrow.down.circle.fill")
                            .font(.system(size: 14, weight: .bold)).foregroundStyle(.black)
                            .frame(maxWidth: .infinity).padding(15).background(accent)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    Text(isArabic ? "التنزيل محمي بعضوية فعالة. التثبيت يتطلب توقيعاً وتوزيعاً متوافقاً مع iOS." :
                        "Download requires active membership. Installation requires compatible iOS signing and distribution.")
                        .font(.system(size: 10)).foregroundStyle(.gray).multilineTextAlignment(.center)
                    Spacer()
                }
                .padding(22)
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(isArabic ? "إغلاق" : "Close") { dismiss() }.foregroundStyle(accent)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
