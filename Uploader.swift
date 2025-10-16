import Foundation

enum Uploader {
    // Your deployed Apps Script Web App URL (must end with /exec)
    static let endpoint = URL(string: "https://script.google.com/macros/s/AKfycbxtdFVUga28UKjuDn96UrUuS3lB5uxM6xxzvuj_NXex3v3HFoGbOIXkGHeDjtNwWQi-2g/exec")!

    // Must match TOKEN in Apps Script
    static let token = "atharva_ingest_2025"

    static func post(_ payload: [UploadedSample]) async throws {
        var url = endpoint
        if var comps = URLComponents(url: endpoint, resolvingAgainstBaseURL: false) {
            comps.queryItems = [URLQueryItem(name: "token", value: token)]
            url = comps.url ?? endpoint
        }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONEncoder().encode(payload)

        let (data, resp) = try await URLSession.shared.data(for: req)
        if let http = resp as? HTTPURLResponse {
            print("Uploader.post status=\(http.statusCode)")
        }
        if let body = String(data: data, encoding: .utf8) {
            print("Uploader.post response body=\(body)")
        }
        if let http = resp as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw URLError(.badServerResponse)
        }
    }
}
