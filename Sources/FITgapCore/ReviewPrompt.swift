import Foundation

/// Decides when to ask for an App Store rating: once enough real workouts reached Apple Health,
/// at most once per app version. iOS itself limits how often the dialog really appears.
public struct ReviewPrompt {
    public static let threshold = 3
    private let defaults: UserDefaults
    private let savedKey = "reviewHealthWorkoutsSaved"
    private let versionKey = "reviewRequestedVersion"

    public init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    public var saved: Int { defaults.integer(forKey: savedKey) }

    /// Counts workouts written by a finished export and tells whether to ask now.
    public func record(saved count: Int, version: String) -> Bool {
        guard count > 0 else { return false }
        defaults.set(saved + count, forKey: savedKey)
        return saved >= Self.threshold && defaults.string(forKey: versionKey) != version
    }

    /// Marks this version as asked, so the next request waits for an update.
    public func requested(version: String) { defaults.set(version, forKey: versionKey) }
}
