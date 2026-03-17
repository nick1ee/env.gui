import Foundation

/// A staged change for one environment variable before it is written to disk.
struct PendingEdit {
    let key: String
    let sourceURL: URL
    let originalValue: String
    var newValue: String

    /// Unique key for storage in `[String: PendingEdit]` dictionaries.
    /// Distinguishes the same key name appearing in multiple files.
    var compositeKey: String { "\(sourceURL.path)::\(key)" }
}
