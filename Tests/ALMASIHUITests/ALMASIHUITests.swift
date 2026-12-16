import XCTest

final class ALMASIUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments.append("--ui-testing")
        app.launchEnvironment["ALMASIH_UI_TESTING"] = "1"
        app.launch()
    }

    func testFiveMainTabsAreShown() {
        for index in 0...4 {
            let tab = app.buttons["tab_\(index)"]
            XCTAssertTrue(
                tab.waitForExistence(timeout: 15),
                "Main tab \(index) was not found"
            )
        }

        XCTAssertFalse(app.buttons["tab_5"].exists)
    }

    func testPublicStorefrontLoadsWithoutOwnerLogin() {
        let storeTab = app.buttons["tab_1"]
        XCTAssertTrue(storeTab.waitForExistence(timeout: 15))
        storeTab.tap()

        XCTAssertTrue(
            app.buttons["store_owner_access"].waitForExistence(timeout: 15),
            "Public store owner access entry was not found"
        )
    }

    func testHomeCategoryOpensMatchingStoreFilter() {
        app.buttons["home_category_games"].tap()
        XCTAssertTrue(
            app.buttons["store_category_games"].waitForExistence(timeout: 10),
            "Games category should open in the store"
        )
    }

    func testFavoritesFilterIsAvailable() {
        app.buttons["tab_1"].tap()
        let favorites = app.buttons["store_category_favorites"]
        XCTAssertTrue(favorites.waitForExistence(timeout: 15))
        favorites.tap()
        XCTAssertTrue(app.buttons["store_public_refresh"].exists)
    }
    func testOwnerLoginPanelCanBeOpened() {
        app.buttons["tab_1"].tap()
        app.buttons["store_owner_access"].tap()

        XCTAssertTrue(
            app.descendants(matching: .any)
                .matching(identifier: "store_owner_login").firstMatch
                .waitForExistence(timeout: 15),
            "Owner login action was not found"
        )
        XCTAssertTrue(app.secureTextFields["store_owner_token"].exists)
    }

    func testMonitorAndToolsTabsLoad() {
        app.buttons["tab_2"].tap()
        XCTAssertTrue(app.staticTexts["MONITOR"].waitForExistence(timeout: 10))

        app.buttons["tab_3"].tap()
        XCTAssertTrue(app.staticTexts["TOOLS"].waitForExistence(timeout: 10))
    }

    func testSettingsScreenLoads() {
        app.buttons["tab_4"].tap()
        XCTAssertTrue(
            app.descendants(matching: .any)
                .matching(identifier: "language_picker").firstMatch
                .waitForExistence(timeout: 15),
            "Language settings were not found"
        )
    }
}
