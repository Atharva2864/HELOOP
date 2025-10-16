import Foundation

struct UploadedSample: Codable {
    let uuid: String
    let type: String
    let start: String
    let end: String
    let value: Double?
    let unit: String?
    let metadata: [String: String]?
}
