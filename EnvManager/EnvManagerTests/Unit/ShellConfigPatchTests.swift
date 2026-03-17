import XCTest
@testable import EnvManager

final class ShellConfigPatchTests: TempDirectoryFixture {

    private func makeSource(name: String, content: String, isReadOnly: Bool = false) throws -> ShellConfigSource {
        let url = try makeFile(name: name, content: content)
        let rawLines = content.components(separatedBy: "\n")
        let variables = rawLines.compactMap {
            ShellConfigParser.parseExport(
                line: $0.trimmingCharacters(in: .whitespaces),
                sourceFile: url
            )
        }
        return ShellConfigSource(
            id: url,
            url: url,
            displayPath: "~/\(name)",
            variables: variables,
            rawLines: rawLines,
            isReadOnly: isReadOnly,
            modificationDate: nil
        )
    }

    // MARK: - patchVariable tests

    func testPatchVariable_replacesOnlyTargetLine() throws {
        let content = "export FOO=bar\nexport LANG=en_US\nexport PATH=/usr/bin\n"
        let source = try makeSource(name: ".zshrc", content: content)
        let service = ShellConfigSourceService(homeDir: homeDir)
        try service.patchVariable(key: "LANG", newValue: "en_GB.UTF-8", in: source)

        let written = try readFile(name: ".zshrc")
        let lines = written.components(separatedBy: "\n")
        XCTAssertEqual(lines[0], "export FOO=bar")
        XCTAssertEqual(lines[1], "export LANG=en_GB.UTF-8")
        XCTAssertEqual(lines[2], "export PATH=/usr/bin")
    }

    func testPatchVariable_doesNotChangeLineCount() throws {
        let content = "# comment\nexport A=1\nexport B=2\n"
        let source = try makeSource(name: ".zprofile", content: content)
        let service = ShellConfigSourceService(homeDir: homeDir)
        try service.patchVariable(key: "A", newValue: "99", in: source)

        let written = try readFile(name: ".zprofile")
        let originalCount = content.components(separatedBy: "\n").count
        let writtenCount = written.components(separatedBy: "\n").count
        XCTAssertEqual(originalCount, writtenCount)
    }

    func testPatchVariable_quotesValueWithSpaces() throws {
        let content = "export MY_VAR=hello\n"
        let source = try makeSource(name: ".zshrc", content: content)
        let service = ShellConfigSourceService(homeDir: homeDir)
        try service.patchVariable(key: "MY_VAR", newValue: "hello world", in: source)

        let written = try readFile(name: ".zshrc")
        XCTAssert(written.contains("export MY_VAR=\"hello world\""),
                  "Expected quoted value, got: \(written)")
    }

    func testPatchVariable_throwsKeyNotFound() throws {
        let content = "export FOO=bar\n"
        let source = try makeSource(name: ".zshrc", content: content)
        let service = ShellConfigSourceService(homeDir: homeDir)
        XCTAssertThrowsError(try service.patchVariable(key: "MISSING", newValue: "x", in: source)) { error in
            if case ShellConfigPatchError.keyNotFound(let key, _) = error {
                XCTAssertEqual(key, "MISSING")
            } else {
                XCTFail("Expected keyNotFound, got \(error)")
            }
        }
    }

    func testPatchVariable_throwsReadOnly() throws {
        let content = "export FOO=bar\n"
        let source = try makeSource(name: ".zshrc", content: content, isReadOnly: true)
        let service = ShellConfigSourceService(homeDir: homeDir)
        XCTAssertThrowsError(try service.patchVariable(key: "FOO", newValue: "baz", in: source)) { error in
            if case ShellConfigPatchError.readOnly(_) = error {
                // expected
            } else {
                XCTFail("Expected readOnly, got \(error)")
            }
        }
    }

    func testPatchVariable_preservesComments() throws {
        let content = "# my settings\nexport X=1\n# end\n"
        let source = try makeSource(name: ".bashrc", content: content)
        let service = ShellConfigSourceService(homeDir: homeDir)
        try service.patchVariable(key: "X", newValue: "2", in: source)

        let written = try readFile(name: ".bashrc")
        XCTAssert(written.hasPrefix("# my settings\n"))
        XCTAssert(written.contains("export X=2"))
        XCTAssert(written.hasSuffix("# end\n"))
    }
}
