
import XCTest

final class ALMASIUITests: XCTestCase {

    private var app: XCUIApplication!

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app = XCUIApplication()
        app.launch()
    }

    private func continueToApp() {
        let continueButton = app.buttons["welcome_continue"]
        XCTAssertTrue(continueButton.waitForExistence(timeout: 15))
        continueButton.tap()
        XCTAssertTrue(app.buttons["tab_0"].waitForExistence(timeout: 15))
    }

    func testWelcomeScreenShowsDeveloperAndContactLinks() {
        XCTAssertTrue(app.staticTexts["welcome_developer_name"].waitForExistence(timeout: 15))
        let instagramLink = app.descendants(matching: .any)
            .matching(identifier: "welcome_instagram").firstMatch
        let telegramLink = app.descendants(matching: .any)
            .matching(identifier: "welcome_telegram").firstMatch
        let whatsappLink = app.descendants(matching: .any)
            .matching(identifier: "welcome_whatsapp").firstMatch

        XCTAssertTrue(instagramLink.waitForExistence(timeout: 15))
        XCTAssertTrue(telegramLink.waitForExistence(timeout: 15))
        XCTAssertTrue(whatsappLink.waitForExistence(timeout: 15))

        let continueButton = app.buttons["welcome_continue"]
        XCTAssertTrue(continueButton.exists)
        continueButton.tap()
        XCTAssertTrue(app.buttons["tab_0"].waitForExistence(timeout: 15))
    }

    func testAllMainTabsAreReachable() {
        continueToApp()
        for index in 0...2 {
            let tab = app.buttons["tab_\(index)"]

            XCTAssertTrue(
                tab.waitForExistence(timeout: 15),
                "Main tab \(index) was not found"
            )

            tab.tap()
        }
    }

    func testEveryModuleOpensAndReturns() {
        continueToApp()
        let settingsTab = app.buttons["tab_1"]
        XCTAssertTrue(settingsTab.waitForExistence(timeout: 15))
        settingsTab.tap()
        let modulesEntry = app.buttons["settings_section_modules"]
        XCTAssertTrue(modulesEntry.waitForExistence(timeout: 15))
        modulesEntry.tap()

        for index in 0...4 {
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

    func testEveryToolOpensAndReturns() {
        continueToApp()
        let settingsTab = app.buttons["tab_1"]
        XCTAssertTrue(settingsTab.waitForExistence(timeout: 15))
        settingsTab.tap()
        let toolsEntry = app.buttons["settings_section_tools"]
        XCTAssertTrue(toolsEntry.waitForExistence(timeout: 15))
        toolsEntry.tap()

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
        continueToApp()
        let settingsTab = app.buttons["tab_1"]
        XCTAssertTrue(settingsTab.waitForExistence(timeout: 15))
        settingsTab.tap()
        let toolsEntry = app.buttons["settings_section_tools"]
        XCTAssertTrue(toolsEntry.waitForExistence(timeout: 15))
        toolsEntry.tap()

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
        continueToApp()
        let settingsTab = app.buttons["tab_1"]

        XCTAssertTrue(settingsTab.waitForExistence(timeout: 15))
        settingsTab.tap()

        let arabic = app.segmentedControls.buttons["العربية"]

        XCTAssertTrue(arabic.waitForExistence(timeout: 15))
        arabic.tap()

        let monitorEntry = app.buttons["settings_section_monitor"]
        XCTAssertTrue(monitorEntry.waitForExistence(timeout: 15))
        monitorEntry.tap()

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

        let closeMonitor = app.buttons["settings_destination_close"]
        XCTAssertTrue(closeMonitor.waitForExistence(timeout: 15))
        closeMonitor.tap()

        let english = app.segmentedControls.buttons["English"]

        XCTAssertTrue(english.waitForExistence(timeout: 15))
        english.tap()

        let englishMonitorEntry = app.buttons["settings_section_monitor"]
        XCTAssertTrue(englishMonitorEntry.waitForExistence(timeout: 15))
        englishMonitorEntry.tap()

        XCTAssertTrue(
            app.staticTexts["Device Status Monitor"]
                .waitForExistence(timeout: 15)
        )
    }

    func testDiagnosticsTabLoads() {
        continueToApp()
        let settingsTab = app.buttons["tab_1"]
        XCTAssertTrue(settingsTab.waitForExistence(timeout: 15))
        settingsTab.tap()

        let diagnosticsEntry = app.buttons["settings_section_diagnostics"]
        XCTAssertTrue(diagnosticsEntry.waitForExistence(timeout: 15))
        diagnosticsEntry.tap()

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

    func testStoreTabLoads() {
        continueToApp()
        let storeTab = app.buttons["tab_2"]

        XCTAssertTrue(
            storeTab.waitForExistence(timeout: 15),
            "Store tab was not found"
        )

        storeTab.tap()

        XCTAssertTrue(
            app.staticTexts["store_membership_title"].waitForExistence(timeout: 15),
            "Invitation-only membership screen was not found"
        )

        XCTAssertTrue(
            app.textFields["store_invitation_code"].exists,
            "Invitation code field was not found"
        )

        let activateButton = app.buttons["store_invitation_activate"]
        XCTAssertTrue(activateButton.exists, "Membership activation button was not found")
        XCTAssertFalse(activateButton.isEnabled, "Activation must require an invitation code")
    }

}
