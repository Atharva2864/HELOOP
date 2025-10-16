import Foundation
import HealthKit

final class HealthStore {
    static let shared = HealthStore()
    let hk = HKHealthStore()

    // Add/remove metrics as you like
    let sampleTypes: Set<HKSampleType> = [
        HKQuantityType.quantityType(forIdentifier: .heartRate)!,                  // bpm
        HKQuantityType.quantityType(forIdentifier: .restingHeartRate)!,           // bpm
        HKQuantityType.quantityType(forIdentifier: .heartRateVariabilitySDNN)!,   // ms
        HKQuantityType.quantityType(forIdentifier: .stepCount)!,                  // steps
        HKQuantityType.quantityType(forIdentifier: .flightsClimbed)!,             // floors
        HKQuantityType.quantityType(forIdentifier: .distanceWalkingRunning)!,     // meters
        HKQuantityType.quantityType(forIdentifier: .distanceCycling)!,            // meters
        HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned)!,         // kcal
        HKQuantityType.quantityType(forIdentifier: .basalEnergyBurned)!,          // kcal
        HKQuantityType.quantityType(forIdentifier: .oxygenSaturation)!,           // %
        HKQuantityType.quantityType(forIdentifier: .vo2Max)!,                     // mL/min·kg
        HKCategoryType.categoryType(forIdentifier: .sleepAnalysis)!,              // category
        HKWorkoutType.workoutType()
    ]

    func requestAuthorization() async throws {
        try await hk.requestAuthorization(toShare: [], read: sampleTypes)
    }
}
