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
    Analytics.start()
    WatchSync.shared.activate()
  }

  var body: some Scene {
    WindowGroup {
      ContentView()
    }
  }
}
