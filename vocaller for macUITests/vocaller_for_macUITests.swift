//
//  vocaller_for_macUITests.swift
//  vocaller for macUITests
//
//  Created by Otman KHANOUBAS on 30/11/2026.
//

import Testing
import XCUIAutomation

@MainActor
struct vocaller_for_macUITests {
    let app = XCUIApplication()

    init() {
        // UI tests must launch the application that they test.
        app.launch()
    }

    @Test func example() {
        // Use APIs like `#expect(...)` to check expected conditions.

        // XCUIAutomation Documentation
        // https://developer.apple.com/documentation/xcuiautomation

        // Swift Testing Documentation
        // https://developer.apple.com/documentation/testing
    }

}
