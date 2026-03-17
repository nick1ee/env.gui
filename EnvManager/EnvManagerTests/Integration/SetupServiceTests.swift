import XCTest
@testable import EnvManager

final class SetupServiceTests: TempDirectoryFixture {

    var service: SetupService!

    override func setUp() {
        super.setUp()
        service = SetupService()
    }

    // MARK: - ~/.env_gui_config creation

    func testCreatesEnvGuiConfigWhenAbsent() throws {
        try service.performSetup(homeDir: homeDir)
        XCTAssertTrue(fileExists(name: ".env_gui_config"), "~/.env_gui_config should be created")
        let content = try readFile(name: ".env_gui_config")
        XCTAssertTrue(content.contains("# EnvManager"), "Config file should contain the header comment")
    }

    func testDoesNotOverwriteExistingEnvGuiConfig() throws {
        let original = "export EXISTING=value\n"
        _ = try makeFile(name: ".env_gui_config", content: original)
        try service.performSetup(homeDir: homeDir)
        let content = try readFile(name: ".env_gui_config")
        XCTAssertEqual(content, original, "Existing config should not be overwritten")
    }

    // MARK: - ~/.zprofile

    func testCreatesZprofileWhenAbsent() throws {
        try service.performSetup(homeDir: homeDir)
        XCTAssertTrue(fileExists(name: ".zprofile"), "~/.zprofile should be created when absent")
        let content = try readFile(name: ".zprofile")
        XCTAssertTrue(content.contains(SetupService.sourceStatement))
    }

    func testAppendsToExistingZprofile() throws {
        let existing = "# my zprofile\nexport PATH=/usr/local/bin:$PATH\n"
        _ = try makeFile(name: ".zprofile", content: existing)
        try service.performSetup(homeDir: homeDir)
        let content = try readFile(name: ".zprofile")
        XCTAssertTrue(content.hasPrefix("# my zprofile"), "Existing content should be preserved at top")
        XCTAssertTrue(content.contains(SetupService.sourceStatement))
    }

    // MARK: - ~/.zshrc

    func testAppendsToZshrcIfExists() throws {
        let existing = "# my zshrc\n"
        _ = try makeFile(name: ".zshrc", content: existing)
        try service.performSetup(homeDir: homeDir)
        let content = try readFile(name: ".zshrc")
        XCTAssertTrue(content.contains(SetupService.sourceStatement))
    }

    func testDoesNotCreateZshrc() throws {
        XCTAssertFalse(fileExists(name: ".zshrc"), "Precondition: no .zshrc")
        try service.performSetup(homeDir: homeDir)
        XCTAssertFalse(fileExists(name: ".zshrc"), "~/.zshrc must NOT be created by setup")
    }

    // MARK: - Idempotency

    func testNoDuplicateSourceLineInZprofile() throws {
        try service.performSetup(homeDir: homeDir)
        try service.performSetup(homeDir: homeDir)
        let content = try readFile(name: ".zprofile")
        let count = content.components(separatedBy: SetupService.sourceStatement).count - 1
        XCTAssertEqual(count, 1, "Source line should appear exactly once in .zprofile")
    }

    func testNoDuplicateSourceLineInZshrc() throws {
        _ = try makeFile(name: ".zshrc", content: "# zshrc\n")
        try service.performSetup(homeDir: homeDir)
        try service.performSetup(homeDir: homeDir)
        let content = try readFile(name: ".zshrc")
        let count = content.components(separatedBy: SetupService.sourceStatement).count - 1
        XCTAssertEqual(count, 1, "Source line should appear exactly once in .zshrc")
    }

    // MARK: - isSetupComplete

    func testIsSetupCompleteReturnsFalseWhenConfigMissing() {
        XCTAssertFalse(service.isSetupComplete(homeDir: homeDir))
    }

    func testIsSetupCompleteReturnsTrueAfterSetup() throws {
        try service.performSetup(homeDir: homeDir)
        XCTAssertTrue(service.isSetupComplete(homeDir: homeDir))
    }

    func testIsSetupCompleteReturnsFalseWhenConfigExistsButNoSourceLine() throws {
        _ = try makeFile(name: ".env_gui_config", content: "# header\n")
        XCTAssertFalse(service.isSetupComplete(homeDir: homeDir))
    }
}
