import SwiftUI

struct ContentView: View {
    @State private var status = "Ready"
    private let ingestor = HealthIngestor()

    var body: some View {
        VStack(spacing: 16) {
            Text("Health Ingest").font(.title.bold())
            Text(status).font(.caption).multilineTextAlignment(.center)

            Button("Request Permissions") {
                Task {
                    do {
                        try await HealthStore.shared.requestAuthorization()
                        status = "Permissions granted"
                    } catch {
                        status = "Auth error: \(error.localizedDescription)"
                    }
                }
            }

            Button("Start Background Delivery") {
                Task {
                    do {
                        try await ingestor.enableBackgroundDelivery()
                        status = "Background delivery enabled"
                    } catch {
                        status = "Enable error: \(error.localizedDescription)"
                    }
                }
            }

            Button("Manual Sync Now") {
                Task {
                    do {
                        // Only run pulls for types that are authorized
                        for t in HealthStore.shared.sampleTypes where HealthStore.shared.hk.authorizationStatus(for: t) == .sharingAuthorized {
                            try await ingestor.runAnchoredPull(for: t)
                        }
                        status = "Manual sync triggered"
                    } catch {
                        status = "Sync error: \(error.localizedDescription)"
                    }
                }
            }
        }
        .padding()
    }
}
