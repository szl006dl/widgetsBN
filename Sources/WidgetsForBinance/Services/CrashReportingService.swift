import Foundation
import FirebaseCore
import FirebaseCrashlytics

protocol CrashReporting {
    func configureIfAvailable()
    func record(error: Error, context: String)
}

final class FirebaseCrashReportingService: CrashReporting {
    func configureIfAvailable() {
        guard FirebaseApp.app() == nil else { return }
        guard Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil else { return }

        FirebaseApp.configure()
        Crashlytics.crashlytics().setCrashlyticsCollectionEnabled(true)
    }

    func record(error: Error, context: String) {
        guard FirebaseApp.app() != nil else { return }

        Crashlytics.crashlytics().setCustomValue(context, forKey: "context")
        Crashlytics.crashlytics().record(error: error)
    }
}
