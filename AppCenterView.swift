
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

    private let gold = Color(red: 0.83, green: 0.66, blue: 0.30)
    private let backgroundColor = Color(red: 0.035, green: 0.035, blue: 0.04)

    private var apps: [ManagedApp] {
        guard let data = savedApps.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([ManagedApp].self, from: data) else {
            return []
        }
        return decoded
    }

    private var filteredApps: [ManagedApp] {
        if searchText.trimmingCharacters(in: .whitespaces).isEmpty {
            return apps
        }

        return apps.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.note.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        ZStack {
            backgroundColor.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 22) {
                    header
                    overviewCard
                    searchBar
                    applicationsSection
                    limitationsCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)
                .padding(.bottom, 35)
            }
        }
        .sheet(isPresented: $showingAdd) {
            AddManagedAppView(isArabic: isArabic) { name, scheme, note in
                addApp(name: name, scheme: scheme, note: note)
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
            isArabic ? "إدارة التطبيقات" : "App Management",
            isPresented: $showingInfo
        ) {
            Button(isArabic ? "حسناً" : "OK", role: .cancel) { }
        } message: {
            Text(isArabic
                 ? "هذا المركز يحفظ التطبيقات التي تضيفها بنفسك. نظام iOS لا يسمح للتطبيقات العادية بعرض جميع التطبيقات المثبتة أو حذفها أو تصفير بياناتها مباشرة. لإدارة التطبيقات انتقل إلى الإعدادات ثم عام ثم مساحة تخزين iPhone."
                 : "This center stores apps you add manually. Regular iOS apps cannot list every installed app, delete other apps, or reset their data directly. To manage apps, open Settings, General, then iPhone Storage.")
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text("ALMASIH")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .tracking(4)
                    .foregroundColor(gold)

                Text(isArabic ? "مركز التطبيقات" : "APP CENTER")
                    .font(.system(size: 27, weight: .heavy))
                    .foregroundColor(.white)

                Text(isArabic
                     ? "إدارة التطبيقات في مكان واحد"
                     : "Your applications in one place")
                    .font(.system(size: 13))
                    .foregroundColor(.gray)
            }

            Spacer()

            Button {
                showingInfo = true
            } label: {
                Image(systemName: "info.circle")
                    .font(.system(size: 22))
                    .foregroundColor(gold)
                    .frame(width: 48, height: 48)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 15))
            }
        }
    }

    private var overviewCard: some View {
        HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 17)
                    .fill(gold.opacity(0.15))
                    .frame(width: 58, height: 58)

                Image(systemName: "square.grid.2x2.fill")
                    .font(.system(size: 25))
                    .foregroundColor(gold)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(isArabic ? "تطبيقاتك المحفوظة" : "SAVED APPLICATIONS")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.gray)

                Text("\(apps.count)")
                    .font(.system(size: 27, weight: .heavy))
                    .foregroundColor(.white)
            }

            Spacer()

            Button {
                showingAdd = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 19, weight: .bold))
                    .foregroundColor(.black)
                    .frame(width: 48, height: 48)
                    .background(gold)
                    .clipShape(RoundedRectangle(cornerRadius: 15))
            }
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
            RoundedRectangle(cornerRadius: 22)
                .stroke(gold.opacity(0.25), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(gold)

            TextField(
                isArabic ? "ابحث عن تطبيق..." : "Search applications...",
                text: $searchText
            )
            .foregroundColor(.white)
            .tint(gold)
        }
        .padding(15)
        .background(Color.white.opacity(0.055))
        .clipShape(RoundedRectangle(cornerRadius: 15))
    }

    private var applicationsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(isArabic ? "قائمة التطبيقات" : "APPLICATIONS")
                    .font(.system(size: 14, weight: .bold))
                    .tracking(1)
                    .foregroundColor(.white)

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
                .foregroundColor(gold.opacity(0.8))

            Text(isArabic ? "لا توجد تطبيقات محفوظة" : "No saved applications")
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.white)

            Text(isArabic
                 ? "أضف تطبيقاتك إلى هذه القائمة للرجوع إليها بسهولة."
                 : "Add applications here for quick access.")
                .font(.system(size: 12))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)

            Button {
                showingAdd = true
            } label: {
                Label(
                    isArabic ? "إضافة تطبيق" : "Add Application",
                    systemImage: "plus"
                )
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.black)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(gold)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .background(Color.white.opacity(0.035))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func appCard(_ app: ManagedApp) -> some View {
        HStack(spacing: 13) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(gold.opacity(0.13))
                    .frame(width: 52, height: 52)

                Image(systemName: "app.fill")
                    .font(.system(size: 23))
                    .foregroundColor(gold)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(app.name)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)

                Text(app.note.isEmpty
                     ? (isArabic ? "تطبيق محفوظ" : "Saved application")
                     : app.note)
                    .font(.system(size: 11))
                    .foregroundColor(.gray)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            Button {
                openApp(app)
            } label: {
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(gold)
                    .frame(width: 36, height: 36)
                    .background(gold.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .accessibilityLabel(isArabic ? "فتح التطبيق" : "Open app")

            Button(role: .destructive) {
                removeApp(app)
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 14))
                    .foregroundColor(.red.opacity(0.85))
                    .frame(width: 36, height: 36)
                    .background(Color.red.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .accessibilityLabel(isArabic ? "إزالة من القائمة" : "Remove from list")
        }
        .padding(13)
        .background(Color.white.opacity(0.045))
        .overlay(
            RoundedRectangle(cornerRadius: 17)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 17))
    }

    private var limitationsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "iphone")
                    .foregroundColor(gold)

                Text(isArabic ? "إدارة الجهاز" : "DEVICE MANAGEMENT")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
            }

            Text(isArabic
                 ? "لحذف تطبيق أو إعادة ضبط بياناته، استخدم إعدادات iPhone."
                 : "Use iPhone Settings to delete an app or manage its data.")
                .font(.system(size: 12))
                .foregroundColor(.gray)

            Button {
                showingInfo = true
            } label: {
                HStack {
                    Text(isArabic ? "عرض التفاصيل والقيود" : "View details and limitations")
                    Spacer()
                    Image(systemName: "chevron.right")
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(gold)
                .padding(.top, 3)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.035))
        .clipShape(RoundedRectangle(cornerRadius: 17))
    }

    private func addApp(name: String, scheme: String, note: String) {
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

    private func openApp(_ app: ManagedApp) {
        let value = app.scheme.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !value.isEmpty else {
            openErrorMessage = isArabic
                ? "لم تتم إضافة رابط تشغيل لهذا التطبيق."
                : "No launch URL scheme was added for this app."
            showingOpenError = true
            return
        }

        let address = value.contains("://") ? value : "\(value)://"

        guard let url = URL(string: address) else {
            openErrorMessage = isArabic
                ? "رابط التشغيل غير صالح."
                : "The launch URL is invalid."
            showingOpenError = true
            return
        }

        UIApplication.shared.open(url) { success in
            if !success {
                openErrorMessage = isArabic
                    ? "لم يتمكن iPhone من فتح التطبيق. تحقق من رابط التشغيل."
                    : "iPhone could not open the app. Check its launch URL."
                showingOpenError = true
            }
        }
    }
}

private struct AddManagedAppView: View {
    let isArabic: Bool
    let onSave: (String, String, String) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var scheme = ""
    @State private var note = ""

    private let gold = Color(red: 0.83, green: 0.66, blue: 0.30)

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.035, green: 0.035, blue: 0.04)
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
                            isArabic ? "ملاحظة (اختياري)" : "Note (optional)",
                            text: $note
                        )
                    } header: {
                        Text(isArabic ? "بيانات التطبيق" : "APPLICATION DETAILS")
                            .foregroundColor(gold)
                    } footer: {
                        Text(isArabic
                             ? "مثال رابط التشغيل: example أو example://. يجب أن يدعم التطبيق هذا الرابط."
                             : "Example: example or example://. The app must support this URL scheme.")
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle(isArabic ? "إضافة تطبيق" : "Add Application")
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
                        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !cleanName.isEmpty else { return }

                        onSave(
                            cleanName,
                            scheme.trimmingCharacters(in: .whitespacesAndNewlines),
                            note.trimmingCharacters(in: .whitespacesAndNewlines)
                        )
                        dismiss()
                    }
                    .foregroundColor(gold)
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
