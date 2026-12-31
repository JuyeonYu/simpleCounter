//
//  MultiCounterApp.swift
//  MultiCounter
//
//  Created by  유 주연 on 8/25/24.
//

import SwiftUI

// 배포 테스트: 맥 없이 클라우드에서 커밋과 태그 푸시만으로 TestFlight까지 올라가는지 확인 (2026-12-31)
@main
struct MultiCounterApp: App {
  init() {
    #if DEBUG
    // UI 테스트(MultiCounterUITests)는 앞 테스트의 값을 지우고 빈 상태에서 시작한다
    if ProcessInfo.processInfo.environment["UITEST_RESET"] == "1" {
      for defaults in [SharedStorage.defaults, .standard] {
        defaults.dictionaryRepresentation().keys.forEach(defaults.removeObject(forKey:))
      }
    }
    // 스토어 스크린샷: 색과 이름을 정해 둔 카운터로 시작한다
    if let seed = ProcessInfo.processInfo.environment["UITEST_COUNTERS"],
       let counters = try? JSONDecoder().decode([CountModel].self, from: Data(seed.utf8)) {
      SharedStorage.saveCounters(counters)
    }
    #endif
    Analytics.start()
    WatchSync.shared.activate()
  }

  var body: some Scene {
    WindowGroup {
      ContentView()
    }
  }
}
