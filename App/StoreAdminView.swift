import SwiftUI
import UniformTypeIdentifiers
import PhotosUI
import UIKit

struct StoreAdminView: View {
    let isArabic: Bool
    let ownerToken: String
    let onPublished: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var token: String

    init(isArabic: Bool, ownerToken: String, onPublished: @escaping () -> Void) {
        self.isArabic = isArabic
        self.ownerToken = ownerToken
        self.onPublished = onPublished
        _token = State(initialValue: ownerToken)
    }
    @State private var appName = ""
    @State private var appDescription = ""
    @State private var version = "1.0.0"
    @State private var category = "app"
    @State private var ipaURL: URL?
    @State private var iconData: Data?
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var showIPAImporter = false
    @State private var isUploading = false
    @State private var inviteCount = 1
    @State private var generatedInvites: [String] = []
    @State private var members: [StoreMember] = []
    @State private var statusMessage: String?
    @State private var isWorking = false

    private let accent = Color(red: 0.12, green: 0.88, blue: 0.42)
    private let endpoint = URL(string: "https://almasih-ios.aloshgamer9.workers.dev/store/admin/apps")!

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.025, green: 0.035, blue: 0.03).ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 15) {
                        Label(isArabic ? "لوحة المطور الخاصة" : "PRIVATE DEVELOPER PANEL", systemImage: "lock.shield")
                            .font(.system(size: 13, weight: .heavy)).foregroundStyle(accent)

                        Label(isArabic ? "تم التحقق من صلاحية المالك" : "Owner access verified", systemImage: "checkmark.seal.fill")
                            .font(.system(size: 11, weight: .semibold)).foregroundStyle(accent)

                        sectionTitle(isArabic ? "رموز الدعوة" : "INVITATION CODES")
                        Text(isArabic ? "كل رمز صالح للاستخدام مرة واحدة، ويمنح 30 يوماً من العضوية." :
                            "Each code can be used once and grants 30 days of membership.")
                            .font(.system(size: 11)).foregroundStyle(.gray)
                        Stepper("\(isArabic ? "عدد الرموز" : "Codes to create"): \(inviteCount)", value: $inviteCount, in: 1...20)
                            .foregroundStyle(.white)
                        actionButton(isArabic ? "إنشاء رموز الدعوة" : "CREATE INVITATION CODES") {
                            Task {
                                isWorking = true
                                do { generatedInvites = try await StoreAdminAPI.createInvites(count: inviteCount, token: token); statusMessage = nil }
                                catch { statusMessage = error.localizedDescription }
                                isWorking = false
                            }
                        }
                        if !generatedInvites.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(isArabic ? "احفظ الرموز الآن، لن تظهر مرة أخرى:" : "Save these codes now; they will not be shown again:")
                                    .font(.system(size: 11, weight: .bold)).foregroundStyle(accent)
                                ForEach(generatedInvites, id: \.self) { code in
                                    HStack {
                                        Text(code).font(.system(size: 12, weight: .semibold, design: .monospaced)).foregroundStyle(.white)
                                        Spacer()
                                        Button { UIPasteboard.general.string = code } label: {
                                            Image(systemName: "doc.on.doc").foregroundStyle(accent)
                                        }
                                    }
                                    .padding(9).background(Color.white.opacity(0.06)).clipShape(RoundedRectangle(cornerRadius: 9))
                                }
                            }
                        }

                        HStack {
                            sectionTitle(isArabic ? "إدارة العضويات" : "MEMBERSHIPS")
                            Spacer()
                            Button(isArabic ? "تحديث" : "Refresh") {
                                Task { await refreshMembers() }
                            }.font(.system(size: 11, weight: .bold)).foregroundStyle(accent)
                        }
                        ForEach(members) { member in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(String(member.id.prefix(8))).font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundStyle(.white)
                                Text(isArabic ? "ينتهي: \(dateText(member.expiresAt))" : "Expires: \(dateText(member.expiresAt))")
                                    .font(.system(size: 10)).foregroundStyle(.gray)
                                if member.revokedAt == nil && member.expiresAt > Date().timeIntervalSince1970 * 1000 {
                                    Button(isArabic ? "إيقاف العضوية" : "Revoke membership") {
                                        Task {
                                            do {
                                                try await StoreAdminAPI.revoke(memberId: member.id, token: token)
                                                await refreshMembers()
                                            } catch { statusMessage = error.localizedDescription }
                                        }
                                    }.font(.system(size: 10, weight: .bold)).foregroundStyle(.orange)
                                } else {
                                    Text(isArabic ? "منتهية أو موقوفة" : "Expired or revoked")
                                        .font(.system(size: 10)).foregroundStyle(.orange)
                                }
                            }
                            .padding(11).frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.white.opacity(0.05)).clipShape(RoundedRectangle(cornerRadius: 11))
                        }

                        Divider().overlay(Color.white.opacity(0.12))
                        sectionTitle(isArabic ? "نشر تطبيق أو لعبة" : "PUBLISH AN APP OR GAME")
                        TextField(isArabic ? "اسم التطبيق أو اللعبة" : "App or game name", text: $appName).textFieldStyle(.roundedBorder)
                        TextField(isArabic ? "رقم الإصدار" : "Version", text: $version).textFieldStyle(.roundedBorder)
                        TextField(isArabic ? "وصف التطبيق" : "Description", text: $appDescription, axis: .vertical)
                            .lineLimit(3...6).textFieldStyle(.roundedBorder)
                        Picker(isArabic ? "التصنيف" : "Category", selection: $category) {
                            Text(isArabic ? "تطبيق" : "App").tag("app")
                            Text(isArabic ? "لعبة" : "Game").tag("game")
                        }.pickerStyle(.segmented)

                        Button { showIPAImporter = true } label: {
                            Label(ipaURL?.lastPathComponent ?? (isArabic ? "اختيار ملف IPA" : "Choose IPA file"), systemImage: "doc.zipper")
                                .frame(maxWidth: .infinity)
                        }.buttonStyle(.bordered).tint(accent)

                        PhotosPicker(selection: $selectedPhoto, matching: .images) {
                            Label(isArabic ? "اختيار أيقونة التطبيق" : "Choose app icon", systemImage: "app")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered).tint(accent)
                        .onChange(of: selectedPhoto) { item in
                            Task { iconData = try? await item?.loadTransferable(type: Data.self) }
                        }

                        if let iconData, let image = UIImage(data: iconData) {
                            Image(uiImage: image).resizable().scaledToFit()
                                .frame(width: 76, height: 76).clipShape(RoundedRectangle(cornerRadius: 15))
                        }

                        actionButton(isArabic ? "رفع ونشر التطبيق" : "UPLOAD & PUBLISH") { publish() }
                            .disabled(isUploading || ipaURL == nil || iconData == nil || appName.isEmpty || token.isEmpty)

                        if let statusMessage {
                            Text(statusMessage).font(.system(size: 11)).foregroundStyle(.orange)
                        }
                        Text(isArabic ? "لا تضع رمز الإدارة داخل التطبيق أو تشاركه." : "Never embed or share the admin token.")
                            .font(.system(size: 10)).foregroundStyle(.gray)
                    }
                    .padding(18)
                }
            }
            .navigationTitle(isArabic ? "لوحة المطور" : "Developer Panel")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(isArabic ? "إغلاق" : "Close") { dismiss() }.foregroundStyle(accent)
                }
            }
            .fileImporter(isPresented: $showIPAImporter, allowedContentTypes: [.data], allowsMultipleSelection: false) { result in
                switch result {
                case .success(let urls):
                    guard let url = urls.first, url.pathExtension.lowercased() == "ipa" else {
                        statusMessage = isArabic ? "اختر ملف IPA صحيحاً." : "Choose a valid IPA file."
                        return
                    }
                    ipaURL = url
                case .failure(let error): statusMessage = error.localizedDescription
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func sectionTitle(_ value: String) -> some View {
        Text(value).font(.system(size: 12, weight: .heavy)).tracking(1).foregroundStyle(accent)
    }

    private func actionButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                if isWorking || isUploading { ProgressView().tint(.black) }
                Text(title)
            }
            .font(.system(size: 13, weight: .bold)).foregroundStyle(.black)
            .frame(maxWidth: .infinity).padding(14).background(accent)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .disabled(isWorking || token.isEmpty)
    }

    private func dateText(_ milliseconds: Double) -> String {
        Date(timeIntervalSince1970: milliseconds / 1000).formatted(date: .numeric, time: .omitted)
    }

    private func refreshMembers() async {
        guard !token.isEmpty else { return }
        do { members = try await StoreAdminAPI.members(token: token) }
        catch { statusMessage = error.localizedDescription }
    }

    private func publish() {
        guard let ipaURL, let iconData else { return }
        isUploading = true
        statusMessage = nil
        Task {
            let granted = ipaURL.startAccessingSecurityScopedResource()
            defer { if granted { ipaURL.stopAccessingSecurityScopedResource() } }
            do {
                let ipa = try Data(contentsOf: ipaURL)
                let iconPNG = UIImage(data: iconData)?.pngData() ?? iconData
                let boundary = "ALMASIH-\(UUID().uuidString)"
                var body = Data()
                func append(_ value: String) { body.append(value.data(using: .utf8)!) }
                func field(_ name: String, _ value: String) {
                    append("--\(boundary)\r\n")
                    append("Content-Disposition: form-data; name=\"\(name)\"\r\n\r\n")
                    append("\(value)\r\n")
                }
                func file(_ name: String, _ filename: String, _ mime: String, _ data: Data) {
                    append("--\(boundary)\r\n")
                    append("Content-Disposition: form-data; name=\"\(name)\"; filename=\"\(filename)\"\r\n")
                    append("Content-Type: \(mime)\r\n\r\n")
                    body.append(data)
                    append("\r\n")
                }
                field("name", appName)
                field("description", appDescription)
                field("version", version)
                field("category", category)
                file("ipa", ipaURL.lastPathComponent, "application/octet-stream", ipa)
                file("icon", "icon.png", "image/png", iconPNG)
                append("--\(boundary)--\r\n")
                var request = URLRequest(url: endpoint)
                request.httpMethod = "POST"
                request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
                request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
                request.httpBody = body
                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                    throw NSError(domain: "ALMASIHStore", code: (response as? HTTPURLResponse)?.statusCode ?? -1,
                                  userInfo: [NSLocalizedDescriptionKey: String(data: data, encoding: .utf8) ?? "Upload failed."])
                }
                await MainActor.run {
                    isUploading = false
                    statusMessage = isArabic ? "تم رفع التطبيق ونشره." : "App uploaded and published."
                    onPublished()
                }
            } catch {
                await MainActor.run { isUploading = false; statusMessage = error.localizedDescription }
            }
        }
    }
}
