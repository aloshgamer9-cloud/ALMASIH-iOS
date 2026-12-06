import SwiftUI
import UIKit

struct ManagedApp: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var scheme: String
    var note: String
}

struct AppCenterView: View {
    let isArabic: Bool

    @AppStorage("almasihManagedApps") private var savedApps = "[]"
    @State private var searchText = ""
    @State private var showingAdd = false
    @State private var showingAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""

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
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return apps }
        return apps.filter {
            $0.name.localizedCaseInsensitiveContains(query) ||
            $0.note.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        ZStack {
            backgroundColor.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 20) {
                    header
                    overviewCard
                    searchBar
                    applicationsSection
                    deviceManagementCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 16)
                .padding(.bottom, 30)
            }
        }
        .sheet(isPresented: $showingAdd) {
            AddManagedAppView(isArabic: isArabic) { name, scheme, note in
                addApp(name: name, scheme: scheme, note: note)
            }
        }
        .alert(alertTitle, isPresented: $showingAlert) {
            Button(isArabic ? "حسناً" : "OK", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text("ALMASIH")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .tracking(4)
                    .foregroundColor(gold)

                Text(isArabic ? "مركز التطبيقات" : "APP CENTER")
                    .font(.system(size: 27, weight: .heavy))
                    .foregroundColor(.white)

                Text(isArabic ? "تطبيقاتك المفضلة في مكان واحد" : "Your saved apps in one place")
                    .font(.system(size: 13))
                    .foregroundColor(.gray)
            }

            Spacer()

            Button {
                showAlert(
                    title: isArabic ? "إدارة التطبيقات" : "App Management",
                    message: isArabic
                        ? "هذا المركز يحفظ التطبيقات التي تضيفها بنفسك. لا يسمح iOS للتطبيقات العادية بعرض جميع التطبيقات المثبتة أو حذف تطبيق آخر أو تصفير بياناته مباشرة. لإدارة التطبيقات افتح الإعدادات ثم عام ثم مساحة تخزين iPhone."
                        : "This center stores apps you add manually. Regular iOS apps cannot list every installed app, delete another app, or reset its data directly. To manage apps, open Settings, General, then iPhone Storage."
                )
            } label: {
                Image(systemName: "info.circle")
                    .font(.system(size: 21))
                    .foregroundColor(gold)
                    .frame(width: 46, height: 46)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isArabic ? "معلومات إدارة التطبيقات" : "App management information")
        }
    }

    private var overviewCard: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(gold.opacity(0.15))
                    .frame(width: 56, height: 56)

                Image(systemName: "square.grid.2x2.fill")
                    .font(.system(size: 24))
                    .foregroundColor(gold)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(isArabic ? "التطبيقات المحفوظة" : "SAVED APPLICATIONS")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.gray)

                Text("\(apps.count)")
                    .font(.system(size: 27, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
            }

            Spacer()

            Button {
                showingAdd = true
            } label: {
                Label(isArabic ? "إضافة" : "ADD", systemImage: "plus")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.black)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 13)
                    .background(gold)
                    .clipShape(RoundedRectangle(cornerRadius: 13))
            }
            .buttonStyle(.plain)
        }
        .padding(16)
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
            RoundedRectangle(cornerRadius: 21)
                .stroke(gold.opacity(0.25), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 21))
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
            .autocorrectionDisabled()

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.gray)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isArabic ? "مسح البحث" : "Clear search")
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.055))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var applicationsSection: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                Text(isArabic ? "قائمة التطبيقات" : "YOUR APPLICATIONS")
                    .font(.system(size: 13, weight: .bold))
                    .tracking(1)
                    .foregroundColor(.white)

                Spacer()

                Text("\(filteredApps.count)")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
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
        VStack(spacing: 12) {
            Image(systemName: searchText.isEmpty ? "square.stack.3d.up" : "magnifyingglass")
                .font(.system(size: 35))
                .foregroundColor(gold.opacity(0.85))

            Text(
                searchText.isEmpty
                ? (isArabic ? "لا توجد تطبيقات محفوظة" : "No saved applications")
                : (isArabic ? "لم يتم العثور على نتائج" : "No matching applications")
            )
            .font(.system(size: 15, weight: .bold))
            .foregroundColor(.white)

            Text(isArabic ? "أضف تطبيقاتك للوصول إليها بسرعة من هنا." : "Add apps for quick access from here.")
                .font(.system(size: 12))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)

            if searchText.isEmpty {
                Button {
                    showingAdd = true
                } label: {
                    Label(isArabic ? "إضافة تطبيق" : "Add Application", systemImage: "plus")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.black)
                        .padding(.horizontal, 17)
                        .padding(.vertical, 11)
                        .background(gold)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .padding(.horizontal, 14)
        .background(Color.white.opacity(0.035))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private func appCard(_ app: ManagedApp) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 13)
                    .fill(gold.opacity(0.13))
                    .frame(width: 49, height: 49)

                Image(systemName: "app.fill")
                    .font(.system(size: 22))
                    .foregroundColor(gold)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(app.name)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)

                Text(
                    app.note.isEmpty
                    ? (isArabic ? "تطبيق محفوظ" : "Saved application")
                    : app.note
                )
                .font(.system(size: 11))
                .foregroundColor(.gray)
                .lineLimit(1)
            }

            Spacer(minLength: 4)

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
            .accessibilityLabel(isArabic ? "فتح \(app.name)" : "Open \(app.name)")

            Button(role: .destructive) {
                removeApp(app)
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 13))
                    .foregroundColor(.red.opacity(0.9))
                    .frame(width: 35, height: 35)
                    .background(Color.red.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isArabic ? "إزالة \(app.name) من القائمة" : "Remove \(app.name) from list")
        }
        .padding(12)
        .background(Color.white.opacity(0.045))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var deviceManagementCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "iphone")
                    .foregroundColor(gold)

                Text(isArabic ? "إدارة الجهاز" : "DEVICE MANAGEMENT")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
            }

            Text(
                isArabic
                ? "لحذف تطبيق أو إدارة بياناته، استخدم إعدادات تخزين iPhone."
                : "Use iPhone Storage settings to delete apps or manage their data."
            )
            .font(.system(size: 12))
            .foregroundColor(.gray)

            Button {
                showAlert(
                    title: isArabic ? "إدارة التطبيقات" : "Manage Applications",
                    message: isArabic
                        ? "افتح الإعدادات في iPhone، ثم عام، ثم مساحة تخزين iPhone. من هناك تستطيع إدارة التطبيقات وحذفها."
                        : "Open iPhone Settings, then General, then iPhone Storage. You can manage and delete apps there."
                )
            } label: {
                HStack {
                    Text(isArabic ? "طريقة إدارة التطبيقات" : "HOW TO MANAGE APPS")
                    Spacer()
                    Image(systemName: "arrow.up.right")
                }
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(gold)
                .padding(.top, 3)
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.035))
        .clipShape(RoundedRectangle(cornerRadius: 17))
    }

    private func addApp(name: String, scheme: String, note: String) {
        let normalizedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedName.isEmpty else { return }

        var updated = apps
        updated.append(
            ManagedApp(
                name: normalizedName,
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
        do {
            let data = try JSONEncoder().encode(updated)

            guard let json = String(data: data, encoding: .utf8) else {
                showAlert(
                    title: isArabic ? "تعذّر الحفظ" : "Save Failed",
                    message: isArabic ? "تعذّر تحويل البيانات إلى نص." : "Could not encode the saved app data."
                )
                return
            }

            savedApps = json
        } catch {
            showAlert(
                title: isArabic ? "تعذّر الحفظ" : "Save Failed",
                message: error.localizedDescription
            )
        }
    }

    private func openApp(_ app: ManagedApp) {
        let value = app.scheme.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !value.isEmpty else {
            showAlert(
                title: isArabic ? "رابط التشغيل مفقود" : "Missing Launch Address",
                message: isArabic ? "أضف رابط التشغيل لهذا التطبيق أولاً." : "Add a launch URL scheme for this app first."
            )
            return
        }

        let address = value.contains("://") || value.hasPrefix("https:")
            ? value
            : "\(value)://"

        guard let url = URL(string: address), url.scheme != nil else {
            showAlert(
                title: isArabic ? "رابط غير صالح" : "Invalid Address",
                message: isArabic ? "تحقق من رابط تشغيل التطبيق." : "Please check the app launch address."
            )
            return
        }

        UIApplication.shared.open(url, options: [:]) { success in
            guard !success else { return }

            DispatchQueue.main.async {
                showAlert(
                    title: isArabic ? "تعذّر فتح التطبيق" : "Unable to Open App",
                    message: isArabic
                        ? "لم يتمكن iPhone من فتح هذا الرابط. تأكد من صحة الرابط وأن التطبيق يدعمه."
                        : "iPhone could not open this address. Check that it is correct and supported by the app."
                )
            }
        }
    }

    private func showAlert(title: String, message: String) {
        alertTitle = title
        alertMessage = message
        showingAlert = true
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
                        .textInputAutocapitalization(.words)

                        TextField(
                            isArabic ? "رابط التشغيل (اختياري)" : "Launch URL scheme (optional)",
                            text: $scheme
                        )
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)

                        TextField(
                            isArabic ? "ملاحظة (اختياري)" : "Note (optional)",
                            text: $note
                        )
                    } header: {
                        Text(isArabic ? "بيانات التطبيق" : "APPLICATION DETAILS")
                            .foregroundColor(gold)
                    } footer: {
                        Text(
                            isArabic
                            ? "مثال: instagram أو instagram://. يجب أن يدعم التطبيق رابط التشغيل الذي تدخله."
                            : "Example: instagram or instagram://. The target app must support the URL scheme you enter."
                        )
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