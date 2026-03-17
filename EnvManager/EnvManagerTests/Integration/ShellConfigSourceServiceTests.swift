import XCTest
@testable import EnvManager

final class ShellConfigSourceServiceTests: TempDirectoryFixture {

    // MARK: - load()

    func testLoad_parsesExistingFile() throws {
        try makeFile(name: ".zprofile", content: "export MY_VAR=hello\nexport OTHER=world\n")
        let service = ShellConfigSourceService(homeDir: homeDir)
        service.load()

        let source = service.sources.first { $0.displayPath.hasSuffix(".zprofile") }
        XCTAssertNotNil(source)
        XCTAssertEqual(source?.variables.count, 2)
        XCTAssertEqual(source?.variables.first?.key, "MY_VAR")
        XCTAssertEqual(source?.variables.first?.value, "hello")
    }

    func testLoad_skipsNonExistentFiles() throws {
        // Only create .env_gui_config, not others
        try makeEnvGuiConfig(content: "export A=1\n")
        let service = ShellConfigSourceService(homeDir: homeDir)
        service.load()

        XCTAssertEqual(service.sources.count, 1)
        XCTAssertTrue(service.sources[0].displayPath.hasSuffix(".env_gui_config"))
    }

    func testLoad_envGuiConfigIsFirst() throws {
        try makeEnvGuiConfig(content: "export A=1\n")
        try makeFile(name: ".zprofile", content: "export B=2\n")
        let service = ShellConfigSourceService(homeDir: homeDir)
        service.load()

        XCTAssertEqual(service.sources.count, 2)
        XCTAssertTrue(service.sources[0].displayPath.hasSuffix(".env_gui_config"))
    }

    func testLoad_fileWithNoExports_hasEmptyVariables() throws {
        try makeFile(name: ".zshrc", content: "# just a comment\nalias ll='ls -la'\n")
        let service = ShellConfigSourceService(homeDir: homeDir)
        service.load()

        let source = service.sources.first { $0.displayPath.hasSuffix(".zshrc") }
        XCTAssertNotNil(source)
        XCTAssertTrue(source!.variables.isEmpty)
    }

    // MARK: - patchVariable via applyEdits

    func testApplyEdits_patchesTargetLineOnly() throws {
        let original = "# header\nexport FOO=old\nexport BAR=keep\n"
        let url = try makeFile(name: ".zshrc", content: original)
        let service = ShellConfigSourceService(homeDir: homeDir)
        service.load()

        guard service.sources.contains(where: { $0.url == url }) else {
            XCTFail("Source not loaded"); return
        }

        let edit = PendingEdit(key: "FOO", sourceURL: url, originalValue: "old", newValue: "new_value")
        try service.applyEdits([edit])

        let written = try readFile(name: ".zshrc")
        XCTAssertTrue(written.contains("export FOO=new_value"), "Expected new value")
        XCTAssertTrue(written.contains("export BAR=keep"), "Unrelated line must be unchanged")
        XCTAssertTrue(written.hasPrefix("# header\n"), "Comment line must be preserved")
    }

    func testApplyEdits_skipsEditsRevertedToOriginal() throws {
        let original = "export X=same\n"
        let url = try makeFile(name: ".zprofile", content: original)
        let service = ShellConfigSourceService(homeDir: homeDir)
        service.load()

        // Edit where newValue == originalValue (should be a no-op)
        let edit = PendingEdit(key: "X", sourceURL: url, originalValue: "same", newValue: "same")
        try service.applyEdits([edit])

        let written = try readFile(name: ".zprofile")
        // File must be identical to original (no write occurred beyond what atomic write might do)
        // We can't test byte-level because atomic write will re-write, but content must match
        XCTAssertEqual(written, original)
    }

    func testApplyEdits_multipleFiles() throws {
        let urlA = try makeFile(name: ".zprofile", content: "export A=1\n")
        let urlB = try makeFile(name: ".zshrc", content: "export B=2\n")
        let service = ShellConfigSourceService(homeDir: homeDir)
        service.load()

        let edits = [
            PendingEdit(key: "A", sourceURL: urlA, originalValue: "1", newValue: "10"),
            PendingEdit(key: "B", sourceURL: urlB, originalValue: "2", newValue: "20")
        ]
        try service.applyEdits(edits)

        XCTAssertEqual(try readFile(name: ".zprofile"), "export A=10\n")
        XCTAssertEqual(try readFile(name: ".zshrc"), "export B=20\n")
    }

    // MARK: - checkForExternalChanges

    func testCheckForExternalChanges_marksStaleSource() throws {
        let url = try makeFile(name: ".zprofile", content: "export X=1\n")
        let service = ShellConfigSourceService(homeDir: homeDir)
        service.load()

        // Simulate external change by writing new content (updates mtime)
        Thread.sleep(forTimeInterval: 0.05)
        try "export X=2\n".write(to: url, atomically: true, encoding: .utf8)

        service.checkForExternalChanges()

        let source = service.sources.first { $0.url == url }
        XCTAssertTrue(source?.isStale ?? false, "Source should be marked stale after external modification")
    }
}
