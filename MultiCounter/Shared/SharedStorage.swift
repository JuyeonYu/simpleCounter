//
//  SharedStorage.swift
//  MultiCounter
//
//  앱과 위젯·제어 센터가 같은 데이터를 보도록 App Group 저장소에 저장
//

import Foundation

enum SharedStorage {
  static let appGroupID = "group.com.chaechae.count"
  static let defaults = UserDefaults(suiteName: appGroupID) ?? .standard

  static let freeCounterLimit = 3
  // 유료화 이전부터 쓰던 사용자는 원래 쓰던 10개를 그대로 유지
  static let legacyCounterLimit = 10

  private static let countersKey = "CountModels"
  private static let isProKey = "IsPro"
  private static let isLegacyUserKey = "IsLegacyUser"

  // MARK: - 카운터

  static func loadCounters() -> [CountModel] {
    guard let data = defaults.data(forKey: countersKey),
          let counters = try? JSONDecoder().decode([CountModel].self, from: data) else {
      return []
    }
    return counters
  }

  /// 이 앱을 쓴 적이 있어 저장된 카운터가 있는지 (App Group으로 옮기기 전 데이터 포함)
  static var hasSavedCounters: Bool {
    defaults.data(forKey: countersKey) != nil || UserDefaults.standard.data(forKey: countersKey) != nil
  }

  static func saveCounters(_ counters: [CountModel]) {
    guard let data = try? JSONEncoder().encode(counters) else { return }
    defaults.set(data, forKey: countersKey)
  }

  /// 저장소에서 최신 값을 읽어 한 카운터에만 적용 (다른 프로세스가 바꾼 값을 덮어쓰지 않도록)
  @discardableResult
  static func apply(_ mode: CountMode, to id: UUID) -> CountModel? {
    var counters = loadCounters()
    guard let index = counters.firstIndex(where: { $0.id == id }) else { return nil }
    counters[index].apply(mode)
    saveCounters(counters)
    recordCountAction()
    return counters[index]
  }

  /// 처음 실행 시 기존 앱 저장소의 데이터를 공유 저장소로 옮김
  static func migrateIfNeeded() {
    guard defaults.data(forKey: countersKey) == nil else { return }

    if let legacyData = UserDefaults.standard.data(forKey: countersKey),
       let legacyCounters = try? JSONDecoder().decode([CountModel].self, from: legacyData),
       !legacyCounters.isEmpty {
      saveCounters(legacyCounters)
      isLegacyUser = true
    } else {
      saveCounters((0..<freeCounterLimit).map { _ in CountModel() })
    }
  }

  // MARK: - Pro

  /// 앱이 StoreKit으로 확인한 결과를 위젯·제어 센터도 볼 수 있게 저장
  static var isPro: Bool {
    get { defaults.bool(forKey: isProKey) }
    set { defaults.set(newValue, forKey: isProKey) }
  }

  static var isLegacyUser: Bool {
    get { defaults.bool(forKey: isLegacyUserKey) }
    set { defaults.set(newValue, forKey: isLegacyUserKey) }
  }

  static var counterLimit: Int {
    if isPro { return .max }
    return isLegacyUser ? legacyCounterLimit : freeCounterLimit
  }

  // MARK: - Pro 안내

  private static let pendingPaywallKey = "PendingPaywall"

  /// 제어 센터처럼 URL로 앱을 열 수 없는 곳에서 Pro 안내를 요청할 때 사용
  static func requestPaywall() {
    defaults.set(true, forKey: pendingPaywallKey)
  }

  static func consumePendingPaywall() -> Bool {
    guard defaults.bool(forKey: pendingPaywallKey) else { return false }
    defaults.removeObject(forKey: pendingPaywallKey)
    return true
  }

  // MARK: - 리뷰 요청

  private static let totalCountActionsKey = "TotalCountActions"
  private static let usageDayCountKey = "UsageDayCount"
  private static let lastUsageDayKey = "LastUsageDay"
  private static let reviewRequestedVersionKey = "ReviewRequestedVersion"

  /// 리뷰를 묻기 전에 필요한 최소 사용량.
  /// 길게 누르면 0.1초마다 올라가므로 횟수만 보면 한 번의 길게 누르기로도 넘어간다.
  /// 그래서 며칠에 걸쳐 썼는지를 같이 본다
  static let reviewMinimumCountActions = 50
  static let reviewMinimumUsageDays = 3

  /// 위젯·제어 센터·워치에서 센 것도 포함 (모두 apply를 거침)
  private static func recordCountAction() {
    defaults.set(defaults.integer(forKey: totalCountActionsKey) + 1, forKey: totalCountActionsKey)
  }

  /// 앱을 연 날짜가 지난번과 다를 때만 사용 일수를 올림
  static func recordUsageDay(_ date: Date = Date()) {
    let today = usageDayStamp(for: date)
    guard defaults.string(forKey: lastUsageDayKey) != today else { return }
    defaults.set(today, forKey: lastUsageDayKey)
    defaults.set(defaults.integer(forKey: usageDayCountKey) + 1, forKey: usageDayCountKey)
  }

  private static func usageDayStamp(for date: Date) -> String {
    let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
    return "\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
  }

  /// 충분히 써 본 사용자이고, 이 버전에서 아직 묻지 않았을 때만 true.
  /// (실제로 창을 띄울지는 App Store가 다시 판단한다 — 1년에 세 번까지)
  static func shouldRequestReview(appVersion: String) -> Bool {
    defaults.integer(forKey: totalCountActionsKey) >= reviewMinimumCountActions
      && defaults.integer(forKey: usageDayCountKey) >= reviewMinimumUsageDays
      && defaults.string(forKey: reviewRequestedVersionKey) != appVersion
  }

  /// 이 버전에서 이미 리뷰를 물었는지
  static func hasRequestedReview(appVersion: String) -> Bool {
    defaults.string(forKey: reviewRequestedVersionKey) == appVersion
  }

  static func markReviewRequested(appVersion: String) {
    defaults.set(appVersion, forKey: reviewRequestedVersionKey)
  }

  /// CFBundleShortVersionString (예: "1.2")
  static var appVersion: String {
    Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "unknown"
  }
}
