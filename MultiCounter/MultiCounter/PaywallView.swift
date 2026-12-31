//
//  PaywallView.swift
//  MultiCounter
//
//  Pro 구매 화면.
//  앱 본체는 글자 없이 가지만, 이 화면은 "무엇을 사는지"를 전달하지 못하면 존재 이유가 없다.
//  그래서 여기서만 기능을 한 줄씩 설명한다
//

import SwiftUI

private struct ProFeature: Identifiable {
  let symbol: String
  let title: LocalizedStringKey
  let detail: LocalizedStringKey

  var id: String { symbol }
}

struct PaywallView: View {
  @Environment(\.dismiss) private var dismiss
  @State private var store = CounterStore.shared
  @State private var proStore = ProStore.shared

  /// 배포 타깃이 iOS 17.4라 iOS 18에서 생긴 심볼(widget.*)은 쓸 수 없다 — 빈칸으로 나온다
  private let features: [ProFeature] = [
    ProFeature(
      symbol: "apps.iphone",
      title: "Widgets",
      detail: "Count from your Lock Screen and Home Screen without opening the app"
    ),
    ProFeature(
      // 제어 센터를 한 심볼로 정확히 가리키는 건 없다. 옆에 글자가 있으니
      // 토글 모양이면 충분하고, button.horizontal.top.press는 내려받기처럼 보여서 뺐다
      symbol: "switch.2",
      title: "Control Center",
      // 제어 센터 버튼은 사용자가 한 번 직접 추가해야 한다. 그 사실을 빼면 과장이 된다
      detail: "Add the button once, then count with a swipe (iOS 18 and later)"
    ),
    ProFeature(
      symbol: "applewatch",
      title: "Apple Watch",
      detail: "Count from your wrist — it stays in sync with your iPhone"
    ),
    ProFeature(
      symbol: "infinity",
      title: "Unlimited counters",
      detail: "The free version includes 3"
    ),
  ]

  var body: some View {
    VStack(spacing: 0) {
      header

      ScrollView {
        VStack(alignment: .leading, spacing: 18) {
          ForEach(features) { feature in
            row(feature)
          }
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 20)
      }
      .scrollBounceBehavior(.basedOnSize)
      // 작은 화면 + 긴 번역문(독일어)에서는 다 안 들어간다.
      // 아래를 흐리게 해서 잘린 게 아니라 더 있다는 걸 보여준다
      .mask(
        LinearGradient(
          stops: [
            .init(color: .black, location: 0),
            .init(color: .black, location: 0.9),
            .init(color: .black.opacity(0), location: 1),
          ],
          startPoint: .top,
          endPoint: .bottom
        )
      )

      footer
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.black.ignoresSafeArea())
    .task {
      proStore.clearNotice()
      if proStore.product == nil {
        await proStore.loadProduct()
      }
    }
    .onChange(of: store.isPro) {
      guard store.isPro else { return }
      // 구매 완료 표시를 잠깐 보여준 뒤 닫기
      DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
        dismiss()
      }
    }
  }

  // MARK: - 위

  private var header: some View {
    VStack(spacing: 0) {
      HStack {
        Spacer()
        Button {
          dismiss()
        } label: {
          Image(systemName: "xmark.circle.fill")
            .font(.system(size: 28))
            .foregroundStyle(.white.opacity(0.35))
        }
        .accessibilityLabel("Close")
      }
      .padding(.horizontal, 20)
      .padding(.top, 16)

      Image(systemName: "crown.fill")
        .font(.system(size: 46))
        .foregroundStyle(.proGold)
        .shadow(color: .proGlow.opacity(0.9), radius: 16)
        .shadow(color: .proGlow.opacity(0.5), radius: 30)
        .padding(.top, 4)

      Text("count!! Pro")
        .font(.title2.bold())
        .foregroundStyle(.white)
        .padding(.top, 12)

      // 이 분야는 거의 다 구독이다. 한 번만 낸다는 게 가장 큰 차별점
      Text("One-time purchase. No subscription.")
        .font(.subheadline)
        .foregroundStyle(.white.opacity(0.55))
        .padding(.top, 4)
    }
  }

  private func row(_ feature: ProFeature) -> some View {
    HStack(alignment: .top, spacing: 16) {
      Image(systemName: feature.symbol)
        .font(.system(size: 22))
        .foregroundStyle(.proGold)
        .frame(width: 30, height: 26)

      VStack(alignment: .leading, spacing: 3) {
        Text(feature.title)
          .font(.headline)
          .foregroundStyle(.white)
        Text(feature.detail)
          .font(.subheadline)
          .foregroundStyle(.white.opacity(0.55))
          .fixedSize(horizontal: false, vertical: true)
      }

      Spacer(minLength: 0)
    }
    .accessibilityElement(children: .combine)
  }

  // MARK: - 아래

  @ViewBuilder
  private var footer: some View {
    if store.isPro {
      Image(systemName: "checkmark.circle.fill")
        .font(.system(size: 56))
        .foregroundStyle(.green)
        .padding(.bottom, 44)
    } else {
      VStack(spacing: 10) {
        if let message: LocalizedStringKey = proStore.notice?.message
          ?? (proStore.isProductUnavailable ? "Couldn't load the price. Check your connection." : nil) {
          Text(message)
            .font(.footnote)
            .foregroundStyle(.white.opacity(0.8))
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
        }

        Button {
          Task {
            if proStore.isProductUnavailable {
              await proStore.loadProduct()
            } else {
              await proStore.purchase()
            }
          }
        } label: {
          ZStack {
            if let product = proStore.product, !proStore.isPurchasing {
              Text(product.displayPrice)
                .font(.title3.bold())
            } else if proStore.isProductUnavailable {
              Text("Try Again")
                .font(.title3.bold())
            } else {
              // 가격을 불러오는 중이거나 구매 진행 중
              ProgressView()
                .tint(.black)
            }
          }
          .frame(maxWidth: .infinity, minHeight: 56)
          .background(Capsule().fill(.proGold))
          .foregroundStyle(.black)
        }
        .disabled((proStore.product == nil && !proStore.isProductUnavailable) || proStore.isPurchasing)

        Button {
          Task { await proStore.restore() }
        } label: {
          Text("Restore Purchases")
            .font(.footnote)
            .foregroundStyle(.white.opacity(0.45))
            .frame(height: 44)
        }
        .disabled(proStore.isPurchasing)
      }
      .padding(.horizontal, 28)
      .padding(.bottom, 12)
    }
  }
}

private extension ProStore.Notice {
  var message: LocalizedStringKey {
    switch self {
    case .pending: "Waiting for approval. Pro unlocks by itself once it's approved."
    case .purchaseFailed: "The purchase didn't go through. Please try again."
    case .nothingToRestore: "No previous purchase was found for this Apple Account."
    case .restoreFailed: "Couldn't reach the App Store. Please try again."
    }
  }
}

#Preview {
  PaywallView()
}
