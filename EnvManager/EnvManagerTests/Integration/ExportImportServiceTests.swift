import XCTest
@testable import EnvManager

final class ExportImportServiceTests: TempDirectoryFixture {

    var service: ExportImportService!

    override func setUp() {
        super.setUp()
        service = ExportImportService()
    }

    private func makeVar(_ key: String, _ value: String) -> EnvironmentVariable {
        EnvironmentVariable(key: key, value: value, scope: .global,
                            sourceFile: homeDir.appendingPathComponent(".env_gui_config"))
    }

    // MARK: - Export tests (T043)

    func testExportProducesHeaderBlock() throws {
        let vars = [makeVar("FOO", "bar")]
        let output = service.exportVariables(vars, sourceName: "Global ENV (~/.env_gui_config)")
        let lines = output.components(separatedBy: "\n")
        XCTAssertEqual(lines[0], "# Exported by EnvManager")
        XCTAssertTrue(lines[1].hasPrefix("# Date:"))
        XCTAssertTrue(lines[2].hasPrefix("# Source: Global ENV"))
    }

    func testExportIncludesOnlySelectedVariables() throws {
        let vars = [makeVar("A", "1"), makeVar("B", "2"), makeVar("C", "3")]
        // Export only A and C
        let selected = [vars[0], vars[2]]
        let output = service.exportVariables(selected, sourceName: "test")
        XCTAssertTrue(output.contains("A=1"))
        XCTAssertTrue(output.contains("C=3"))
        XCTAssertFalse(output.contains("B=2"))
    }

    func testExportQuotesValuesWithSpaces() throws {
        let vars = [makeVar("MSG", "hello world")]
        let output = service.exportVariables(vars, sourceName: "test")
        XCTAssertTrue(output.contains(#"MSG="hello world""#))
    }

    func testExportUnquotedSimpleValues() throws {
        let vars = [makeVar("SIMPLE", "abc123")]
        let output = service.exportVariables(vars, sourceName: "test")
        XCTAssertTrue(output.contains("SIMPLE=abc123"))
        XCTAssertFalse(output.contains("SIMPLE=\"abc123\""))
    }

    func testExportEmptyValueProducesEmptyRHS() throws {
        let vars = [makeVar("EMPTY", "")]
        let output = service.exportVariables(vars, sourceName: "test")
        XCTAssertTrue(output.contains("EMPTY="))
    }

    func testExportNoExportPrefix() throws {
        let vars = [makeVar("KEY", "value")]
        let output = service.exportVariables(vars, sourceName: "test")
        XCTAssertFalse(output.contains("export KEY="))
        XCTAssertTrue(output.contains("KEY=value"))
    }

    // MARK: - Import: Conflict detection (T048)

    func testCategorizesNewConflictIdentical() throws {
        let target = [makeVar("EXISTING", "old"), makeVar("SAME", "value")]
        let incoming = [
            makeVar("NEW_KEY", "new_val"),
            makeVar("EXISTING", "different"),
            makeVar("SAME", "value")
        ]
        let preview = service.buildImportPreview(incoming: incoming, against: target)
        XCTAssertEqual(preview.count, 3)

        let new = preview.first { $0.key == "NEW_KEY" }!
        XCTAssertEqual(new.status, .new)
        XCTAssertTrue(new.isAccepted)

        let conflict = preview.first { $0.key == "EXISTING" }!
        XCTAssertEqual(conflict.status, .conflict)
        XCTAssertFalse(conflict.isAccepted)

        let identical = preview.first { $0.key == "SAME" }!
        XCTAssertEqual(identical.status, .identical)
        XCTAssertFalse(identical.isAccepted)
    }

    func testApplyOnlyAcceptedEntries() throws {
        var target = [makeVar("EXISTING", "old")]
        var preview = service.buildImportPreview(
            incoming: [makeVar("NEW", "new_val"), makeVar("EXISTING", "replaced")],
            against: target
        )
        // Reject the conflict
        if let i = preview.firstIndex(where: { $0.status == .conflict }) {
            preview[i].isAccepted = false
        }
        service.applyImport(preview, to: &target)

        XCTAssertEqual(target.count, 2)
        XCTAssertEqual(target.first(where: { $0.key == "EXISTING" })?.value, "old")
        XCTAssertNotNil(target.first(where: { $0.key == "NEW" }))
    }

    func testZeroAcceptedMakesNoChanges() throws {
        var target = [makeVar("FOO", "bar")]
        let preview = [ImportEntry(key: "NEW", incomingValue: "val", currentValue: nil, status: .new)]
        var modifiedPreview = preview
        modifiedPreview[0].isAccepted = false
        service.applyImport(modifiedPreview, to: &target)
        XCTAssertEqual(target.count, 1)
        XCTAssertNil(target.first(where: { $0.key == "NEW" }))
    }

    func testRoundTrip() throws {
        let original = [makeVar("A", "1"), makeVar("B", "hello world"), makeVar("C", "")]
        let exported = service.exportVariables(original, sourceName: "test")
        let url = homeDir.appendingPathComponent("roundtrip.env")
        try exported.data(using: .utf8)!.write(to: url, options: .atomic)

        let (parsed, _) = DotEnvParser.parse(content: exported, sourceFile: url)
        XCTAssertEqual(parsed.count, 3)
        for originalVar in original {
            let found = parsed.first { $0.key == originalVar.key }
            XCTAssertNotNil(found, "Key \(originalVar.key) should survive round trip")
            XCTAssertEqual(found?.value, originalVar.value)
        }
    }

    func testIdenticalEntriesNeverWritten() throws {
        var target = [makeVar("SAME", "value")]
        let original = target[0].value
        let preview = service.buildImportPreview(
            incoming: [makeVar("SAME", "value")],
            against: target
        )
        service.applyImport(preview, to: &target)
        XCTAssertEqual(target[0].value, original, "Identical entries must not change the target value")
    }
}
