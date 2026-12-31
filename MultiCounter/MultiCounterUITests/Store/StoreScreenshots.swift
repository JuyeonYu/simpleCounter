//
//  StoreScreenshots.swift
//  MultiCounterUITests
//
//  카운터를 하나씩 넘기며 앱스토어용 그림을 만든다.
//  "Store Screenshots" 스킴에서만 돌고 PR Check에서는 건너뛴다.
//

import SwiftUI
import XCTest

final class StoreScreenshots: StoreScreenshotCase {
  /// 지금 스토어 화면 세 장과 같은 색. 배경은 그 카운터의 색을 그대로 쓴다
  private struct Scene {
    let name: String
    let background, number: String
    let value: Int
    var label: [String: String] = [:]
    let theme: StoreTheme
  }

  private static let scenes = [
    Scene(name: "plus", background: "000000", number: "ffffff", value: 1, theme: StoreTheme(
      name: "black", top: Color(white: 0.17), bottom: .black,
      title: .white, subtitle: Color(white: 0.72), bezel: Color(white: 0.24)
    )),
    Scene(name: "minus", background: "00354a", number: "03c8ff", value: 2, theme: StoreTheme(
      name: "teal", top: Color(red: 0, green: 0.31, blue: 0.43), bottom: Color(red: 0, green: 0.16, blue: 0.23),
      title: .white, subtitle: Color(red: 0.45, green: 0.86, blue: 1)
    )),
    Scene(name: "reset", background: "fe8447", number: "e12501", value: 3, theme: StoreTheme(
      name: "orange", top: Color(red: 1, green: 0.62, blue: 0.42), bottom: Color(red: 0.98, green: 0.42, blue: 0.20),
      title: Color(red: 0.24, green: 0.06, blue: 0), subtitle: Color(red: 0.42, green: 0.10, blue: 0)
    )),
    Scene(name: "label", background: "3b2a78", number: "ffd84d", value: 48, label: ["ko": "스쿼트", "en": "Squats"], theme: StoreTheme(
      name: "purple", top: Color(red: 0.36, green: 0.27, blue: 0.68), bottom: Color(red: 0.17, green: 0.11, blue: 0.38),
      title: .white, subtitle: Color(red: 1, green: 0.88, blue: 0.45)
    )),
  ]

  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  @MainActor
  func testKorean() throws {
    try walk(language: "ko", locale: "ko_KR")
  }

  @MainActor
  func testEnglish() throws {
    try walk(language: "en", locale: "en_US")
  }

  @MainActor
  private func walk(language: String, locale: String) throws {
    let captions = try self.captions(language)
    let counters: [[String: Any]] = Self.scenes.map {
      [
        "id": UUID().uuidString, "value": $0.value, "label": $0.label[language] ?? "",
        "backgroundColorHex": $0.background, "foregroundColorHex": $0.number,
      ]
    }

    let app = XCUIApplication()
    app.launchArguments = [
      "-AppleLanguages", "(\(language))", "-AppleLocale", locale,
      "-LegacyUserChecked", "YES", "-ForcePro", "YES",
    ]
    app.launchEnvironment["UITEST_RESET"] = "1"
    app.launchEnvironment["UITEST_COUNTERS"] = String(
      decoding: try JSONSerialization.data(withJSONObject: counters), as: UTF8.self
    )
    app.launch()

    // 모드는 모든 카운터가 같이 쓴다: + → − → 초기화 → +
    for (index, scene) in Self.scenes.enumerated() {
      if index > 0 {
        app.swipeLeft()
        settle(1)
        tapMode(in: app)
      }
      waitUntil("\(scene.name) 카운터", in: app) {
        self.visible("counter.value", in: app)?.label == "\(scene.value)"
      }
      settle(1)
      try shoot(scene.name, order: index + 1, language: language, captions: captions, themes: [scene.theme])
    }
    settle(0)
    continueAfterFailure = true
    StoreProbe.report()
  }

  /// 옆 페이지도 화면 밖에 같이 있으므로 지금 보이는 것만 고른다
  @MainActor
  private func visible(_ identifier: String, in app: XCUIApplication) -> XCUIElement? {
    app.descendants(matching: .any).matching(identifier: identifier).allElementsBoundByIndex.first { $0.isHittable }
  }

  @MainActor
  private func tapMode(in app: XCUIApplication) {
    waitUntil("모드 버튼", in: app) { self.visible("counter.mode", in: app) != nil }
    visible("counter.mode", in: app)?.tap()
  }
}
