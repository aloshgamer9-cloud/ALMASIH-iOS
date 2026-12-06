import SwiftUI
import UIKit

private struct CatalogApp: Identifiable {
    let id: String
    let name: String
    let scheme: String
    let symbol: String
}

struct AppCenterView: View {
    let isArabic: Bool

    @Environment(\.scenePhase) private var scenePhase
    @State private var availableApps: [CatalogApp] = []
    @State private var showingInfo = false
    @State private var selectedAppName = ""

    private let gold = Color(red: 0.83, green: 0.66, blue: 0.30)
    private let backgroundColor = Color(red: 0.035, green: 0.035, blue: 0.04)

    private let catalog: [CatalogApp] = [
        CatalogApp(id: "youtube", name: "YouTube", scheme: "youtube://", symbol: "play.rectangle.fill"),
        CatalogApp(id: "instagram", name: "Instagram", scheme: "instagram://", symbol: "camera.fill"),
        CatalogApp(id: "tiktok", name: "TikTok", scheme: "tiktok://", symbol: "music.note"),
        CatalogApp(id: "whatsapp", name: "WhatsApp", scheme: "whatsapp://", symbol: "message.fill"),
        CatalogApp(id: "telegram", name: "Telegram", scheme: "tg://", symbol: "paperplane.fill"),
        CatalogApp(id: "snapchat", name: "Snapchat", scheme: "snapchat://", symbol: "camera"),
        CatalogApp(id: "facebook", name: "Facebook", scheme: "fb://", symbol: "person.2.fill"),
        CatalogApp(id: "x", name: "X", scheme: "twitter://", symbol: "xmark"),
        CatalogApp(id: "spotify", name: "Spotify", scheme: "spotify://", symbol: "music.note.list"),
        CatalogApp(id: "maps", name: "Google Maps", scheme: "comgooglemaps://", symbol: "map.fill")
    ]

    var body: some View {
        ZStack {
            backgroundColor.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 20) {
                    header
                    overview
                    applicationsSection
                    managementCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)
                .padding(.bottom, 30)
            }
        }
        .onAppear {
            refreshApps()
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                refreshApps()
            }
        }
        .alert(
            isArabic ? "إدارة التطبيقات" : "App Management",
            isPresented: $showingInfo
        ) {
            Button(isArabic ? "حسناً" : "OK", role: .cancel) { }
        } message: {
            Text(isArabic
                 ? "افتح إعدادات iPhone ثم عام ثم مساحة تخزين iPhone لإدارة التطبيقات. لا يسمح iOS للتطبيقات العادية بحذف تطبيقات أخرى أو تصفير بياناتها."
                 : "Open iPhone Settings, then General, then iPhone Storage to manage apps. iOS does not allow regular apps to delete other apps or reset their data.")
        }
        .alert(
            isArabic ? "التطبيق غير متاح" : "App Not Available",
            isPresented: Binding(
                get: { !selectedAppName.isEmpty },
                set: { if !$0 { selectedAppName = "" } }
            )
        ) {
            Button(isArabic ? "حسناً" : "OK", role: .cancel) {
                selectedAppName = ""
            }
        } message: {
            Text(isArabic
                 ? "لم يتم العثور على \(selectedAppName) أو لا يمكن فتحه حالياً."
                 : "\(selectedAppName) is not installed or cannot be opened.")
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 7) {
                Text("ALMASIH")
                    .font(.system(size: 13, weight: .bold))
                    .tracking(4)
                    .foregroundColor(gold)

                Text(isArabic ? "مركز التطبيقات" : "APP CENTER")
                    .font(.system(size: 27, weight: .heavy))
                    .foregroundColor(.white)

                Text(isArabic
                     ? "التطبيقات المدعومة على جهازك"
                     : "Supported apps on your device")
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
            }

            Spacer()

            Button {
                refreshApps()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 19, weight: .bold))
                    .foregroundColor(gold)
                    .frame(width: 46, height: 46)
                    .background(Color.white.opacity(0.07))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .accessibilityLabel(isArabic ? "تحديث القائمة" : "Refresh list")
        }
    }

    private var overview: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text(isArabic ? "التطبيقات المتاحة" : "AVAILABLE APPS")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.gray)

                Text("\(availableApps.count)")
                    .font(.system(size: 32, weight: .heavy))
                    .foregroundColor(.white)
            }

            Spacer()

            Image(systemName: "square.grid.2x2.fill")
                .font(.system(size: 30))
                .foregroundColor(gold)
                .padding(17)
                .background(gold.opacity(0.13))
                .clipShape(RoundedRectangle(cornerRadius: 17))
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.13, green: 0.12, blue: 0.10),
                    Color(red: 0.075, green: 0.075, blue: 0.08)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(gold.opacity(0.25), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var applicationsSection: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                Text(isArabic ? "التطبيقات الموجودة" : "AVAILABLE APPLICATIONS")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)

                Spacer()

                Text(isArabic ? "تلقائي" : "AUTO")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(gold)
            }

            if availableApps.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "app.dashed")
                        .font(.system(size: 38))
                        .foregroundColor(gold)

                    Text(isArabic
                         ? "لم يتم العثور على تطبيقات مدعومة"
                         : "No supported apps found")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)

                    Text(isArabic
                         ? "اضغط تحديث لإعادة فحص القائمة."
                         : "Tap refresh to check again.")
                        .font(.system(size: 12))
                        .foregroundColor(.gray)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 35)
                .background(Color.white.opacity(0.04))
                .clipShape(RoundedRectangle(cornerRadius: 18))
            } else {
                ForEach(availableApps) { app in
                    appRow(app)
                }
            }
        }
    }

    private func appRow(_ app: CatalogApp) -> some View {
        HStack(spacing: 13) {
            Image(systemName: app.symbol)
                .font(.system(size: 23))
                .foregroundColor(gold)
                .frame(width: 48, height: 48)
                .background(gold.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 13))

            VStack(alignment: .leading, spacing: 5) {
                Text(app.name)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)

                Text(isArabic ? "متاح على الجهاز" : "Available on device")
                    .font(.system(size: 10))
                    .foregroundColor(.green)
            }

            Spacer()

            Button {
                openApp(app)
            } label: {
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.black)
                    .frame(width: 38, height: 38)
                    .background(gold)
                    .clipShape(RoundedRectangle(cornerRadius: 11))
            }
            .accessibilityLabel(
                isArabic ? "فتح \(app.name)" : "Open \(app.name)"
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

    private var managementCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(
                isArabic ? "إدارة مساحة التطبيقات" : "APP STORAGE MANAGEMENT",
                systemImage: "internaldrive"
            )
            .font(.system(size: 13, weight: .bold))
            .foregroundColor(gold)

            Text(isArabic
                 ? "للحذف أو إدارة بيانات التطبيقات، انتقل إلى إعدادات iPhone ثم عام ثم مساحة تخزين iPhone."
                 : "To delete apps or manage their data, open iPhone Settings, General, then iPhone Storage.")
                .font(.system(size: 12))
                .foregroundColor(.gray)

            Button {
                showingInfo = true
            } label: {
                Text(isArabic ? "عرض التعليمات" : "View instructions")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(gold)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.white.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 17))
    }

    private func refreshApps() {
        availableApps = catalog.filter { app in
            guard let url = URL(string: app.scheme) else {
                return false
            }
            return UIApplication.shared.canOpenURL(url)
        }
    }

    private func openApp(_ app: CatalogApp) {
        guard let url = URL(string: app.scheme) else {
            selectedAppName = app.name
            return
        }

        UIApplication.shared.open(url) { success in
            if !success {
                DispatchQueue.main.async {
                    selectedAppName = app.name
                }
            }
        }
    }
}