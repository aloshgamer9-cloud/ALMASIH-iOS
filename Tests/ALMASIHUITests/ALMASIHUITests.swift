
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

            XCTAssertTrue(
                tab.waitForExistence(timeout: 15),
                "Main tab \(index) was not found"
            )

            tab.tap()
        }
    }

    func testEveryModuleOpensAndReturns() {
        let modulesTab = app.buttons["tab_1"]

        XCTAssertTrue(
            modulesTab.waitForExistence(timeout: 15),
            "Modules tab was not found"
        )

        modulesTab.tap()

        for index in 0...5 {
            let module = app.buttons["module_button_\(index)"]

            XCTAssertTrue(
                module.waitForExistence(timeout: 15),
                "Module button \(index) was not found"
            )

            module.tap()

            let back = app.navigationBars.buttons.firstMatch

            XCTAssertTrue(
                back.waitForExistence(timeout: 15),
                "Back button for module \(index) was not found"
            )

            back.tap()

            XCTAssertTrue(module.waitForExistence(timeout: 15))
        }
    }


    func testSHEEENPanelCounterControls() {
        let modulesTab = app.buttons["tab_1"]
        XCTAssertTrue(modulesTab.waitForExistence(timeout: 15))
        modulesTab.tap()

        let sheeen = app.buttons["module_button_5"]
        XCTAssertTrue(sheeen.waitForExistence(timeout: 15))
        sheeen.tap()

        let add = app.buttons["sheeen_counter_add"]
        let reset = app.buttons["sheeen_counter_reset"]
        let count = app.staticTexts["sheeen_demo_count"]
        XCTAssertTrue(add.waitForExistence(timeout: 15))
        XCTAssertTrue(reset.exists)
        XCTAssertTrue(count.exists)

        add.tap()
        XCTAssertEqual(count.label, "1")
        reset.tap()
        XCTAssertEqual(count.label, "0")
    }

    func testEveryToolOpensAndReturns() {
        let toolsTab = app.buttons["tab_3"]

        XCTAssertTrue(toolsTab.waitForExistence(timeout: 15))
        toolsTab.tap()

        for index in 0...4 {
            let tool = app.buttons["tool_button_\(index)"]

            XCTAssertTrue(
                tool.waitForExistence(timeout: 15),
                "Tool button \(index) was not found"
            )

            tool.tap()

            let back = app.navigationBars.buttons.firstMatch

            XCTAssertTrue(
                back.waitForExistence(timeout: 15),
                "Back button for tool \(index) was not found"
            )

            back.tap()

            XCTAssertTrue(tool.waitForExistence(timeout: 15))
        }
    }

    func testNetworkCheckReturnsAResult() {
        let toolsTab = app.buttons["tab_3"]

        XCTAssertTrue(toolsTab.waitForExistence(timeout: 15))
        toolsTab.tap()

        let networkTool = app.buttons["tool_button_0"]

        XCTAssertTrue(
            networkTool.waitForExistence(timeout: 15)
        )

        networkTool.tap()

        let networkStatus = app.descendants(matching: .any)
            .matching(identifier: "network_status").firstMatch

        let internetStatus = app.descendants(matching: .any)
            .matching(identifier: "network_internet_status").firstMatch

        let responseTime = app.descendants(matching: .any)
            .matching(identifier: "network_response_time").firstMatch

        let networkCheckButton = app.buttons["network_check_button"]
        let speedTestButton = app.buttons["speed_test_button"]

        XCTAssertTrue(networkStatus.waitForExistence(timeout: 15))
        XCTAssertTrue(internetStatus.waitForExistence(timeout: 15))
        XCTAssertTrue(responseTime.waitForExistence(timeout: 15))
        XCTAssertTrue(networkCheckButton.waitForExistence(timeout: 15))
        XCTAssertTrue(speedTestButton.waitForExistence(timeout: 15))

        networkCheckButton.tap()

        let resultPredicate = NSPredicate(
            format: "label != '' AND label != '—' AND label != 'جاري الفحص...' AND label != 'Checking...'"
        )

        let resultExpectation = XCTNSPredicateExpectation(
            predicate: resultPredicate,
            object: internetStatus
        )

        let result = XCTWaiter.wait(
            for: [resultExpectation],
            timeout: 30
        )

        XCTAssertEqual(
            result,
            .completed,
            "Internet check did not return a result"
        )

        XCTAssertTrue(networkStatus.exists)
        XCTAssertTrue(responseTime.exists)
        XCTAssertTrue(speedTestButton.exists)
    }

    func testMonitorInformationAndLanguageSwitch() {
        let settingsTab = app.buttons["tab_5"]

        XCTAssertTrue(settingsTab.waitForExistence(timeout: 15))
        settingsTab.tap()

        let arabic = app.segmentedControls.buttons["العربية"]

        XCTAssertTrue(arabic.waitForExistence(timeout: 15))
        arabic.tap()

        let monitorTab = app.buttons["tab_2"]

        XCTAssertTrue(monitorTab.waitForExistence(timeout: 15))
        monitorTab.tap()

        XCTAssertTrue(
            app.staticTexts["مراقبة حالة الجهاز"]
                .waitForExistence(timeout: 15)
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

            XCTAssertTrue(
                element.waitForExistence(timeout: 15),
                "Monitor element \(identifier) was not found"
            )
        }

        XCTAssertTrue(settingsTab.waitForExistence(timeout: 15))
        settingsTab.tap()

        let english = app.segmentedControls.buttons["English"]

        XCTAssertTrue(english.waitForExistence(timeout: 15))
        english.tap()

        XCTAssertTrue(monitorTab.waitForExistence(timeout: 15))
        monitorTab.tap()

        XCTAssertTrue(
            app.staticTexts["Device Status Monitor"]
                .waitForExistence(timeout: 15)
        )
    }

    func testDiagnosticsTabLoads() {
        let diagnosticsTab = app.buttons["tab_4"]

        XCTAssertTrue(
            diagnosticsTab.waitForExistence(timeout: 15),
            "Diagnostics tab was not found"
        )

        diagnosticsTab.tap()

        let englishTitle = app.staticTexts["SYSTEM DIAGNOSTICS"]
        let arabicTitle = app.staticTexts["تشخيص النظام"]

        let titleExists =
            englishTitle.waitForExistence(timeout: 3) ||
            arabicTitle.waitForExistence(timeout: 15)

        XCTAssertTrue(
            titleExists,
            "Diagnostics title was not found in either language"
        )
    }

    func testSHEEENPanelShowsTitleAndRoomNoteField() {
        let modulesTab = app.buttons["tab_1"]
        XCTAssertTrue(modulesTab.waitForExistence(timeout: 15))
        modulesTab.tap()

        let sheeen = app.buttons["module_button_5"]
        XCTAssertTrue(sheeen.waitForExistence(timeout: 15))
        sheeen.tap()

        XCTAssertTrue(app.staticTexts["SHEEEN MODULE"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "sheeen_room_note").firstMatch.waitForExistence(timeout: 15))
    }
}
