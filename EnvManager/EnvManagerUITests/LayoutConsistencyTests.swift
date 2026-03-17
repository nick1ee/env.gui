import XCTest

final class LayoutConsistencyTests: XCTestCase {

    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(en)"]
        app.launch()
    }

    override func tearDownWithError() throws {
        app = nil
    }

    // MARK: - Navigation Helpers

    private func navigateToTab(_ tabRawValue: String) {
        let sidebar = app.outlines
        let row = sidebar.staticTexts.matching(identifier: "sidebar.\(tabRawValue)").firstMatch
        if row.waitForExistence(timeout: 3) {
            row.click()
        } else {
            let allSidebarTexts = sidebar.staticTexts
            for i in 0..<allSidebarTexts.count {
                let text = allSidebarTexts.element(boundBy: i)
                if text.identifier == "sidebar.\(tabRawValue)" {
                    text.click()
                    return
                }
            }
        }
        sleep(1)
    }

    // MARK: - Frame Capture Helpers

    private struct PageLayoutMetrics {
        let pageName: String
        let contentListFrame: CGRect?
        let appConfigHeaderFrame: CGRect?
        let appConfigPlusButtonFrame: CGRect?
        let emptyStateFrame: CGRect?
        let firstRowFrame: CGRect?
    }

    private func captureMetrics(
        pageName: String,
        contentListID: String,
        appConfigHeaderID: String,
        plusButtonID: String,
        emptyStateID: String
    ) -> PageLayoutMetrics {
        let contentList = app.descendants(matching: .any)
            .matching(identifier: contentListID).firstMatch
        let contentListFrame: CGRect? = contentList.exists ? contentList.frame : nil

        let header = app.descendants(matching: .any)
            .matching(identifier: appConfigHeaderID).firstMatch
        let headerFrame: CGRect? = header.exists ? header.frame : nil

        let plusButton = app.descendants(matching: .any)
            .matching(identifier: plusButtonID).firstMatch
        let plusFrame: CGRect? = plusButton.exists ? plusButton.frame : nil

        let emptyState = app.descendants(matching: .any)
            .matching(identifier: emptyStateID).firstMatch
        let emptyFrame: CGRect? = emptyState.exists ? emptyState.frame : nil

        var firstRowFrame: CGRect? = nil
        let rowPrefix = pageName + ".row."
        let rows = app.descendants(matching: .any)
        for i in 0..<min(rows.count, 200) {
            let el = rows.element(boundBy: i)
            if el.identifier.hasPrefix(rowPrefix) {
                firstRowFrame = el.frame
                break
            }
        }

        return PageLayoutMetrics(
            pageName: pageName,
            contentListFrame: contentListFrame,
            appConfigHeaderFrame: headerFrame,
            appConfigPlusButtonFrame: plusFrame,
            emptyStateFrame: emptyFrame,
            firstRowFrame: firstRowFrame
        )
    }

    // MARK: - Test: Section Headers Exist On All Pages

    func testAllPagesHaveAppConfigSection() throws {
        let pages: [(tab: String, headerID: String)] = [
            ("Global ENV", "globalVariable.appConfig.header"),
            ("Aliases", "aliases.appConfig.header"),
            ("Functions", "functions.appConfig.header"),
        ]

        for page in pages {
            navigateToTab(page.tab)

            let header = app.descendants(matching: .any)
                .matching(identifier: page.headerID).firstMatch
            XCTAssertTrue(
                header.waitForExistence(timeout: 3),
                "\(page.tab): App Config header with ID '\(page.headerID)' should exist"
            )
        }
    }

    func testAllPagesHavePlusButton() throws {
        let pages: [(tab: String, buttonID: String)] = [
            ("Global ENV", "globalVariable.appConfig.plusButton"),
            ("Aliases", "aliases.appConfig.plusButton"),
            ("Functions", "functions.appConfig.plusButton"),
        ]

        for page in pages {
            navigateToTab(page.tab)

            let button = app.descendants(matching: .any)
                .matching(identifier: page.buttonID).firstMatch
            XCTAssertTrue(
                button.waitForExistence(timeout: 3),
                "\(page.tab): Plus button with ID '\(page.buttonID)' should exist"
            )
        }
    }

    // MARK: - Test: Content List Frames Are Consistent

    func testContentListPositionConsistency() throws {
        let configs: [(tab: String, listID: String)] = [
            ("Global ENV", "globalVariable.contentList"),
            ("Aliases", "aliases.contentList"),
            ("Functions", "functions.contentList"),
        ]

        var frames: [(String, CGRect)] = []

        for config in configs {
            navigateToTab(config.tab)
            let list = app.descendants(matching: .any)
                .matching(identifier: config.listID).firstMatch
            if list.waitForExistence(timeout: 3) {
                frames.append((config.tab, list.frame))
            }
        }

        guard frames.count >= 2 else {
            XCTFail("Need at least 2 pages with content lists to compare, found \(frames.count)")
            return
        }

        let referenceFrame = frames[0].1
        let tolerance: CGFloat = 2.0

        for i in 1..<frames.count {
            let (pageName, frame) = frames[i]
            XCTAssertEqual(
                frame.origin.x, referenceFrame.origin.x,
                accuracy: tolerance,
                "Content list X position: '\(pageName)' (\(frame.origin.x)) should match '\(frames[0].0)' (\(referenceFrame.origin.x))"
            )
            XCTAssertEqual(
                frame.origin.y, referenceFrame.origin.y,
                accuracy: tolerance,
                "Content list Y position: '\(pageName)' (\(frame.origin.y)) should match '\(frames[0].0)' (\(referenceFrame.origin.y))"
            )
            XCTAssertEqual(
                frame.size.width, referenceFrame.size.width,
                accuracy: tolerance,
                "Content list width: '\(pageName)' (\(frame.size.width)) should match '\(frames[0].0)' (\(referenceFrame.size.width))"
            )
        }
    }

    // MARK: - Test: App Config Section Header Position Consistency

    func testAppConfigHeaderPositionConsistency() throws {
        let configs: [(tab: String, headerID: String)] = [
            ("Global ENV", "globalVariable.appConfig.header"),
            ("Aliases", "aliases.appConfig.header"),
            ("Functions", "functions.appConfig.header"),
        ]

        var frames: [(String, CGRect)] = []

        for config in configs {
            navigateToTab(config.tab)
            let header = app.descendants(matching: .any)
                .matching(identifier: config.headerID).firstMatch
            if header.waitForExistence(timeout: 3) {
                frames.append((config.tab, header.frame))
            }
        }

        guard frames.count >= 2 else {
            XCTFail("Need at least 2 pages with App Config headers, found \(frames.count)")
            return
        }

        let reference = frames[0].1
        let tolerance: CGFloat = 2.0

        for i in 1..<frames.count {
            let (pageName, frame) = frames[i]
            XCTAssertEqual(
                frame.origin.x, reference.origin.x,
                accuracy: tolerance,
                "App Config header X: '\(pageName)' (\(frame.origin.x)) vs '\(frames[0].0)' (\(reference.origin.x))"
            )
            XCTAssertEqual(
                frame.origin.y, reference.origin.y,
                accuracy: tolerance,
                "App Config header Y: '\(pageName)' (\(frame.origin.y)) vs '\(frames[0].0)' (\(reference.origin.y))"
            )
            XCTAssertEqual(
                frame.size.height, reference.size.height,
                accuracy: tolerance,
                "App Config header height: '\(pageName)' (\(frame.size.height)) vs '\(frames[0].0)' (\(reference.size.height))"
            )
            XCTAssertEqual(
                frame.size.width, reference.size.width,
                accuracy: tolerance,
                "App Config header width: '\(pageName)' (\(frame.size.width)) vs '\(frames[0].0)' (\(reference.size.width))"
            )
        }
    }

    // MARK: - Test: Plus Button Position Consistency

    func testPlusButtonPositionConsistency() throws {
        let configs: [(tab: String, buttonID: String)] = [
            ("Global ENV", "globalVariable.appConfig.plusButton"),
            ("Aliases", "aliases.appConfig.plusButton"),
            ("Functions", "functions.appConfig.plusButton"),
        ]

        var frames: [(String, CGRect)] = []

        for config in configs {
            navigateToTab(config.tab)
            let button = app.descendants(matching: .any)
                .matching(identifier: config.buttonID).firstMatch
            if button.waitForExistence(timeout: 3) {
                frames.append((config.tab, button.frame))
            }
        }

        guard frames.count >= 2 else {
            XCTFail("Need at least 2 pages with plus buttons, found \(frames.count)")
            return
        }

        let reference = frames[0].1
        let tolerance: CGFloat = 2.0

        for i in 1..<frames.count {
            let (pageName, frame) = frames[i]
            XCTAssertEqual(
                frame.origin.x, reference.origin.x,
                accuracy: tolerance,
                "Plus button X: '\(pageName)' (\(frame.origin.x)) vs '\(frames[0].0)' (\(reference.origin.x))"
            )
            XCTAssertEqual(
                frame.origin.y, reference.origin.y,
                accuracy: tolerance,
                "Plus button Y: '\(pageName)' (\(frame.origin.y)) vs '\(frames[0].0)' (\(reference.origin.y))"
            )
            XCTAssertEqual(
                frame.size.width, reference.size.width,
                accuracy: tolerance,
                "Plus button width: '\(pageName)' (\(frame.size.width)) vs '\(frames[0].0)' (\(reference.size.width))"
            )
            XCTAssertEqual(
                frame.size.height, reference.size.height,
                accuracy: tolerance,
                "Plus button height: '\(pageName)' (\(frame.size.height)) vs '\(frames[0].0)' (\(reference.size.height))"
            )
        }
    }

    // MARK: - Test: Empty State Row Position Consistency

    func testEmptyStatePositionConsistency() throws {
        let configs: [(tab: String, emptyID: String)] = [
            ("Global ENV", "globalVariable.emptyState"),
            ("Aliases", "aliases.emptyState"),
            ("Functions", "functions.emptyState"),
        ]

        var frames: [(String, CGRect)] = []

        for config in configs {
            navigateToTab(config.tab)
            let empty = app.descendants(matching: .any)
                .matching(identifier: config.emptyID).firstMatch
            if empty.waitForExistence(timeout: 2) {
                frames.append((config.tab, empty.frame))
            }
        }

        guard frames.count >= 2 else {
            return
        }

        let reference = frames[0].1
        let tolerance: CGFloat = 2.0

        for i in 1..<frames.count {
            let (pageName, frame) = frames[i]
            XCTAssertEqual(
                frame.origin.x, reference.origin.x,
                accuracy: tolerance,
                "Empty state X: '\(pageName)' (\(frame.origin.x)) vs '\(frames[0].0)' (\(reference.origin.x))"
            )
            XCTAssertEqual(
                frame.origin.y, reference.origin.y,
                accuracy: tolerance,
                "Empty state Y: '\(pageName)' (\(frame.origin.y)) vs '\(frames[0].0)' (\(reference.origin.y))"
            )
            XCTAssertEqual(
                frame.size.height, reference.size.height,
                accuracy: tolerance,
                "Empty state height: '\(pageName)' (\(frame.size.height)) vs '\(frames[0].0)' (\(reference.size.height))"
            )
        }
    }

    // MARK: - Test: Header-to-Content Spacing Consistency

    func testHeaderToContentSpacingConsistency() throws {
        let configs: [(tab: String, headerID: String, emptyID: String, rowPrefix: String)] = [
            ("Global ENV", "globalVariable.appConfig.header", "globalVariable.emptyState", "globalVariable.row."),
            ("Aliases", "aliases.appConfig.header", "aliases.emptyState", "aliases.row."),
            ("Functions", "functions.appConfig.header", "functions.emptyState", "functions.row."),
        ]

        var spacings: [(String, CGFloat)] = []

        for config in configs {
            navigateToTab(config.tab)

            let header = app.descendants(matching: .any)
                .matching(identifier: config.headerID).firstMatch
            guard header.waitForExistence(timeout: 3) else { continue }

            let headerBottom = header.frame.maxY

            var contentTop: CGFloat? = nil
            let empty = app.descendants(matching: .any)
                .matching(identifier: config.emptyID).firstMatch
            if empty.waitForExistence(timeout: 1) {
                contentTop = empty.frame.minY
            }

            if contentTop == nil {
                let rows = app.descendants(matching: .any)
                for i in 0..<min(rows.count, 200) {
                    let el = rows.element(boundBy: i)
                    if el.identifier.hasPrefix(config.rowPrefix) {
                        contentTop = el.frame.minY
                        break
                    }
                }
            }

            if let top = contentTop {
                let spacing = top - headerBottom
                spacings.append((config.tab, spacing))
            }
        }

        guard spacings.count >= 2 else { return }

        let referenceSpacing = spacings[0].1
        let tolerance: CGFloat = 4.0

        for i in 1..<spacings.count {
            let (pageName, spacing) = spacings[i]
            XCTAssertEqual(
                spacing, referenceSpacing,
                accuracy: tolerance,
                "Header-to-content spacing: '\(pageName)' (\(spacing)) vs '\(spacings[0].0)' (\(referenceSpacing))"
            )
        }
    }

    // MARK: - Test: Data Row Layout Consistency (Key Column Width)

    func testDataRowKeyColumnWidthConsistency() throws {
        let configs: [(tab: String, rowPrefix: String)] = [
            ("Global ENV", "globalVariable.row."),
            ("Aliases", "aliases.row."),
            ("Functions", "functions.row."),
        ]

        var rowFrames: [(String, CGRect)] = []

        for config in configs {
            navigateToTab(config.tab)

            let rows = app.descendants(matching: .any)
            for i in 0..<min(rows.count, 200) {
                let el = rows.element(boundBy: i)
                if el.identifier.hasPrefix(config.rowPrefix) {
                    rowFrames.append((config.tab, el.frame))
                    break
                }
            }
        }

        guard rowFrames.count >= 2 else { return }

        let reference = rowFrames[0].1
        let tolerance: CGFloat = 2.0

        for i in 1..<rowFrames.count {
            let (pageName, frame) = rowFrames[i]
            XCTAssertEqual(
                frame.origin.x, reference.origin.x,
                accuracy: tolerance,
                "Row X position: '\(pageName)' (\(frame.origin.x)) vs '\(rowFrames[0].0)' (\(reference.origin.x))"
            )
            XCTAssertEqual(
                frame.size.height, reference.size.height,
                accuracy: 6.0,
                "Row height: '\(pageName)' (\(frame.size.height)) vs '\(rowFrames[0].0)' (\(reference.size.height))"
            )
        }
    }

    // MARK: - Test: List Style Consistency (Inset Padding)

    func testListInsetPaddingConsistency() throws {
        let configs: [(tab: String, headerID: String, listID: String)] = [
            ("Global ENV", "globalVariable.appConfig.header", "globalVariable.contentList"),
            ("Aliases", "aliases.appConfig.header", "aliases.contentList"),
            ("Functions", "functions.appConfig.header", "functions.contentList"),
        ]

        var insets: [(String, CGFloat)] = []

        for config in configs {
            navigateToTab(config.tab)

            let list = app.descendants(matching: .any)
                .matching(identifier: config.listID).firstMatch
            let header = app.descendants(matching: .any)
                .matching(identifier: config.headerID).firstMatch

            guard list.waitForExistence(timeout: 3),
                  header.waitForExistence(timeout: 3) else { continue }

            let leftInset = header.frame.minX - list.frame.minX
            insets.append((config.tab, leftInset))
        }

        guard insets.count >= 2 else { return }

        let reference = insets[0].1
        let tolerance: CGFloat = 2.0

        for i in 1..<insets.count {
            let (pageName, inset) = insets[i]
            XCTAssertEqual(
                inset, reference,
                accuracy: tolerance,
                "Left inset: '\(pageName)' (\(inset)) vs '\(insets[0].0)' (\(reference))"
            )
        }
    }

    // MARK: - Test: Section Header Text Font/Height Consistency

    func testSectionHeaderHeightConsistency() throws {
        let configs: [(tab: String, headerID: String)] = [
            ("Global ENV", "globalVariable.appConfig.header"),
            ("Aliases", "aliases.appConfig.header"),
            ("Functions", "functions.appConfig.header"),
        ]

        var heights: [(String, CGFloat)] = []

        for config in configs {
            navigateToTab(config.tab)
            let header = app.descendants(matching: .any)
                .matching(identifier: config.headerID).firstMatch
            if header.waitForExistence(timeout: 3) {
                heights.append((config.tab, header.frame.size.height))
            }
        }

        guard heights.count >= 2 else { return }

        let reference = heights[0].1
        let tolerance: CGFloat = 2.0

        for i in 1..<heights.count {
            let (pageName, height) = heights[i]
            XCTAssertEqual(
                height, reference,
                accuracy: tolerance,
                "Header height: '\(pageName)' (\(height)) vs '\(heights[0].0)' (\(reference))"
            )
        }
    }

    // MARK: - Test: Collection Page Layout Matches Main Pages

    func testCollectionPageLayoutMatchesMainPages() throws {
        navigateToTab("Global ENV")

        let gvHeader = app.descendants(matching: .any)
            .matching(identifier: "globalVariable.appConfig.header").firstMatch
        guard gvHeader.waitForExistence(timeout: 3) else {
            XCTFail("Global Variable App Config header not found")
            return
        }
        let gvHeaderFrame = gvHeader.frame

        let gvList = app.descendants(matching: .any)
            .matching(identifier: "globalVariable.contentList").firstMatch
        guard gvList.waitForExistence(timeout: 3) else {
            XCTFail("Global Variable content list not found")
            return
        }
        let gvListFrame = gvList.frame

        let collectionList = app.descendants(matching: .any)
            .matching(identifier: "collection.contentList").firstMatch

        let collectionItems = app.outlines.staticTexts
        var foundCollection = false
        for i in 0..<collectionItems.count {
            let item = collectionItems.element(boundBy: i)
            if item.identifier.hasPrefix("sidebar.collection.") {
                item.click()
                foundCollection = true
                sleep(1)
                break
            }
        }

        guard foundCollection else { return }

        if collectionList.waitForExistence(timeout: 3) {
            let colListFrame = collectionList.frame
            let tolerance: CGFloat = 2.0

            XCTAssertEqual(
                colListFrame.origin.x, gvListFrame.origin.x,
                accuracy: tolerance,
                "Collection list X should match Global Variable list X"
            )
            XCTAssertEqual(
                colListFrame.origin.y, gvListFrame.origin.y,
                accuracy: tolerance,
                "Collection list Y should match Global Variable list Y"
            )
            XCTAssertEqual(
                colListFrame.size.width, gvListFrame.size.width,
                accuracy: tolerance,
                "Collection list width should match Global Variable list width"
            )
        }
    }
}
