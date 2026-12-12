import Foundation
import Combine

struct StoreApp: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let description: String
    let category: String
    let version: String
    let iconURL: String
    let downloadURL: String
}

@MainActor
final class ALMASIHStoreService: ObservableObject {
    @Published private(set) var apps: [StoreApp] = []
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    private let baseURL = URL(string: "https://almasih-ios.aloshgamer9.workers.dev")!

    func load() {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        URLSession.shared.dataTask(with: baseURL.appendingPathComponent("store/apps")) { [weak self] data, response, error in
            DispatchQueue.main.async {
                guard let self else { return }
                self.isLoading = false
                if let error {
                    self.errorMessage = error.localizedDescription
                    return
                }
                guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
                      let data,
                      let result = try? JSONDecoder().decode(StoreCatalogResponse.self, from: data) else {
                    self.errorMessage = "Store service is not configured yet."
                    return
                }
                self.apps = result.apps
            }
        }.resume()
    }
}

private struct StoreCatalogResponse: Decodable {
    let apps: [StoreApp]
}
