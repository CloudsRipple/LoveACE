import Foundation
import XCTest

final class VerifyHarnessUITests: XCTestCase {
    @MainActor
    private func capture(_ name: String) {
        let shot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        let dir = URL(fileURLWithPath: "/tmp/elec_sim_shots")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try? shot.pngRepresentation.write(to: dir.appendingPathComponent("\(name).png"))
    }

    @MainActor
    private func tapLabel(_ app: XCUIApplication, _ text: String, timeout: TimeInterval = 8) {
        let button = app.buttons[text].firstMatch
        if button.waitForExistence(timeout: timeout) {
            button.tap()
            return
        }
        let staticText = app.staticTexts[text].firstMatch
        XCTAssertTrue(staticText.waitForExistence(timeout: 3), "Expected element '\(text)' to exist")
        staticText.tap()
    }

    /// Reproduces the original bug on the pre-fix ElectricityView inside MoreView's outer NavigationStack.
    @MainActor
    func testBeforeFix_iPhoneMoreNestedFlow() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--mode=iphone-more"]
        app.launch()

        tapLabel(app, "宿舍电费")
        XCTAssertTrue(app.staticTexts["龙湖东校区 1栋"].waitForExistence(timeout: 8), "Buildings should load")
        capture("before_01_buildings")

        tapLabel(app, "龙湖东校区 1栋")
        XCTAssertTrue(app.staticTexts["3层"].waitForExistence(timeout: 8), "Floors should load")
        capture("before_02_floors")

        tapLabel(app, "3层")
        XCTAssertTrue(app.staticTexts["301室"].waitForExistence(timeout: 8), "Rooms should load")
        capture("before_03_rooms")

        tapLabel(app, "301室")
        Thread.sleep(forTimeInterval: 2.5)
        capture("before_04_after_tap_room")

        let stuckOnRoomPicker = app.navigationBars["选择房间"].exists || app.staticTexts["301室"].exists
        let reachedBalance = app.buttons["更换房间"].exists || app.staticTexts["128.5"].exists
        print("BEFORE_FIX_RESULT: stuckOnRoomPicker=\(stuckOnRoomPicker) reachedBalance=\(reachedBalance)")
    }

    /// Strictly verifies the fixed ElectricityView inside MoreView's outer NavigationStack.
    @MainActor
    func testAfterFix_iPhoneMoreNestedFlow() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--mode=iphone-more"]
        app.launch()

        tapLabel(app, "宿舍电费")
        XCTAssertTrue(app.staticTexts["龙湖东校区 1栋"].waitForExistence(timeout: 8), "Buildings should load")
        capture("after_iphone_01_buildings")

        tapLabel(app, "龙湖东校区 1栋")
        XCTAssertTrue(app.buttons["取消"].waitForExistence(timeout: 8), "Sheet should show Cancel button")
        XCTAssertTrue(app.staticTexts["3层"].waitForExistence(timeout: 8), "Sheet should load floors")
        capture("after_iphone_02_sheet_floors")

        tapLabel(app, "3层")
        XCTAssertTrue(app.staticTexts["301室"].waitForExistence(timeout: 8), "Sheet should push rooms")
        capture("after_iphone_03_sheet_rooms")

        tapLabel(app, "301室")
        XCTAssertTrue(app.buttons["更换房间"].waitForExistence(timeout: 8), "Should dismiss sheet and show bound room view")
        XCTAssertTrue(app.staticTexts["128.5"].waitForExistence(timeout: 8), "Should load electricity balance 128.5")
        XCTAssertTrue(app.staticTexts["龙湖东校区 1栋 3层 301室"].waitForExistence(timeout: 5), "Should display bound room name")
        XCTAssertFalse(app.navigationBars["选择房间"].exists, "Room picker navigation bar should be dismissed")
        capture("after_iphone_04_bound_balance")

        // Verify re-selecting a room also works cleanly
        tapLabel(app, "更换房间")
        XCTAssertTrue(app.staticTexts["选择宿舍房间"].waitForExistence(timeout: 8), "Should return to unbound screen")
        tapLabel(app, "龙湖东校区 2栋")
        XCTAssertTrue(app.buttons["取消"].waitForExistence(timeout: 8), "Should present sheet again")
        XCTAssertTrue(app.staticTexts["3层"].waitForExistence(timeout: 8), "Should load floors for building 2")
        capture("after_iphone_05_reselect_sheet")

        tapLabel(app, "取消")
        XCTAssertTrue(app.staticTexts["选择宿舍房间"].waitForExistence(timeout: 5), "Cancel should dismiss sheet cleanly")
        capture("after_iphone_06_after_cancel")
    }

    /// Strictly verifies the fixed ElectricityView without an outer NavigationStack (iPad sidebar layout).
    @MainActor
    func testAfterFix_SidebarUnnestedFlow() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--mode=ipad-sidebar"]
        app.launch()

        XCTAssertTrue(app.staticTexts["龙湖东校区 1栋"].waitForExistence(timeout: 8), "Buildings should load")
        tapLabel(app, "龙湖东校区 1栋")
        XCTAssertTrue(app.staticTexts["3层"].waitForExistence(timeout: 8), "Floors should load in sheet")
        tapLabel(app, "3层")
        XCTAssertTrue(app.staticTexts["301室"].waitForExistence(timeout: 8), "Rooms should load in sheet")
        tapLabel(app, "301室")

        XCTAssertTrue(app.buttons["更换房间"].waitForExistence(timeout: 8), "Sidebar mode should bind and dismiss sheet")
        XCTAssertTrue(app.staticTexts["128.5"].waitForExistence(timeout: 8), "Sidebar mode should display balance 128.5")
        capture("after_sidebar_01_bound_balance")
    }
}
