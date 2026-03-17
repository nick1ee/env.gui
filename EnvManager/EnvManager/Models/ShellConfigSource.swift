import Foundation

/// Represents a discovered shell config file and its parsed `export`, `alias`, and `function` declarations.
struct ShellConfigSource: Identifiable {
    let id: URL
    var url: URL
    var displayPath: String
    var variables: [EnvironmentVariable]
    var aliases: [ShellAlias] = []
    var functions: [ShellFunction] = []
    /// All lines of the file split on `"\n"` — used for line-level patching.
    var rawLines: [String]
    var isReadOnly: Bool
    var modificationDate: Date?
    /// `true` when the file's modification date on disk differs from `modificationDate`.
    var isStale: Bool = false
}
