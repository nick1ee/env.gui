import XCTest
@testable import EnvManager

final class ProjectFileServiceTests: TempDirectoryFixture {

    var service: ProjectFileService!

    override func setUp() {
        super.setUp()
        service = ProjectFileService()
    }

    private func makeEnvFile(content: String) throws -> URL {
        try makeFile(name: ".env", content: content)
    }

    // MARK: - Load

    func testLoadsVariablesPreservingComments() throws {
        let content = """
        # Project env file
        FOO=bar
        # another comment
        BAZ=qux
        """
        let url = try makeEnvFile(content: content)
        try service.open(url: url)

        XCTAssertEqual(service.variables.count, 2)
        XCTAssertTrue(service.rawLines.contains { $0.isComment })
    }

    func testLoadsAllVariableValues() throws {
        let content = "API_KEY=abc123\nDB_URL=\"postgres://localhost\"\n"
        let url = try makeEnvFile(content: content)
        try service.open(url: url)
        XCTAssertEqual(service.variables[0].key, "API_KEY")
        XCTAssertEqual(service.variables[1].value, "postgres://localhost")
    }

    // MARK: - CRUD (in-memory)

    func testAddVariableAppendsToList() throws {
        let url = try makeEnvFile(content: "EXISTING=val\n")
        try service.open(url: url)
        let variable = EnvironmentVariable(key: "NEW", value: "new_val", scope: .project, sourceFile: url)
        service.addVariable(variable)
        XCTAssertEqual(service.variables.count, 2)
        XCTAssertEqual(service.variables.last?.key, "NEW")
    }

    func testEditVariableUpdatesValue() throws {
        let url = try makeEnvFile(content: "EDIT_ME=original\n")
        try service.open(url: url)
        var v = service.variables[0]
        v.value = "updated"
        service.updateVariable(v)
        XCTAssertEqual(service.variables[0].value, "updated")
    }

    func testDeleteVariableRemovesFromList() throws {
        let url = try makeEnvFile(content: "DEL=yes\n")
        try service.open(url: url)
        let id = service.variables[0].id
        service.deleteVariable(id: id)
        XCTAssertTrue(service.variables.isEmpty)
    }

    // MARK: - Comment preservation

    func testCommentLinesPreservedAfterEdit() throws {
        let content = "# keep this comment\nFOO=bar\n"
        let url = try makeEnvFile(content: content)
        try service.open(url: url)
        var v = service.variables[0]
        v.value = "changed"
        service.updateVariable(v)

        // rawLines should still contain the comment
        XCTAssertTrue(service.rawLines.contains { $0.isComment && $0.content.contains("keep this comment") })
    }

    // MARK: - Non-destructive to global config

    func testGlobalConfigNotTouchedDuringProjectOp() throws {
        let globalContent = "export GLOBAL=yes\n"
        let globalURL = try makeFile(name: ".env_gui_config", content: globalContent)

        let projectContent = "PROJECT_VAR=hello\n"
        let projectURL = try makeEnvFile(content: projectContent)
        try service.open(url: projectURL)
        service.addVariable(EnvironmentVariable(key: "NEW", value: "val", scope: .project, sourceFile: projectURL))
        try service.save()

        let afterGlobal = try String(contentsOf: globalURL, encoding: .utf8)
        XCTAssertEqual(afterGlobal, globalContent, "~/.env_gui_config must not be modified by project operations")
    }

    // MARK: - Parse warnings

    func testHasParseWarningsForMalformedLines() throws {
        let content = "VALID=ok\nINVALID LINE\n"
        let url = try makeEnvFile(content: content)
        try service.open(url: url)
        XCTAssertTrue(service.hasParseWarnings)
    }

    func testNoParseWarningsForCleanFile() throws {
        let content = "# comment\nFOO=bar\n"
        let url = try makeEnvFile(content: content)
        try service.open(url: url)
        XCTAssertFalse(service.hasParseWarnings)
    }
}
