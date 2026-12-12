import SwiftUI
import UniformTypeIdentifiers
import PhotosUI
import UIKit

struct StoreAdminView: View {
    let isArabic: Bool
    let onPublished: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var token = ""
    @State private var appName = ""
    @State private var appDescription = ""
    @State private var version = "1.0.0"
    @State private var category = "app"
    @State private var ipaURL: URL?
    @State private var iconData: Data?
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var showIPAImporter = false
    @State private var isUploading = false
    @State private var statusMessage: String?

    private let accent = Color(red: 0.12, green: 0.88, blue: 0.42)
    private let endpoint = URL(string: "https://almasih-ios.aloshgamer9.workers.dev/store/admin/apps")!

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.025, green: 0.035, blue: 0.03).ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 15) {
                        Label(isArabic ? "لوحة المطور الخاصة" : "PRIVATE DEVELOPER PANEL", systemImage: "lock.shield")
                            .font(.system(size: 13, weight: .heavy))
                            .foregroundStyle(accent)

                        SecureField(isArabic ? "رمز إدارة المتجر" : "Store admin token", text: $token)
                            .textInputAutocapitalization(.never)
                            .padding(13)
                            .background(Color.white.opacity(0.06))
                            .clipShape(RoundedRectangle(cornerRadius: 12))

                        TextField(isArabic ? "اسم التطبيق أو اللعبة" : "App or game name", text: $appName)
                            .textFieldStyle(.roundedBorder)
                        TextField(isArabic ? "رقم الإصدار" : "Version", text: $version)
                            .textFieldStyle(.roundedBorder)
                        TextField(isArabic ? "وصف التطبيق" : "Description", text: $appDescription, axis: .vertical)
                            .lineLimit(3...6)
                            .textFieldStyle(.roundedBorder)

                        Picker(isArabic ? "التصنيف" : "Category", selection: $category) {
                            Text(isArabic ? "تطبيق" : "App").tag("app")
                            Text(isArabic ? "لعبة" : "Game").tag("game")
                        }
                        .pickerStyle(.segmented)

                        Button { showIPAImporter = true } label: {
                            Label(ipaURL?.lastPathComponent ?? (isArabic ? "اختيار ملف IPA" : "Choose IPA file"), systemImage: "doc.zipper")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .tint(accent)

                        PhotosPicker(selection: $selectedPhoto, matching: .images) {
                            Label(isArabic ? "اختيار أيقونة التطبيق" : "Choose app icon", systemImage: "app")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .tint(accent)
                        .onChange(of: selectedPhoto) { item in
                            Task { iconData = try? await item?.loadTransferable(type: Data.self) }
                        }

                        if let iconData, let image = UIImage(data: iconData) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 76, height: 76)
                                .clipShape(RoundedRectangle(cornerRadius: 15))
                        }

                        Button(action: publish) {
                            HStack {
                                if isUploading { ProgressView().tint(.black) }
                                Text(isArabic ? "رفع ونشر التطبيق" : "UPLOAD & PUBLISH")
                            }
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .padding(15)
                            .background(accent)
                            .clipShape(RoundedRectangle(cornerRadius: 13))
                        }
                        .disabled(isUploading || token.isEmpty || appName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || ipaURL == nil || iconData == nil)

                        if let statusMessage {
                            Text(statusMessage).font(.system(size: 11)).foregroundStyle(.orange)
                        }

                        Text(isArabic ? "لا تضع رمز الإدارة داخل التطبيق أو تشاركه. أدخله هنا عند النشر فقط." : "Do not embed or share the admin token. Enter it only when publishing.")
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
                case .failure(let error):
                    statusMessage = error.localizedDescription
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func publish() {
        guard let ipaURL, let iconData else { return }
        isUploading = true
        statusMessage = nil

        Task {
            let granted = ipaURL.startAccessingSecurityScopedResource()
            defer {
                if granted { ipaURL.stopAccessingSecurityScopedResource() }
            }

            do {
                let ipa = try Data(contentsOf: ipaURL)
                let iconPNG = UIImage(data: iconData)?.pngData() ?? iconData
                let boundary = "ALMASIH-\(UUID().uuidString)"
                var body = Data()

                func append(_ value: String) {
                    body.append(value.data(using: .utf8)!)
                }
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
                    let message = String(data: data, encoding: .utf8) ?? "Upload failed."
                    throw NSError(domain: "ALMASIHStore", code: (response as? HTTPURLResponse)?.statusCode ?? -1, userInfo: [NSLocalizedDescriptionKey: message])
                }

                await MainActor.run {
                    isUploading = false
                    statusMessage = isArabic ? "تم رفع التطبيق ونشره." : "App uploaded and published."
                    onPublished()
                }
            } catch {
                await MainActor.run {
                    isUploading = false
                    statusMessage = error.localizedDescription
                }
            }
        }
    }
}
