import Foundation
import Combine
import Security

struct StoreApp: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let description: String
    let category: String
    let version: String
    let iconURL: String
    let downloadURL: String
    let publishedAt: Double?
}

struct StoreSession: Codable {
    let token: String
    let memberId: String
    let expiresAt: Double

    var isOwner: Bool { memberId == "owner" }
    var isValid: Bool { isOwner || expiresAt > Date().timeIntervalSince1970 * 1000 }
}

private enum StoreSessionKeychain {
    private static let service = Bundle.main.bundleIdentifier ?? "com.almasih.ios"
    private static let account = "almasih-store-member-session"

    static func load() -> StoreSession? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data,
              let session = try? JSONDecoder().decode(StoreSession.self, from: data),
              session.isValid else {
            clear()
            return nil
        }
        return session
    }

    static func save(_ session: StoreSession) throws {
        let data = try JSONEncoder().encode(session)
        clear()
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw NSError(domain: "ALMASIHKeychain", code: Int(status),
                          userInfo: [NSLocalizedDescriptionKey: "Could not securely save membership."])
        }
    }

    static func clear() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}

@MainActor
final class ALMASIHStoreService: ObservableObject {
    @Published private(set) var apps: [StoreApp] = []
    @Published private(set) var session: StoreSession? = StoreSessionKeychain.load()
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?
    @Published var downloadedFileURL: URL?

    private let baseURL = URL(string: "https://almasih-ios.aloshgamer9.workers.dev")!

    func activateOwner(ownerKey: String) async throws {
        let key = ownerKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard key.count >= 32 else {
            throw NSError(domain: "ALMASIHStore", code: 400,
                          userInfo: [NSLocalizedDescriptionKey: "مفتاح المالك غير صالح."])
        }
        var request = URLRequest(url: baseURL.appendingPathComponent("store/auth/owner"))
        request.httpMethod = "POST"
        request.setValue("Bearer \\(key)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw serverError(data, response)
        }
        let ownerSession = StoreSession(token: key, memberId: "owner",
            expiresAt: Date.distantFuture.timeIntervalSince1970 * 1000)
        try StoreSessionKeychain.save(ownerSession)
        session = ownerSession
        errorMessage = nil
        load()
    }

    func redeem(invitationCode: String) async throws {
        var request = URLRequest(url: baseURL.appendingPathComponent("store/auth/redeem"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: ["code": invitationCode])
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw serverError(data, response)
        }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let newSession = try decoder.decode(StoreSession.self, from: data)
        try StoreSessionKeychain.save(newSession)
        session = newSession
        errorMessage = nil
        load()
    }

    func load() {
        guard let session, session.isValid, !isLoading else { return }
        isLoading = true
        errorMessage = nil
        Task {
            do {
                var request = URLRequest(url: baseURL.appendingPathComponent("store/apps"))
                request.setValue("Bearer \(session.token)", forHTTPHeaderField: "Authorization")
                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                    if (response as? HTTPURLResponse)?.statusCode == 401 { signOut() }
                    throw serverError(data, response)
                }
                let decoder = JSONDecoder()
                decoder.keyDecodingStrategy = .convertFromSnakeCase
                let result = try decoder.decode(StoreCatalogResponse.self, from: data)
                apps = result.apps
            } catch {
                errorMessage = error.localizedDescription
            }
            isLoading = false
        }
    }

    func download(_ app: StoreApp) async throws {
        guard let session, session.isValid, let url = URL(string: app.downloadURL) else {
            signOut()
            throw NSError(domain: "ALMASIHStore", code: 401,
                          userInfo: [NSLocalizedDescriptionKey: "Membership has expired."])
        }
        var request = URLRequest(url: url)
        request.setValue("Bearer \(session.token)", forHTTPHeaderField: "Authorization")
        let (temporaryURL, response) = try await URLSession.shared.download(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw NSError(domain: "ALMASIHStore", code: (response as? HTTPURLResponse)?.statusCode ?? -1,
                          userInfo: [NSLocalizedDescriptionKey: "IPA download failed."])
        }
        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(app.name.replacingOccurrences(of: "/", with: "-"))-\(app.version).ipa")
        try? FileManager.default.removeItem(at: destination)
        try FileManager.default.moveItem(at: temporaryURL, to: destination)
        downloadedFileURL = destination
    }

    func signOut() {
        StoreSessionKeychain.clear()
        session = nil
        apps = []
        downloadedFileURL = nil
    }

    private func serverError(_ data: Data, _ response: URLResponse) -> Error {
        let message = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        let text = message?["error"] as? String ?? "Request failed."
        return NSError(domain: "ALMASIHStore",
                       code: (response as? HTTPURLResponse)?.statusCode ?? -1,
                       userInfo: [NSLocalizedDescriptionKey: text])
    }
}

private struct StoreCatalogResponse: Decodable {
    let apps: [StoreApp]
}

struct StoreMember: Decodable, Identifiable {
    let id: String
    let createdAt: Double
    let expiresAt: Double
    let revokedAt: Double?
}

struct StoreInviteResponse: Decodable {
    let success: Bool
    let codes: [String]
    let inviteValidityDays: Int
    let membershipDays: Int
}

struct StoreMembersResponse: Decodable {
    let members: [StoreMember]
}

enum StoreAdminAPI {
    private static let baseURL = URL(string: "https://almasih-ios.aloshgamer9.workers.dev")!

    static func createInvites(count: Int, token: String) async throws -> [String] {
        var request = URLRequest(url: baseURL.appendingPathComponent("store/admin/invites"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: ["count": count])
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw NSError(domain: "ALMASIHStoreAdmin", code: (response as? HTTPURLResponse)?.statusCode ?? -1,
                          userInfo: [NSLocalizedDescriptionKey: "Could not create invitation codes."])
        }
        return try JSONDecoder().decode(StoreInviteResponse.self, from: data).codes
    }

    static func members(token: String) async throws -> [StoreMember] {
        var request = URLRequest(url: baseURL.appendingPathComponent("store/admin/members"))
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw NSError(domain: "ALMASIHStoreAdmin", code: (response as? HTTPURLResponse)?.statusCode ?? -1,
                          userInfo: [NSLocalizedDescriptionKey: "Could not load memberships."])
        }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(StoreMembersResponse.self, from: data).members
    }

    static func revoke(memberId: String, token: String) async throws {
        var request = URLRequest(url: baseURL.appendingPathComponent("store/admin/members/\(memberId)/revoke"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let (_, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw NSError(domain: "ALMASIHStoreAdmin", code: (response as? HTTPURLResponse)?.statusCode ?? -1,
                          userInfo: [NSLocalizedDescriptionKey: "Could not revoke membership."])
        }
    }
}
