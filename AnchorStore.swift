import Foundation
import HealthKit

enum AnchorStore {
    static func key(for type: HKSampleType) -> String { "anchor_" + type.identifier }

    static func loadAnchor(for type: HKSampleType) -> HKQueryAnchor? {
        guard let data = UserDefaults.standard.data(forKey: key(for: type)),
              let anchor = try? NSKeyedUnarchiver.unarchivedObject(ofClass: HKQueryAnchor.self, from: data)
        else { return nil }
        return anchor
    }

    static func saveAnchor(_ anchor: HKQueryAnchor?, for type: HKSampleType) {
        guard let anchor = anchor,
              let data = try? NSKeyedArchiver.archivedData(withRootObject: anchor, requiringSecureCoding: true)
        else { return }
        UserDefaults.standard.set(data, forKey: key(for: type))
    }
}
