//
//  Analytics.swift
//  MultiCounter
//
//  PostHog 공통 규격 (posthog-standard 스킬). 이벤트·속성 이름은 규격 그대로 두고 바꾸지 않는다
//

import Foundation
import PostHog
import StoreKit

/// 익명 분석 (PostHog, EU 서버). 모든 이벤트에 `app`, `env`, `is_internal`이 붙는다.
/// 보내지 않는 것: 카운터 이름(레이블)·숫자·색, 자유 입력, IDFA. 사람 프로필도 만들지 않는다.
/// 디버그 빌드에서는 아무것도 보내지 않는다.
enum Analytics {
  private static let apiKey = "phc_owEqDBd3rJnDXrxGfXoDHXbVxrrnL75DMByju2fmeSoA"
  private static let host = "https://eu.i.posthog.com"
  /// 한 번 정하면 바꾸지 않는다
  private static let appKey = "count"

  private static let envKey = "analytics.env"
  private static let activatedKey = "analytics.activatedSent"
  private static let existingUserCheckedKey = "analytics.existingUserChecked"
  private static let existingUserKey = "analytics.existingUser"

  /// 이 목록에 없는 이벤트는 SDK가 자동으로 만들어도 보내지 않는다
  private static let allowedEvents: Set<String> = [
    "Application Installed", "Application Updated", "Application Opened", "Application Backgrounded",
    "activated", "paywall_shown", "purchase",
  ]

  /// prod(App Store) / sandbox(TestFlight·심사) / xcode
  private static var environment: String { UserDefaults.standard.string(forKey: envKey) ?? "unknown" }

  private static var isInternal: Bool { environment == "sandbox" || environment == "xcode" }

  private static var enabled: Bool {
    #if DEBUG
    return false
    #else
    return !apiKey.isEmpty
    #endif
  }

  /// 앱 시작 때 한 번. 저장소를 처음 만드는 CounterStore보다 먼저 불러야 기존 사용자를 구분할 수 있다
  static func start() {
    guard enabled else { return }
    markExistingUserIfNeeded()
    // Application Installed는 setup 안에서 바로 만들어지므로 env를 먼저 정해 둔다
    resolveEnvironmentFromReceipt()

    let config = PostHogConfig(projectToken: apiKey, host: host)
    config.personProfiles = .never
    config.captureApplicationLifecycleEvents = true
    config.captureScreenViews = false
    config.captureElementInteractions = false
    // 기본으로 켜져 있다. 이 앱은 화면을 빠르게 누르는 게 정상 사용이다
    config.rageClickConfig.enabled = false
    config.sessionReplay = false
    config.setBeforeSend { event in
      guard allowedEvents.contains(event.event) else { return nil }
      event.properties["app"] = appKey
      event.properties["env"] = environment
      event.properties["is_internal"] = isInternal
      // 분석이 없던 버전에서 업데이트한 사람도 SDK는 설치로 보낸다. 새 설치와 나눠 볼 수 있게 표시한다
      if event.event == "Application Installed" {
        event.properties["existing_user"] = UserDefaults.standard.bool(forKey: existingUserKey)
      }
      return event
    }
    PostHogSDK.shared.setup(config)
    Task.detached { await resolveEnvironment() }
  }

  // MARK: - 설치 경로

  /// 영수증 파일 이름으로 바로 판정 (TestFlight·심사는 sandboxReceipt)
  private static func resolveEnvironmentFromReceipt() {
    let isSandbox = Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
    // Xcode로 직접 설치한 기기도 sandboxReceipt라서, 이미 xcode로 확인된 값은 덮어쓰지 않는다
    if isSandbox && environment == "xcode" { return }
    UserDefaults.standard.set(isSandbox ? "sandbox" : "prod", forKey: envKey)
  }

  /// StoreKit의 답으로 확정
  private static func resolveEnvironment() async {
    guard let result = try? await AppTransaction.shared else { return }
    let env: String
    switch result.unsafePayloadValue.environment {
    case .production: env = "prod"
    case .sandbox: env = "sandbox"
    case .xcode: env = "xcode"
    default: return
    }
    UserDefaults.standard.set(env, forKey: envKey)
  }

  // MARK: - activated

  /// 업데이트로 들어온 기존 사용자는 표시만 하고 activated를 보내지 않는다
  private static func markExistingUserIfNeeded() {
    let defaults = UserDefaults.standard
    guard !defaults.bool(forKey: existingUserCheckedKey) else { return }
    defaults.set(true, forKey: existingUserCheckedKey)
    if SharedStorage.hasSavedCounters {
      defaults.set(true, forKey: activatedKey)
      defaults.set(true, forKey: existingUserKey)
    }
  }

  /// 앱 안에서 +1을 할 때마다 부른다. 이 기기에서 처음일 때만 보낸다
  static func countedUp() {
    guard enabled, !UserDefaults.standard.bool(forKey: activatedKey) else { return }
    UserDefaults.standard.set(true, forKey: activatedKey)
    track(.activated)
  }

  // MARK: - 이벤트

  /// paywall_shown의 reason: Pro 화면을 연 곳
  enum PaywallReason: String {
    case badge                               // 오른쪽 위 왕관
    case addPage = "add_page"                // 카운터 추가 페이지의 Pro 안내
    case limitCounters = "limit_counters"    // 무료 카운터 개수를 다 씀
    case widget                              // 위젯에서 열림
    case controlCenter = "control_center"    // 제어 센터에서 열림
  }

  enum Event {
    case activated
    case paywallShown(reason: PaywallReason)
    case purchase(product: String, price: Decimal, currency: String)

    var name: String {
      switch self {
      case .activated: "activated"
      case .paywallShown: "paywall_shown"
      case .purchase: "purchase"
      }
    }

    var properties: [String: Any] {
      switch self {
      case .activated: [:]
      case .paywallShown(let reason): ["reason": reason.rawValue]
      case .purchase(let product, let price, let currency):
        ["product": product, "price": NSDecimalNumber(decimal: price).doubleValue, "currency": currency]
      }
    }
  }

  static func track(_ event: Event) {
    guard enabled else { return }
    PostHogSDK.shared.capture(event.name, properties: event.properties)
  }
}
