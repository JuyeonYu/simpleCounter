//
//  CounterUITests.swift
//  MultiCounterUITests
//
//  PR마다 시뮬레이터에서 사람이 하는 주요 동작을 그대로 눌러 본다.
//  구매, 진동, 위젯, 제어 센터, 애플워치는 직접 확인한다
//

import XCTest

final class CounterUITests: XCTestCase {
  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  /// 탭하면 세고, 모드 버튼은 + → − → 초기화로 돈다. 초기화하면 다시 세기로 돌아온다
  @MainActor
  func testCountsUpDownAndResets() throws {
    let app = launchApp()
    expectValue(0, in: app)

    for _ in 0..<3 { tapNumber(in: app) }
    expectValue(3, in: app)

    current("counter.mode", in: app).tap()
    tapNumber(in: app)
    expectValue(2, in: app)

    current("counter.mode", in: app).tap()
    tapNumber(in: app)
    expectValue(0, in: app)

    tapNumber(in: app)
    expectValue(1, in: app)
  }

  /// 초기화한 직후에는 되돌릴 수 있다
  @MainActor
  func testUndoesReset() throws {
    let app = launchApp()
    for _ in 0..<3 { tapNumber(in: app) }
    reset(in: app)
    expectValue(0, in: app)

    current("counter.undo", in: app).tap()
    expectValue(3, in: app)
    expect("되돌리기 버튼이 사라짐", in: app) { self.visible("counter.undo", in: app) == nil }
  }

  /// 초기화 모드로 둔 채 옆 카운터로 넘겨도, 거기서 누르면 값이 지워지지 않고 세진다
  @MainActor
  func testResetModeDoesNotFollowToNextCounter() throws {
    let app = launchApp()
    tapNumber(in: app)
    expectValue(1, in: app)
    app.swipeLeft()
    expectValue(0, in: app)
    for _ in 0..<2 { tapNumber(in: app) }
    expectValue(2, in: app)

    app.swipeRight()
    expectValue(1, in: app)
    for _ in 0..<2 { current("counter.mode", in: app).tap() }
    app.swipeLeft()
    expectValue(2, in: app)
    tapNumber(in: app)
    expectValue(3, in: app)
  }

  /// 길게 누르면 계속 세고, 손을 떼면 멈춘다
  @MainActor
  func testLongPressKeepsCountingUntilReleased() throws {
    let app = launchApp()
    current("counter.value", in: app).press(forDuration: 2.5)

    let stopped = value(in: app)
    XCTAssertGreaterThan(stopped, 3, "길게 눌러도 연속으로 세지 않음")
    RunLoop.current.run(until: Date().addingTimeInterval(1))
    XCTAssertEqual(value(in: app), stopped, "손을 뗐는데 계속 셈")
  }

  /// 카운터마다 숫자와 이름이 따로 저장되고, 앱을 껐다 켜도 남는다
  @MainActor
  func testCountersKeepValuesAndLabelAfterRelaunch() throws {
    let app = launchApp()
    for _ in 0..<2 { tapNumber(in: app) }
    expectValue(2, in: app)

    app.swipeLeft()
    expectValue(0, in: app)
    tapNumber(in: app)
    expectValue(1, in: app)
    currentLabelField(in: app).tap()
    currentLabelField(in: app).typeText("Laps\n")
    expect("이름이 Laps", in: app) { self.currentLabelField(in: app).value as? String == "Laps" }

    app.terminate()
    app.launchEnvironment["UITEST_RESET"] = nil
    app.launch()

    expectValue(2, in: app)
    app.swipeLeft()
    expectValue(1, in: app)
    XCTAssertEqual(currentLabelField(in: app).value as? String, "Laps")
  }

  /// 무료 한도(3개)를 넘겨 추가하면 Pro 화면이 열리고, 닫으면 돌아온다
  @MainActor
  func testAddingPastFreeLimitOpensPaywall() throws {
    let app = launchApp()
    goToAddPage(swipes: 3, in: app)
    app.buttons["counter.add"].tap()

    let title = app.staticTexts["count!! Pro"]
    expect("Pro 화면", in: app) { title.exists }
    XCTAssertTrue(app.buttons["Restore Purchases"].exists)
    app.buttons["Close"].tap()
    expect("Pro 화면이 닫힘", in: app) { !title.exists && app.buttons["counter.add"].isHittable }
  }

  /// Pro는 네 번째 카운터를 추가할 수 있고, 진동 아이콘을 길게 눌러 지울 수 있다
  @MainActor
  func testProAddsAndDeletesCounter() throws {
    let app = launchApp(arguments: ["-ForcePro", "YES"])
    goToAddPage(swipes: 3, in: app)
    app.buttons["counter.add"].tap()
    expectValue(0, in: app)
    tapNumber(in: app)
    expectValue(1, in: app)

    current("counter.haptics", in: app).press(forDuration: 1.2)
    let delete = element(labeled: "Delete", in: app)
    expect("삭제 버튼", in: app) { delete.exists && delete.isHittable }
    delete.tap()

    // 옆 카운터(세 번째)로 돌아오고, 다음 페이지는 다시 추가 페이지다
    expectValue(0, in: app)
    RunLoop.current.run(until: Date().addingTimeInterval(1))
    goToAddPage(swipes: 1, in: app)
  }
}

// MARK: - 동작

extension CounterUITests {
  @MainActor
  func launchApp(arguments: [String] = []) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = [
      "-AppleLanguages", "(en)", "-AppleLocale", "en_US",
      // 시뮬레이터에는 App Store 계정이 없어, 기존 사용자 확인이 로그인 창을 띄우지 않게 한다
      "-LegacyUserChecked", "YES",
    ] + arguments
    app.launchEnvironment["UITEST_RESET"] = "1"
    app.launch()
    return app
  }

  /// 옆 페이지도 화면 밖에 같이 있으므로, 지금 보이는 것만 고른다
  @MainActor
  func visible(_ identifier: String, in app: XCUIApplication) -> XCUIElement? {
    app.descendants(matching: .any).matching(identifier: identifier).allElementsBoundByIndex.first { $0.isHittable }
  }

  @MainActor
  func current(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
    expect("\(identifier) 보임", in: app) { self.visible(identifier, in: app) != nil }
    return visible(identifier, in: app) ?? app.descendants(matching: .any)[identifier].firstMatch
  }

  @MainActor
  func currentLabelField(in app: XCUIApplication) -> XCUIElement {
    let fields = app.textFields.matching(identifier: "counter.label")
    expect("이름 칸 보임", in: app) { fields.allElementsBoundByIndex.contains { $0.isHittable } }
    return fields.allElementsBoundByIndex.first { $0.isHittable } ?? fields.firstMatch
  }

  @MainActor
  func element(labeled label: String, in app: XCUIApplication) -> XCUIElement {
    app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
  }

  @MainActor
  func tapNumber(in app: XCUIApplication) {
    current("counter.value", in: app).tap()
  }

  /// 세기 모드에서 초기화까지
  @MainActor
  func reset(in app: XCUIApplication) {
    for _ in 0..<2 { current("counter.mode", in: app).tap() }
    tapNumber(in: app)
  }

  @MainActor
  func value(in app: XCUIApplication) -> Int {
    Int(current("counter.value", in: app).label) ?? .min
  }

  @MainActor
  func expectValue(_ expected: Int, in app: XCUIApplication) {
    expect("숫자 \(expected)", in: app) { self.visible("counter.value", in: app)?.label == "\(expected)" }
  }

  /// 마지막의 추가 페이지까지 한 장씩 넘긴다. 넘기는 동안 숫자가 바뀌면 안 된다
  @MainActor
  func goToAddPage(swipes: Int, in app: XCUIApplication) {
    for _ in 0..<swipes {
      expectValue(0, in: app)
      app.swipeLeft()
      RunLoop.current.run(until: Date().addingTimeInterval(0.7))
    }
    expect("카운터 추가 페이지", in: app) {
      app.buttons["counter.add"].exists && app.buttons["counter.add"].isHittable
    }
  }

  /// 조건이 될 때까지 기다린다. 클라우드에서는 실패 메시지만 볼 수 있어 화면 내용을 같이 남긴다
  @MainActor
  func expect(
    _ what: String, timeout: TimeInterval = 15, in app: XCUIApplication,
    file: StaticString = #filePath, line: UInt = #line, _ condition: () -> Bool
  ) {
    let deadline = Date().addingTimeInterval(timeout)
    while !condition() {
      guard Date() < deadline else {
        XCTFail("\(what): \(Int(timeout))초 안에 안 됨\n\(app.debugDescription.prefix(6000))", file: file, line: line)
        return
      }
      RunLoop.current.run(until: Date().addingTimeInterval(0.3))
    }
  }
}
