//
//  ContentView.swift
//  MultiCounter
//
//  Created by  유 주연 on 8/25/24.
//

import SwiftUI
import StoreKit

struct ContentView: View {
  private static let addPageID = UUID()

  @State private var store = CounterStore.shared
  @State private var proStore = ProStore.shared
  @Environment(\.scenePhase) private var scenePhase
  @Environment(\.requestReview) private var requestReview

  @State private var timer: Timer?
  @AppStorage("HapticsEnabled") private var hapticsEnabled: Bool = true
  @FocusState private var isEditingLabel: Bool

  @State var mode: CountMode = .plus
  @State private var selection: UUID?
  @State private var deletingCounterID: UUID?
  @State private var showPaywall = false
  /// 다 센 뒤 리뷰를 물으려고 기다리는 작업 — 다시 세면 취소된다
  @State private var reviewTask: Task<Void, Never>?
  /// 방금 초기화한 카운터와 그 전 값. 잠깐 되돌리기 버튼을 보여준다
  @State private var undo: ResetUndo?
  @State private var undoTask: Task<Void, Never>?
  @State private var keepAwakeTask: Task<Void, Never>?

  private static let writeReviewURL = URL(string: "https://apps.apple.com/app/id6670269897?action=write-review")!

  private struct ResetUndo: Equatable {
    let id: UUID
    let value: Int
  }

  var body: some View {
    TabView(selection: $selection) {
      ForEach($store.counters) { $count in
        counterPage($count)
          .tag(Optional(count.id))
      }
      addPage
        .tag(Optional(Self.addPageID))
    }
    .ignoresSafeArea(.all)
    .ignoresSafeArea(.keyboard)
    .tabViewStyle(.page(indexDisplayMode: .always))
    .onAppear {
      if selection == nil {
        selection = store.counters.first?.id
      }
    }
    .task {
      proStore.start()
    }
    .onChange(of: selection) {
      deletingCounterID = nil
      isEditingLabel = false
      reviewTask?.cancel()
      // 모드는 모든 카운터가 같이 쓴다. 초기화로 둔 채 옆으로 넘기면 거기서 한 번 누른 것이 값을 지운다
      mode = .plus
      hideUndo()
    }
    .onChange(of: scenePhase) {
      // 기다리던 중에 앱을 나가면, 다시 열었을 때 뒤늦게 뜨지 않게 취소
      reviewTask?.cancel()
      stopKeepingAwake()
      guard scenePhase == .active else { return }
      // 위젯·제어 센터·워치에서 바뀐 값 반영
      store.reload()
      SharedStorage.recordUsageDay()
      if SharedStorage.consumePendingPaywall() {
        openPaywall(.controlCenter)
      }
      Task { await proStore.refreshEntitlement() }
    }
    .onOpenURL { url in
      if url.host == "pro" {
        openPaywall(.widget)
      }
    }
    .sheet(isPresented: $showPaywall, onDismiss: requestReviewAfterPurchase) {
      PaywallView()
    }
  }

  // MARK: - 카운터 페이지

  private func counterPage(_ count: Binding<CountModel>) -> some View {
    ZStack {
      VStack(spacing: 0) {
        GeometryReader { geo in
          ZStack(alignment: .top) {
            // 숫자는 전체 영역의 정가운데에 고정
            Text("\(count.wrappedValue.value)")
              .foregroundStyle(count.wrappedValue.foregroundColor)
              .lineLimit(1)
              .font(.system(size: geo.size.width))
              .minimumScaleFactor(0.1)
              .accessibilityIdentifier("counter.value")
              .frame(maxWidth: .infinity, maxHeight: .infinity)
              .contentShape(Rectangle())
              .onTapGesture {
                // 레이블 입력 중이면 키보드만 내림
                if isEditingLabel {
                  isEditingLabel = false
                  return
                }
                commonAction(id: count.wrappedValue.id)
              }
              .onLongPressGesture(minimumDuration: 0.4, perform: {
                isEditingLabel = false
                stopRepeating()
                let id = count.wrappedValue.id
                // 리셋은 반복할 필요가 없으므로 한 번만 실행
                guard mode != .reset else {
                  commonAction(id: id)
                  return
                }
                // 0.1초 뒤가 아니라 누른 즉시 한 번 센다 (짧게 길게 누르면 하나도 안 세지던 문제)
                commonAction(id: id)
                timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
                  commonAction(id: id)
                }
              }, onPressingChanged: { isPressing in
                // 손을 떼거나 스와이프로 제스처가 취소되면 반복 중단
                if !isPressing {
                  stopRepeating()
                }
              })

            // 모드 버튼과 레이블은 숫자 위에 겹쳐서 배치
            VStack(spacing: 0) {
              Button(action: {
                reviewTask?.cancel()
                mode = mode.next()
              }, label: {
                Image(systemName: mode.symbolName)
                  .resizable()
                  .frame(width: 100, height: 100)
                  .tint(mode.color(on: count.wrappedValue.backgroundColor,
                                   foreground: count.wrappedValue.foregroundColor))
                  .padding()
              })
              .accessibilityIdentifier("counter.mode")

              labelField(count)
            }
            .padding(.top, 34)
          }
          .overlay(alignment: .bottom) {
            if let undo, undo.id == count.wrappedValue.id {
              undoButton(undo, color: count.wrappedValue.foregroundColor)
            }
          }
          // 결제 입구를 마지막 페이지에 숨겨두지 않는다. 구매 전에는 항상 여기 있다
          .overlay(alignment: .topTrailing) {
            if !store.isPro {
              proBadge
            }
          }
        }

        HStack {
          ColorPicker("", selection: count.foregroundColor)
            .labelsHidden()
            .onChange(of: count.wrappedValue.foregroundColor) {
              store.save()
            }
          Spacer()

          centerControl(for: count.wrappedValue)
            // 터치 영역은 유지하되 하단 바 높이는 늘리지 않아 숫자 위치가 바뀌지 않게 함
            .padding(.vertical, -8)

          Spacer()

          ColorPicker("", selection: count.backgroundColor)
            .labelsHidden()
            .onChange(of: count.wrappedValue.backgroundColor) {
              store.save()
            }
        }
        .padding()
      }
      .safeAreaPadding()
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .background(count.wrappedValue.backgroundColor)
    }
  }

  /// 초기화한 직후 잠깐 보이는 되돌리기. 돌아갈 숫자를 같이 보여줘 무엇을 하는 버튼인지 알게 한다
  private func undoButton(_ undo: ResetUndo, color: Color) -> some View {
    Button {
      store.restore(value: undo.value, to: undo.id)
      hideUndo()
    } label: {
      HStack(spacing: 8) {
        Image(systemName: "arrow.uturn.backward")
        Text(verbatim: "\(undo.value)")
          .monospacedDigit()
      }
      .font(.system(size: 22, weight: .semibold))
      .foregroundStyle(color)
      .padding(.horizontal, 22)
      .frame(minHeight: 48)
      .overlay(Capsule().stroke(color.opacity(0.5), lineWidth: 1.5))
      .contentShape(Capsule())
    }
    .padding(.bottom, 16)
    .transition(.opacity)
    .accessibilityLabel(Text("Undo"))
    .accessibilityIdentifier("counter.undo")
  }

  /// 우상단 Pro 입구. 왕관 + 금색 + 은은한 글로우 — 유료 해제를 뜻하는 가장 흔한 조합이라
  /// 따로 배울 게 없다. 구매하면 사라진다
  private var proBadge: some View {
    Button {
      isEditingLabel = false
      openPaywall(.badge)
    } label: {
      Image(systemName: "crown.fill")
        .font(.system(size: 19, weight: .semibold))
        .foregroundStyle(.proGold)
        .shadow(color: .proGlow.opacity(0.9), radius: 7)
        .shadow(color: .proGlow.opacity(0.5), radius: 14)
        // 숫자를 세다가 잘못 누르지 않도록 꼭짓점에서 조금 떨어뜨린다
        .frame(width: 44, height: 44)
        .contentShape(Rectangle())
    }
    .padding(.trailing, 4)
    .accessibilityLabel("Pro")
  }

  /// 숫자 위의 레이블 자리.
  /// 비어 있으면 아무것도 안 보여서 자리가 있다는 걸 아무도 몰랐다.
  /// 글자를 넣는 대신 짧은 선 하나로 "여기에 쓸 수 있다"만 알린다
  @ViewBuilder
  private func labelField(_ count: Binding<CountModel>) -> some View {
    let model = count.wrappedValue
    ZStack(alignment: .bottom) {
      TextField("", text: count.label)
        .font(.system(size: 28, weight: .medium))
        .multilineTextAlignment(.center)
        .foregroundStyle(model.foregroundColor)
        .tint(model.foregroundColor)
        .lineLimit(1)
        .submitLabel(.done)
        .focused($isEditingLabel)
        .accessibilityIdentifier("counter.label")
        .onChange(of: model.label) {
          store.save()
        }

      if model.label.isEmpty && !isEditingLabel {
        labelHint(for: model)
      }
    }
    .frame(height: 44)
    .padding(.horizontal)
  }

  /// 빈칸 하나
  private func labelHint(for count: CountModel) -> some View {
    Capsule()
      .frame(width: 64, height: 2)
      .foregroundStyle(count.foregroundColor.opacity(0.4))
      .allowsHitTesting(false)
  }

  /// 평소엔 진동 토글, 길게 누르면 삭제 버튼으로 바뀜
  @ViewBuilder
  private func centerControl(for count: CountModel) -> some View {
    if deletingCounterID == count.id {
      Image(systemName: "trash.circle.fill")
        .font(.system(size: 28))
        .foregroundStyle(.red)
        .frame(width: 44, height: 44)
        .contentShape(Rectangle())
        .onTapGesture {
          deleteCounter(id: count.id)
        }
        .accessibilityLabel("Delete")
    } else {
      Image(systemName: hapticsEnabled ? "iphone.radiowaves.left.and.right" : "iphone.slash")
        .font(.system(size: 24))
        .foregroundStyle(count.foregroundColor)
        .opacity(hapticsEnabled ? 1 : 0.4)
        .frame(width: 44, height: 44)
        .contentShape(Rectangle())
        .onTapGesture {
          hapticsEnabled.toggle()
          if hapticsEnabled {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
          }
        }
        .onLongPressGesture(minimumDuration: 0.6) {
          guard store.counters.count > 1 else { return }
          UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
          withAnimation { deletingCounterID = count.id }
          // 누르지 않으면 잠시 후 원래대로
          DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
            withAnimation {
              if deletingCounterID == count.id { deletingCounterID = nil }
            }
          }
        }
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("counter.haptics")
    }
  }

  // MARK: - 카운터 추가 페이지

  private var addPage: some View {
    ZStack {
      Color.black
      Button(action: addCounter) {
        Image(systemName: "plus.circle")
          .resizable()
          .frame(width: 100, height: 100)
          .foregroundStyle(.white.opacity(0.8))
          .overlay(alignment: .bottomTrailing) {
            // 더 추가하려면 Pro가 필요하다는 표시
            if !store.canAddCounter {
              Image(systemName: "lock.circle.fill")
                .font(.system(size: 32))
                .foregroundStyle(.yellow, .black)
                .offset(x: 8, y: 8)
            }
          }
      }
      .accessibilityLabel("Add")
      .accessibilityIdentifier("counter.add")

      // 앱 밖에서도 셀 수 있다는 걸 알리는 유일한 자리.
      // 이게 없으면 위젯을 홈 화면에 먼저 올려본 사람만 Pro가 있다는 걸 알게 된다
      if !store.isPro {
        VStack {
          Spacer()
          proTeaser
            .padding(.bottom, 96)
        }
      }

      // 언제든 별점을 남길 수 있는 자리. 시스템 리뷰 창은 App Store가 횟수를 제한하지만
      // 리뷰 작성 화면으로 가는 링크는 제한이 없다. 아래쪽은 페이지 점과 Pro 안내 자리라 위에 둔다
      VStack {
        rateButton
          .padding(.top, 64)
        Spacer()
      }
    }
    .ignoresSafeArea()
  }

  private var rateButton: some View {
    Link(destination: Self.writeReviewURL) {
      Image(systemName: "star.bubble")
        .font(.system(size: 22))
        .foregroundStyle(.white.opacity(0.45))
        .frame(width: 44, height: 44)
        .contentShape(Rectangle())
    }
    .accessibilityLabel(Text("Rate count!!"))
  }

  /// 글자 없이 Pro가 열어주는 자리(잠금화면·홈화면·워치)만 보여주고, 누르면 Pro 화면으로
  private var proTeaser: some View {
    Button {
      openPaywall(.addPage)
    } label: {
      HStack(spacing: 28) {
        ForEach(["lock.iphone", "apps.iphone", "applewatch"], id: \.self) { symbol in
          Image(systemName: symbol)
            .font(.system(size: 26))
        }
      }
      .foregroundStyle(.white.opacity(0.45))
      .padding(.horizontal, 28)
      .padding(.vertical, 16)
      .overlay(alignment: .top) {
        Image(systemName: "crown.fill")
          .font(.system(size: 14))
          .foregroundStyle(.yellow)
      }
    }
    .accessibilityLabel("Pro")
  }

  // MARK: - 동작

  private func commonAction(id: UUID) {
    if hapticsEnabled {
      let generator = UIImpactFeedbackGenerator(style: .medium)
      generator.impactOccurred()
    }
    let valueBefore = store.counters.first { $0.id == id }?.value ?? 0
    let applied = mode
    store.apply(applied, to: id)
    keepAwake()
    switch applied {
    case .plus:
      Analytics.countedUp()
      hideUndo()
    case .minus:
      hideUndo()
    case .reset:
      showUndo(ResetUndo(id: id, value: valueBefore))
      // 초기화는 한 번 하고 끝나는 일이다. 남겨 두면 다음 탭이 세지 않고 또 지운다
      mode = .plus
    }
    scheduleReview(finishedCounting: applied == .reset && valueBefore >= Self.reviewMinimumFinishedValue)
  }

  // MARK: - 되돌리기

  private static let undoDuration: TimeInterval = 8

  private func showUndo(_ value: ResetUndo) {
    guard value.value != 0 else { return }
    undoTask?.cancel()
    withAnimation { undo = value }
    undoTask = Task {
      try? await Task.sleep(for: .seconds(Self.undoDuration))
      guard !Task.isCancelled else { return }
      withAnimation { undo = nil }
    }
  }

  private func hideUndo() {
    undoTask?.cancel()
    guard undo != nil else { return }
    withAnimation { undo = nil }
  }

  // MARK: - 화면 켜 두기

  /// 세는 동안에는 화면이 꺼지지 않게 한다. 다 센 뒤 배터리를 쓰지 않도록, 한동안 안 세면 원래대로 돌린다
  private static let keepAwakeDuration: TimeInterval = 3 * 60

  private func keepAwake() {
    UIApplication.shared.isIdleTimerDisabled = true
    keepAwakeTask?.cancel()
    keepAwakeTask = Task {
      try? await Task.sleep(for: .seconds(Self.keepAwakeDuration))
      guard !Task.isCancelled else { return }
      UIApplication.shared.isIdleTimerDisabled = false
    }
  }

  private func stopKeepingAwake() {
    keepAwakeTask?.cancel()
    UIApplication.shared.isIdleTimerDisabled = false
  }

  /// 이만큼 센 카운터를 초기화하면 "다 셌다"고 본다
  private static let reviewMinimumFinishedValue = 10

  /// 세는 도중에 창이 뜨면 방해되고 별점을 잘못 누를 수도 있다.
  /// 다 세고 초기화한 뒤, 아니면 한동안 세지 않을 때만 묻는다
  private func scheduleReview(finishedCounting: Bool) {
    reviewTask?.cancel()
    reviewTask = Task {
      // 초기화한 뒤에는 되돌리기 버튼이 사라지고 나서 묻는다
      try? await Task.sleep(for: .seconds(finishedCounting ? Self.undoDuration + 1 : 8))
      guard !Task.isCancelled else { return }
      requestReviewIfEarned()
    }
  }

  private func openPaywall(_ reason: Analytics.PaywallReason) {
    guard !showPaywall else { return }
    showPaywall = true
    Analytics.track(.paywallShown(reason: reason))
  }

  private func stopRepeating() {
    timer?.invalidate()
    timer = nil
  }

  /// 충분히 써 본 사용자에게 30일에 한 번까지 리뷰를 묻는다.
  /// Pro 안내·레이블 입력·길게 누르기 중이면 묻지 않고, 다음에 다시 기회를 준다
  private func requestReviewIfEarned() {
    guard !showPaywall, !isEditingLabel, timer == nil,
          SharedStorage.shouldRequestReview() else { return }
    SharedStorage.markReviewRequested()
    requestReview()
  }

  /// Pro를 방금 산 사용자는 가장 만족한 순간이므로 사용량 조건 없이 묻는다
  private func requestReviewAfterPurchase() {
    guard proStore.justPurchased else { return }
    proStore.justPurchased = false
    guard SharedStorage.canRequestReviewAfterPurchase() else { return }
    Task {
      // 구매 화면이 닫힌 뒤 잠시 쉬었다가 묻는다
      try? await Task.sleep(for: .seconds(1))
      SharedStorage.markReviewRequested()
      requestReview()
    }
  }

  private func addCounter() {
    guard let counter = store.addCounter() else {
      openPaywall(.limitCounters)
      return
    }
    withAnimation {
      selection = counter.id
    }
  }

  private func deleteCounter(id: UUID) {
    guard let index = store.counters.firstIndex(where: { $0.id == id }) else { return }
    // 삭제 후에는 옆 카운터로 이동
    let neighbor = index > 0 ? store.counters[index - 1] : store.counters[index + 1]
    deletingCounterID = nil
    withAnimation {
      selection = neighbor.id
    }
    // 페이지 이동과 삭제가 동시에 일어나면 엉뚱한 페이지로 가므로, 이동이 끝난 뒤 삭제
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
      store.deleteCounter(id: id)
    }
  }
}

#Preview {
  ContentView()
}
