import XCTest

final class ALMASIUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app = XCUIApplication()
        app.launch()
    }

    func testOnlyHomeStoreAndSettingsTabsAreShown() {
        for index in 0...2 {
            let tab = app.buttons["tab_\(index)"]
            XCTAssertTrue(
                tab.waitForExistence(timeout: 15),
                "Main tab \(index) was not found"
            )
            tab.tap()
        }

        XCTAssertFalse(app.buttons["tab_3"].exists)
        XCTAssertFalse(app.buttons["tab_4"].exists)
        XCTAssertFalse(app.buttons["tab_5"].exists)
        XCTAssertFalse(app.buttons["tab_6"].exists)
    }

    func testPrivateStoreOwnerLoginScreenLoads() {
        let storeTab = app.buttons["tab_1"]
        XCTAssertTrue(storeTab.waitForExistence(timeout: 15))
        storeTab.tap()

        XCTAssertTrue(
            app.buttons["store_owner_login"].waitForExistence(timeout: 15),
            "Private store owner login button was not found"
        )

        XCTAssertTrue(app.secureTextFields["store_owner_token"].exists)
    }

    func testSettingsScreenLoads() {
        let settingsTab = app.buttons["tab_2"]
        XCTAssertTrue(settingsTab.waitForExistence(timeout: 15))
        settingsTab.tap()

        XCTAssertTrue(
            app.descendants(matching: .any)
                .matching(identifier: "language_picker").firstMatch
                .waitForExistence(timeout: 15),
            "Language settings were not found"
        )
    }
}
