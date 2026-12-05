
import XCTest

final class ALMASIUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app = XCUIApplication()
        app.launch()
    }

    func testAllMainTabsAreReachable() {
        for index in 0...5 {
            let tab = app.buttons["tab_\(index)"]
            XCTAssertTrue(tab.waitForExistence(timeout: 10))
            tab.tap()
        }
    }

    func testEveryModuleOpensAndReturns() {
        app.buttons["tab_1"].tap()

        for index in 0...4 {
            let module = app.buttons["module_button_\(index)"]
            XCTAssertTrue(module.waitForExistence(timeout: 10))
            module.tap()

            let back = app.navigationBars.buttons.firstMatch
            XCTAssertTrue(back.waitForExistence(timeout: 10))
            back.tap()

            XCTAssertTrue(module.waitForExistence(timeout: 10))
        }
    }

    func testEveryToolOpensAndReturns() {
        app.buttons["tab_3"].tap()

        for index in 0...4 {
            let tool = app.buttons["tool_button_\(index)"]
            XCTAssertTrue(tool.waitForExistence(timeout: 10))
            tool.tap()

            let back = app.navigationBars.buttons.firstMatch
            XCTAssertTrue(back.waitForExistence(timeout: 10))
            back.tap()

            XCTAssertTrue(tool.waitForExistence(timeout: 10))
        }
    }

    func testNetworkCheckReturnsAResult() {
        app.buttons["tab_3"].tap()

        let networkTool = app.buttons["tool_button_0"]
        XCTAssertTrue(networkTool.waitForExistence(timeout: 10))
        networkTool.tap()

        let networkStatus = app.descendants(matching: .any)
            .matching(identifier: "network_status").firstMatch

        let internetStatus = app.descendants(matching: .any)
            .matching(identifier: "network_internet_status").firstMatch

        let responseTime = app.descendants(matching: .any)
            .matching(identifier: "network_response_time").firstMatch

        let checkButton = app.buttons["network_check_button"]

        XCTAssertTrue(networkStatus.waitForExistence(timeout: 10))
        XCTAssertTrue(internetStatus.waitForExistence(timeout: 10))
        XCTAssertTrue(responseTime.waitForExistence(timeout: 10))
        XCTAssertTrue(checkButton.waitForExistence(timeout: 10))

        XCTAssertFalse(internetStatus.label.isEmpty)
        XCTAssertNotEqual(internetStatus.label, "—")
        XCTAssertNotEqual(internetStatus.label, "جاري الفحص...")
        XCTAssertNotEqual(internetStatus.label, "Checking...")

        checkButton.tap()

        XCTAssertTrue(checkButton.exists)
        XCTAssertTrue(networkStatus.exists)
        XCTAssertTrue(responseTime.exists)
    }

    func testMonitorInformationAndLanguageSwitch() {
        // Settings is tab 5
        app.buttons["tab_5"].tap()

        let arabic = app.segmentedControls.buttons["العربية"]
        XCTAssertTrue(arabic.waitForExistence(timeout: 10))
        arabic.tap()

        // Monitor is tab 2
        app.buttons["tab_2"].tap()

        XCTAssertTrue(
            app.staticTexts["مراقبة حالة الجهاز"]
                .waitForExistence(timeout: 10)
        )

        let identifiers = [
            "monitor_battery_level",
            "monitor_battery_state",
            "monitor_device",
            "monitor_system"
        ]

        for identifier in identifiers {
            let element = app.descendants(matching: .any)
                .matching(identifier: identifier).firstMatch
            XCTAssertTrue(element.waitForExistence(timeout: 10))
        }

        app.buttons["tab_5"].tap()

        let english = app.segmentedControls.buttons["English"]
        XCTAssertTrue(english.waitForExistence(timeout: 10))
        english.tap()

        app.buttons["tab_2"].tap()

        XCTAssertTrue(
            app.staticTexts["Device Status Monitor"]
                .waitForExistence(timeout: 10)
        )
    }

    func testSettingsTabLoads() {
        // Settings is tab 5, after adding Diagnostics
        app.buttons["tab_5"].tap()

        XCTAssertTrue(
            app.staticTexts["SETTINGS"].waitForExistence(timeout: 10)
        )
    }

    func testDiagnosticsTabLoads() {
        // Diagnostics is tab 4
        app.buttons["tab_4"].tap()

        XCTAssertTrue(
            app.staticTexts["SYSTEM DIAGNOSTICS"]
                .waitForExistence(timeout: 10)
        )

        let startButton = app.buttons[
            matching: .button,
            identifier: ""
        ].firstMatch

        XCTAssertTrue(startButton.exists)
    }
}
