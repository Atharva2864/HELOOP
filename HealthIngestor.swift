import Foundation
import HealthKit

final class HealthIngestor {
    private let hk = HealthStore.shared.hk

    // Unit mapper (safe). Returns: (HKUnit, factorToApply, unitLabelForCSV)
    private func unitForIdentifier(_ id: String) -> (HKUnit, Double, String)? {
        switch id {
        case HKQuantityTypeIdentifier.heartRate.rawValue:
            return (.count().unitDivided(by: .minute()), 1.0, "bpm")
        case HKQuantityTypeIdentifier.restingHeartRate.rawValue:
            return (.count().unitDivided(by: .minute()), 1.0, "bpm")
        case HKQuantityTypeIdentifier.heartRateVariabilitySDNN.rawValue:
            return (.secondUnit(with: .milli), 1.0, "ms")
        case HKQuantityTypeIdentifier.stepCount.rawValue:
            return (.count(), 1.0, "count")
        case HKQuantityTypeIdentifier.flightsClimbed.rawValue:
            return (.count(), 1.0, "count")
        case HKQuantityTypeIdentifier.distanceWalkingRunning.rawValue:
            return (.meter(), 0.001, "km") // meters -> km
        case HKQuantityTypeIdentifier.distanceCycling.rawValue:
            return (.meter(), 0.001, "km") // meters -> km
        case HKQuantityTypeIdentifier.activeEnergyBurned.rawValue:
            return (.kilocalorie(), 1.0, "kcal")
        case HKQuantityTypeIdentifier.basalEnergyBurned.rawValue:
            return (.kilocalorie(), 1.0, "kcal")
        case HKQuantityTypeIdentifier.oxygenSaturation.rawValue:
            return (.percent(), 100.0, "%") // 0-1 -> %
        case HKQuantityTypeIdentifier.vo2Max.rawValue:
            return (HKUnit(from: "mL/min·kg"), 1.0, "mL/min·kg")
        default:
            return nil
        }
    }

    private func isAuthorized(_ type: HKSampleType) -> Bool {
        hk.authorizationStatus(for: type) == .sharingAuthorized
    }

    func enableBackgroundDelivery() async throws {
        for type in HealthStore.shared.sampleTypes {
            guard isAuthorized(type) else {
                print("Skipping \(type.identifier) (not authorized)")
                continue
            }
            try await hk.enableBackgroundDelivery(for: type, frequency: .immediate)
            startObserver(for: type)
        }
    }

    func startObserver(for type: HKSampleType) {
        let obs = HKObserverQuery(sampleType: type, predicate: nil) { [weak self] _, completion, error in
            Task {
                defer { completion() }
                if let error = error { print("Observer error for \(type.identifier): \(error)"); return }
                guard let self = self, self.isAuthorized(type) else {
                    print("Observer skip \(type.identifier): not authorized"); return
                }
                try? await self.runAnchoredPull(for: type)
            }
        }
        hk.execute(obs)
    }

    func runAnchoredPull(for type: HKSampleType) async throws {
        guard isAuthorized(type) else {
            print("AnchoredPull skip \(type.identifier): not authorized")
            return
        }
        let oldAnchor = AnchorStore.loadAnchor(for: type)
        let q = HKAnchoredObjectQuery(type: type, predicate: nil, anchor: oldAnchor, limit: HKObjectQueryNoLimit) {
            [weak self] _, samples, _, newAnchor, error in
            if let error = error {
                print("AnchoredQuery error for \(type.identifier): \(error)")
                return
            }
            print("AnchoredQuery \(type.identifier) fetched \(samples?.count ?? 0) samples")
            AnchorStore.saveAnchor(newAnchor, for: type)
            Task { try? await self?.upload(samples: samples ?? [], for: type) }
        }
        hk.execute(q)
    }

    private func upload(samples: [HKSample], for type: HKSampleType) async throws {
        guard !samples.isEmpty else { return }
        let iso = ISO8601DateFormatter()

        let payload: [UploadedSample] = samples.compactMap { s in
            let start = iso.string(from: s.startDate)
            let end = iso.string(from: s.endDate)
            var value: Double? = nil
            var unit: String? = nil

            if let qs = s as? HKQuantitySample {
                let id = qs.quantityType.identifier
                if let (u, factor, label) = unitForIdentifier(id) {
                    value = qs.quantity.doubleValue(for: u) * factor
                    unit  = label
                } else {
                    // Unknown quantity type: keep timing + metadata only
                    value = nil
                    unit  = nil
                }
            }

            var meta: [String:String] = [:]
            if let m = s.metadata { for (k, v) in m { meta[k] = "\(v)" } }

            return UploadedSample(
                uuid: s.uuid.uuidString,
                type: type.identifier,
                start: start,
                end: end,
                value: value,
                unit: unit,
                metadata: meta.isEmpty ? nil : meta
            )
        }

        // Chunk uploads
        let chunkSize = 500
        for i in stride(from: 0, to: payload.count, by: chunkSize) {
            let end = min(i + chunkSize, payload.count)
            try await Uploader.post(Array(payload[i..<end]))
        }
    }
}
