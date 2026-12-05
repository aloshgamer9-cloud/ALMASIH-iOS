
import SwiftUI
import Foundation
import Network
import UIKit
import Combine
import Darwin

private struct ALMASIHTool: Identifiable {
    let id: Int
    let title: String
    let icon: String
}

private final class NetworkStatusObserver: ObservableObject {
    @Published var networkStatus = "—"
    @Published var internetStatus = "—"
    @Published var responseTime = "—"
    @Published var isChecking = false

    @Published var downloadSpeed = "—"
    @Published var uploadSpeed = "—"
    @Published var isSpeedTesting = false
    @Published var speedTestMessage = "—"

    private var monitor: NWPathMonitor?
    private var internetTask: URLSessionDataTask?
    private var speedTasks: [URLSessionDataTask] = []

    private let backendURL =
        "https://almasih-ios.aloshgamer9.workers.dev"

    private let testBytes = 524288

    func start(isArabic: Bool) {
        monitor?.cancel()

        let newMonitor = NWPathMonitor()
        monitor = newMonitor

        newMonitor.pathUpdateHandler = { [weak self] path in
            let result: String

            if path.status == .satisfied {
                if path.usesInterfaceType(.wifi) {
                    result = isArabic ? "متصل عبر Wi-Fi" : "Connected via Wi-Fi"
                } else if path.usesInterfaceType(.cellular) {
                    result = isArabic ? "متصل عبر بيانات الهاتف" : "Connected via Cellular"
                } else {
                    result = isArabic ? "متصل بالشبكة" : "Connected"
                }
            } else {
                result = isArabic ? "غير متصل" : "Disconnected"
            }

            DispatchQueue.main.async {
                self?.networkStatus = result
            }
        }

        newMonitor.start(
            queue: DispatchQueue(label: "ALMASIH.NetworkMonitor")
        )
    }

    func checkInternet(isArabic: Bool) {
        internetTask?.cancel()

        isChecking = true
        internetStatus = isArabic ? "جاري الفحص..." : "Checking..."
        responseTime = "—"

        guard let url = URL(
            string: "https://www.apple.com/library/test/success.html"
        ) else {
            isChecking = false
            internetStatus = isArabic ? "تعذر بدء الفحص" : "Unable to start test"
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 8

        let startTime = Date()

        internetTask = URLSession.shared.dataTask(
            with: request
        ) { [weak self] _, response, error in

            let elapsed = Date().timeIntervalSince(startTime) * 1000

            DispatchQueue.main.async {
                guard let self = self else { return }

                self.isChecking = false

                if error != nil {
                    self.internetStatus = isArabic
                        ? "تعذر الوصول إلى الإنترنت"
                        : "Internet unavailable"
                    self.responseTime = "—"
                    return
                }

                guard let http = response as? HTTPURLResponse else {
                    self.internetStatus = isArabic
                        ? "استجابة غير صالحة"
                        : "Invalid response"
                    self.responseTime = "—"
                    return
                }

                self.responseTime = String(format: "%.0f ms", elapsed)

                self.internetStatus = (200...399).contains(http.statusCode)
                    ? (isArabic ? "الإنترنت يعمل" : "Internet is working")
                    : (isArabic
                        ? "رمز الاستجابة: \(http.statusCode)"
                        : "Response code: \(http.statusCode)")
            }
        }

        internetTask?.resume()
    }

    func runSpeedTest(isArabic: Bool) {
        speedTasks.forEach { $0.cancel() }
        speedTasks.removeAll()

        isSpeedTesting = true
        downloadSpeed = "—"
        uploadSpeed = "—"
        speedTestMessage = isArabic
            ? "جاري اختبار السرعة..."
            : "Testing speed..."

        guard let downloadURL = URL(
            string: "\(backendURL)/speed/download?bytes=\(testBytes)"
        ) else {
            finishSpeedTest(
                message: isArabic ? "رابط الخادم غير صالح" : "Invalid server URL"
            )
            return
        }

        var request = URLRequest(url: downloadURL)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 20

        let downloadStart = Date()

        let downloadTask = URLSession.shared.dataTask(
            with: request
        ) { [weak self] data, response, error in
            guard let self = self else { return }

            guard error == nil,
                  let data = data,
                  let http = response as? HTTPURLResponse,
                  http.statusCode == 200,
                  data.count == self.testBytes else {
                DispatchQueue.main.async {
                    self.finishSpeedTest(
                        message: isArabic
                            ? "فشل اختبار التنزيل"
                            : "Download test failed"
                    )
                }
                return
            }

            let elapsed = max(Date().timeIntervalSince(downloadStart), 0.001)
            let speed = Double(data.count) * 8 / elapsed / 1_000_000

            DispatchQueue.main.async {
                guard self.isSpeedTesting else { return }

                self.downloadSpeed = String(format: "%.2f Mbps", speed)
                self.speedTestMessage = isArabic
                    ? "جاري اختبار الرفع..."
                    : "Testing upload..."
            }

            guard let uploadURL = URL(
                string: "\(self.backendURL)/speed/upload"
            ) else {
                DispatchQueue.main.async {
                    self.finishSpeedTest(
                        message: isArabic
                            ? "رابط الرفع غير صالح"
                            : "Invalid upload URL"
                    )
                }
                return
            }

            var uploadRequest = URLRequest(url: uploadURL)
            uploadRequest.httpMethod = "POST"
            uploadRequest.setValue(
                "application/octet-stream",
                forHTTPHeaderField: "Content-Type"
            )
            uploadRequest.httpBody = Data(
                repeating: 65,
                count: self.testBytes
            )
            uploadRequest.timeoutInterval = 20

            let uploadStart = Date()

            let uploadTask = URLSession.shared.dataTask(
                with: uploadRequest
            ) { uploadData, uploadResponse, uploadError in

                guard uploadError == nil,
                      let uploadData = uploadData,
                      let uploadHTTP = uploadResponse as? HTTPURLResponse,
                      uploadHTTP.statusCode == 200,
                      let json = try? JSONSerialization.jsonObject(
                        with: uploadData
                      ) as? [String: Any],
                      let receivedBytes = json["receivedBytes"] as? Int,
                      receivedBytes == self.testBytes,
                      json["status"] as? String == "success" else {
                    DispatchQueue.main.async {
                        self.finishSpeedTest(
                            message: isArabic
                                ? "فشل التحقق من بيانات الرفع"
                                : "Upload verification failed"
                        )
                    }
                    return
                }

                let uploadElapsed = max(
                    Date().timeIntervalSince(uploadStart),
                    0.001
                )

                let uploadSpeed =
                    Double(receivedBytes) * 8 / uploadElapsed / 1_000_000

                DispatchQueue.main.async {
                    guard self.isSpeedTesting else { return }

                    self.uploadSpeed = String(
                        format: "%.2f Mbps",
                        uploadSpeed
                    )

                    self.finishSpeedTest(
                        message: isArabic
                            ? "اكتمل الاختبار بنجاح"
                            : "Test completed successfully"
                    )
                }
            }

            DispatchQueue.main.async {
                guard self.isSpeedTesting else {
                    uploadTask.cancel()
                    return
                }

                self.speedTasks.append(uploadTask)
                uploadTask.resume()
            }
        }

        speedTasks.append(downloadTask)
        downloadTask.resume()
    }

    private func finishSpeedTest(message: String) {
        speedTestMessage = message
        isSpeedTesting = false
    }

    func stop() {
        monitor?.cancel()
        monitor = nil

        internetTask?.cancel()
        internetTask = nil

        speedTasks.forEach { $0.cancel() }
        speedTasks.removeAll()

        isChecking = false
        isSpeedTesting = false
    }

    deinit {
        monitor?.cancel()
        internetTask?.cancel()
        speedTasks.forEach { $0.cancel() }
    }
}
