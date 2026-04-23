import Defaults
import Foundation

extension Defaults.Keys {
    static let extraBarWindowPreferences = Key<ExtraBarWindowPreferences>(
        "extraBarWindowPreferences",
        default: ExtraBarWindowPreferences()
    )

    static let extraBarConfiguration = Key<ExtraBarConfiguration>(
        "extraBarConfiguration",
        default: ExtraBarConfiguration()
    )
}

@MainActor
@Observable
final class ExtraBarPreferencesStore {
    var windowPreferences: ExtraBarWindowPreferences {
        didSet {
            guard oldValue != windowPreferences else { return }
            Defaults[.extraBarWindowPreferences] = windowPreferences
        }
    }

    init() {
        windowPreferences = Defaults[.extraBarWindowPreferences]
    }

    var extraBarConfiguration: ExtraBarConfiguration {
        get { Defaults[.extraBarConfiguration] }
        set { Defaults[.extraBarConfiguration] = newValue }
    }

    func resetWindowPreferences() {
        windowPreferences = ExtraBarWindowPreferences()
    }
}
