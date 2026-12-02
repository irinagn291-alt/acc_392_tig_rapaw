import XCTest

final class StudioUITests: XCTestCase {
    @MainActor
    func testOnboardingMorphsBothWaysAndPersists() {
        continueAfterFailure = false
        let app = makeApp()
        app.launch()
        let title = app.staticTexts["introTitle"]
        XCTAssertEqual(app.staticTexts["brandTitle"].label, "Tig Rapaw")
        XCTAssertEqual(title.label, "A tiger made of paper")
        let art = app.descendants(matching: .any)["introArtwork"].firstMatch
        XCTAssertTrue(art.isHittable)
        attach("Introduction paper tiger", app)

        XCTContext.runActivity(named: "Morphing demonstration") { _ in
            swipeArt(art, forwards: true)
            XCTAssertEqual(title.label, "A shadow grows")
            attach("Introduction growing shadow", app)
            swipeArt(art, forwards: false)
            XCTAssertEqual(title.label, "A tiger made of paper")
            app.buttons["introNext"].tap()
            XCTAssertEqual(title.label, "A shadow grows")
            app.buttons["introNext"].tap()
            XCTAssertEqual(title.label, "The curtain opens")
            attach("Introduction curtain", app)
            app.buttons["introNext"].tap()
            XCTAssertTrue(app.images["stagePreview"].waitForExistence(timeout: 8))
            moveTiger(app)
        }

        app.terminate()
        app.launch()
        XCTAssertTrue(app.images["stagePreview"].waitForExistence(timeout: 5))
        XCTAssertFalse(title.exists)
    }

    @MainActor
    func testPuppetTheatreAfterSkippingAndDenyingMicrophone() throws {
        continueAfterFailure = false
        let app = makeApp()
        app.launch()
        let skip = app.buttons["introSkip"]
        XCTAssertTrue(skip.waitForExistence(timeout: 6))
        skip.tap()
        let preview = app.images["stagePreview"]
        XCTAssertTrue(preview.waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["brandTitle"].label, "Tig Rapaw")
        attach("Theatre after skipping introduction", app)

        app.terminate()
        app.launch()
        XCTAssertTrue(preview.waitForExistence(timeout: 5))
        XCTAssertFalse(skip.exists)
        app.buttons["Stories"].tap()
        app.buttons["stageFeatured"].tap()
        let start = app.buttons["Start a new play"].firstMatch
        XCTAssertTrue(start.waitForExistence(timeout: 6))
        start.tap()
        XCTAssertTrue(app.staticTexts["The Lantern Seed"].waitForExistence(timeout: 6))
        attach("Theatre entrance", app)

        let editor = app.scrollViews["editorScroll"]
        let inspector = app.scrollViews["inspectorScroll"].exists ? app.scrollViews["inspectorScroll"] : editor
        let stage = app.scrollViews["stageScroll"].exists ? app.scrollViews["stageScroll"] : editor
        let record = app.buttons["recordVoice"]
        for _ in 0..<12 where !record.isHittable { scroll(inspector, towardTop: false) }
        XCTAssertTrue(record.isHittable)
        record.tap()

        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let deny = springboard.buttons.containing(NSPredicate(format: "label IN %@", ["Don’t Allow", "Don't Allow"])).firstMatch
        if deny.waitForExistence(timeout: 5) {
            let title = springboard.staticTexts.containing(
                NSPredicate(format: "label CONTAINS %@ AND label CONTAINS[c] %@", "Tig Rapaw", "microphone")
            ).firstMatch
            XCTAssertTrue(title.exists)
            deny.tap()
        }
        let notice = app.alerts.firstMatch
        XCTAssertTrue(notice.waitForExistence(timeout: 7))
        XCTAssertTrue(notice.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", "Microphone access is off")).firstMatch.exists)
        notice.buttons["OK"].tap()

        // Return to the top of the editor so the capture includes the full stage.
        if inspector == editor {
            for _ in 0..<12 where !app.staticTexts["The Lantern Seed"].isHittable { scroll(stage, towardTop: true) }
        }
        let title = app.textFields["sceneTitle"]
        for _ in 0..<8 where !title.isHittable { scroll(stage, towardTop: true) }
        XCTAssertTrue(title.isHittable)
        let originalTitle = try XCTUnwrap(title.value as? String)
        title.coordinate(withNormalizedOffset: CGVector(dx: 0.96, dy: 0.5)).tap()
        title.typeText(" glows\n")
        XCTAssertEqual(title.value as? String, originalTitle + " glows")
        XCTAssertEqual(preview.value as? String, originalTitle + " glows")
        let rose = app.buttons["lamp-rose"]
        rose.tap()
        XCTAssertTrue(rose.isSelected)

        app.buttons["case-2"].tap()
        XCTAssertTrue(app.buttons["puppetPin-2"].exists)
        moveTiger(app, toLeft: true)
        attach("Theatre live edit", app)

        app.buttons["film-1"].tap()
        app.buttons["lamp-moon"].tap()
        app.buttons["film-0"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "1:00")).firstMatch.exists)
        app.buttons["export"].tap()
        let share = app.buttons["shareMovie"]
        XCTAssertTrue(share.waitForExistence(timeout: 120))
        XCTAssertTrue(share.isHittable)
        attach("Theatre finished movie", app)

        app.buttons["Journal"].tap()
        XCTAssertTrue(app.staticTexts["Creative journal"].exists)
        XCTAssertTrue(app.staticTexts["The Lantern Seed"].exists)
        XCTAssertTrue(app.staticTexts["1:00"].exists)
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "On-screen titles")).firstMatch.exists)
        attach("Theatre journal", app)

        app.terminate()
        app.launch()
        app.buttons["Journal"].tap()
        XCTAssertTrue(app.staticTexts["1:00"].exists)

        app.terminate()
        for (locale, title) in [("de-DE", "Der Laternensamen"), ("ja-JP", "ランタンの種"), ("es-MX", "The Lantern Seed")] {
            let localized = makeApp(locale: locale)
            localized.launch()
            XCTAssertEqual(localized.staticTexts["brandTitle"].label, "Tig Rapaw")
            localized.buttons["Stories"].tap()
            XCTAssertTrue(localized.staticTexts[title].firstMatch.waitForExistence(timeout: 7))
            if locale != "es-MX" { attach("Stories " + locale, localized) }
            localized.terminate()
        }

    }

    @MainActor
    func testSystemAppSettingsBrand() {
        continueAfterFailure = false
        let app = makeApp()
        app.launch()
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.launch()

        let apps = settings.buttons["com.apple.settings.apps"].firstMatch
        for _ in 0..<6 where !apps.isHittable { settings.collectionViews.firstMatch.swipeUp() }
        XCTAssertTrue(apps.isHittable)
        apps.tap()

        let nameInSettings = settings.staticTexts["Tig Rapaw"].firstMatch
        for _ in 0..<8 where !nameInSettings.isHittable {
            settings.collectionViews.allElementsBoundByIndex.last?.swipeUp()
        }
        XCTAssertTrue(nameInSettings.isHittable)
        XCTAssertEqual(nameInSettings.label, "Tig Rapaw")
        attach("Tig Rapaw in Settings", settings)
        nameInSettings.tap()
        let title = settings.navigationBars["Tig Rapaw"].firstMatch
        if title.waitForExistence(timeout: 4) {
            attach("Tig Rapaw app settings", settings)
        }
    }

    @MainActor
    private func moveTiger(_ app: XCUIApplication, toLeft: Bool = false) {
        let pin = app.buttons["puppetPin-0"]
        XCTAssertTrue(pin.isHittable)
        let relative = app.coordinate(withNormalizedOffset: .zero)
        let before = pin.frame.midX
        let horizontal = toLeft ? -35.0 : 35.0
        let lift = relative.withOffset(CGVector(dx: pin.frame.midX + horizontal, dy: pin.frame.midY - 15))
        pin.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.04, thenDragTo: lift, withVelocity: .slow, thenHoldForDuration: 0.15)
        let change = pin.frame.midX - before
        XCTAssertGreaterThan(toLeft ? -change : change, 15)
    }

    @MainActor
    private func makeApp(locale: String = "en-US") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-TigRapawSilentQA", "-AppleLanguages", "(\(locale))", "-AppleLocale",
                                locale.replacingOccurrences(of: "-", with: "_")]
        return app
    }

    @MainActor
    private func swipeArt(_ art: XCUIElement, forwards: Bool) {
        let start = art.coordinate(withNormalizedOffset: CGVector(dx: forwards ? 0.80 : 0.21, dy: 0.52))
        let end = art.coordinate(withNormalizedOffset: CGVector(dx: forwards ? 0.21 : 0.80, dy: 0.52))
        start.press(forDuration: 0.12, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.24)
    }

    @MainActor
    private func scroll(_ view: XCUIElement, towardTop: Bool) {
        let start = view.coordinate(withNormalizedOffset: CGVector(dx: 0.07, dy: towardTop ? 0.38 : 0.68))
        let end = view.coordinate(withNormalizedOffset: CGVector(dx: 0.07, dy: towardTop ? 0.68 : 0.38))
        start.press(forDuration: 0.02, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.15)
    }

    @MainActor
    private func attach(_ name: String, _ app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
