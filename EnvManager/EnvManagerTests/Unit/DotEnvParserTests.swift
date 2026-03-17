import XCTest
@testable import EnvManager

final class DotEnvParserTests: TempDirectoryFixture {

    // MARK: - parse: basic formats

    func testParse_bareKeyValue() throws {
        let url = homeDir.appendingPathComponent(".env")
        let (vars, rawLines) = DotEnvParser.parse(content: "FOO=bar", sourceFile: url)
        XCTAssertEqual(vars.count, 1)
        XCTAssertEqual(vars[0].key, "FOO")
        XCTAssertEqual(vars[0].value, "bar")
        XCTAssertTrue(rawLines.isEmpty)
    }

    func testParse_doubleQuotedValue() throws {
        let url = homeDir.appendingPathComponent(".env")
        let (vars, _) = DotEnvParser.parse(content: #"DB_URL="postgres://localhost/mydb""#, sourceFile: url)
        XCTAssertEqual(vars[0].value, "postgres://localhost/mydb")
    }

    func testParse_singleQuotedValue() throws {
        let url = homeDir.appendingPathComponent(".env")
        let (vars, _) = DotEnvParser.parse(content: "SECRET='abc123'", sourceFile: url)
        XCTAssertEqual(vars[0].value, "abc123")
    }

    func testParse_exportPrefix_stripped() throws {
        let url = homeDir.appendingPathComponent(".env")
        let (vars, _) = DotEnvParser.parse(content: "export API_KEY=xyz", sourceFile: url)
        XCTAssertEqual(vars[0].key, "API_KEY")
        XCTAssertEqual(vars[0].value, "xyz")
    }

    func testParse_emptyValue() throws {
        let url = homeDir.appendingPathComponent(".env")
        let (vars, _) = DotEnvParser.parse(content: "EMPTY=", sourceFile: url)
        XCTAssertEqual(vars[0].key, "EMPTY")
        XCTAssertEqual(vars[0].value, "")
    }

    // MARK: - parse: skipped lines

    func testParse_commentLines_preserved_as_rawLines() throws {
        let url = homeDir.appendingPathComponent(".env")
        let content = "# This is a comment\nFOO=bar"
        let (vars, rawLines) = DotEnvParser.parse(content: content, sourceFile: url)
        XCTAssertEqual(vars.count, 1)
        XCTAssertEqual(rawLines.count, 1)
        XCTAssertTrue(rawLines[0].isComment)
    }

    func testParse_blankLines_preserved_as_rawLines() throws {
        let url = homeDir.appendingPathComponent(".env")
        let content = "FOO=bar\n\nBAZ=qux"
        let (vars, rawLines) = DotEnvParser.parse(content: content, sourceFile: url)
        XCTAssertEqual(vars.count, 2)
        XCTAssertEqual(rawLines.count, 1)
    }

    func testParse_invalidLine_preserved_as_rawLine() throws {
        let url = homeDir.appendingPathComponent(".env")
        let (vars, rawLines) = DotEnvParser.parse(content: "KEY VALUE=foo", sourceFile: url)
        XCTAssertEqual(vars.count, 0)
        XCTAssertEqual(rawLines.count, 1)
    }

    // MARK: - parse: full exported file

    func testParse_fullExportedFile() throws {
        let url = homeDir.appendingPathComponent(".env")
        let content = """
        # Exported by EnvManager
        # Date: 2026-01-01T00:00:00Z
        # Source: Global ENV (~/.env_gui_config)

        FOO=bar
        DB_URL="postgres://localhost/mydb"
        SECRET='abc123'
        """
        let (vars, _) = DotEnvParser.parse(content: content, sourceFile: url)
        XCTAssertEqual(vars.count, 3)
        XCTAssertEqual(vars[0].key, "FOO")
        XCTAssertEqual(vars[1].key, "DB_URL")
        XCTAssertEqual(vars[2].key, "SECRET")
    }

    // MARK: - serialize

    func testSerialize_header_present() throws {
        let url = homeDir.appendingPathComponent(".env_gui_config")
        let vars = [EnvironmentVariable(key: "FOO", value: "bar", scope: .global, sourceFile: url)]
        let output = DotEnvParser.serialize(variables: vars, source: "Global ENV (~/.env_gui_config)")

        XCTAssertTrue(output.hasPrefix("# Exported by EnvManager"))
        XCTAssertTrue(output.contains("# Source: Global ENV (~/.env_gui_config)"))
    }

    func testSerialize_noExportPrefix() throws {
        let url = homeDir.appendingPathComponent(".env_gui_config")
        let vars = [EnvironmentVariable(key: "FOO", value: "bar", scope: .global, sourceFile: url)]
        let output = DotEnvParser.serialize(variables: vars, source: "test")
        XCTAssertTrue(output.contains("FOO=bar"))
        XCTAssertFalse(output.contains("export FOO=bar"))
    }

    func testSerialize_quotesValueWithSpaces() throws {
        let url = homeDir.appendingPathComponent(".env_gui_config")
        let vars = [EnvironmentVariable(key: "MSG", value: "hello world", scope: .global, sourceFile: url)]
        let output = DotEnvParser.serialize(variables: vars, source: "test")
        XCTAssertTrue(output.contains(#"MSG="hello world""#))
    }

    func testSerialize_emptyValue() throws {
        let url = homeDir.appendingPathComponent(".env_gui_config")
        let vars = [EnvironmentVariable(key: "EMPTY", value: "", scope: .global, sourceFile: url)]
        let output = DotEnvParser.serialize(variables: vars, source: "test")
        XCTAssertTrue(output.contains("EMPTY="))
    }

    func testSerialize_endsWithNewline() throws {
        let url = homeDir.appendingPathComponent(".env_gui_config")
        let output = DotEnvParser.serialize(variables: [], source: "test")
        XCTAssertTrue(output.hasSuffix("\n"))
    }

    // MARK: - quoteValue

    func testQuoteValue_plain() {
        XCTAssertEqual(DotEnvParser.quoteValue("simple"), "simple")
    }

    func testQuoteValue_withHash() {
        XCTAssertEqual(DotEnvParser.quoteValue("value#comment"), "\"value#comment\"")
    }

    func testQuoteValue_withDollar() {
        XCTAssertEqual(DotEnvParser.quoteValue("$HOME"), "\"$HOME\"")
    }

    func testQuoteValue_empty() {
        XCTAssertEqual(DotEnvParser.quoteValue(""), "")
    }
}
