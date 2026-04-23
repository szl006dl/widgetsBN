import Cron
import Foundation

@MainActor
final class ExtraBarScheduler {
    private var layoutJob: CronJob?
    private var activePattern: String?

    func scheduleLayoutHeartbeat(
        pattern: String?,
        onTick: @escaping @MainActor () -> Void
    ) {
        guard let pattern else {
            cancelLayoutHeartbeat()
            return
        }

        guard activePattern != pattern else { return }
        layoutJob = nil
        activePattern = pattern

        layoutJob = try? CronJob(pattern: pattern) {
            Task { @MainActor in
                onTick()
            }
        }
    }

    func cancelLayoutHeartbeat() {
        layoutJob = nil
        activePattern = nil
    }
}
