//
//  ProStore.swift
//  MultiCounter
//
//  Pro 일회성 구매(비소모성 상품) 처리
//

import StoreKit

@Observable
@MainActor
final class ProStore {
  static let shared = ProStore()

  static let productID = "com.chaechae.count.pro"
  /// Pro가 처음 들어가는 빌드 번호(CFBundleVersion).
  /// 이보다 낮은 빌드로 처음 설치한 사용자는 기존 10개 카운터를 유지
  static let firstProBuild = 2

  private(set) var product: Product?
  private(set) var isPurchasing = false
  /// 가격을 불러오지 못했는지. 구매 버튼이 계속 돌기만 하지 않게 다시 시도로 바꾼다
  private(set) var isProductUnavailable = false
  /// 구매·복원 결과 중 화면만 봐서는 알 수 없는 것
  private(set) var notice: Notice?

  enum Notice {
    case pending, purchaseFailed, nothingToRestore, restoreFailed
  }
  /// 방금 구매를 마쳤는지 (복원은 제외). 리뷰 요청 시점 판단용
  var justPurchased = false

  private var updatesTask: Task<Void, Never>?

  private init() {}

  func start() {
    guard updatesTask == nil else { return }
    // 다른 기기에서 구매·환불한 내역도 반영
    updatesTask = Task {
      for await result in Transaction.updates {
        if case .verified(let transaction) = result {
          await transaction.finish()
          await refreshEntitlement()
        }
      }
    }
    // 상품 정보(가격)를 못 불러와도 구매 여부 확인은 먼저 끝나야 하므로 따로 실행
    Task {
      await refreshEntitlement()
      await checkLegacyUser()
    }
    Task {
      await loadProduct()
    }
  }

  func loadProduct() async {
    isProductUnavailable = false
    product = try? await Product.products(for: [Self.productID]).first
    isProductUnavailable = product == nil
  }

  /// 구매 화면을 새로 열 때, 지난번 메시지를 지움
  func clearNotice() {
    notice = nil
  }

  func refreshEntitlement() async {
    #if DEBUG
    // 시뮬레이터에서 Pro 기능을 확인할 때: 실행 인자 -ForcePro YES
    // (App Store 계정이 없는 시뮬레이터에서는 구매 내역 조회가 끝나지 않으므로 먼저 처리)
    if UserDefaults.standard.bool(forKey: "ForcePro") {
      CounterStore.shared.setPro(true)
      return
    }
    #endif
    var owned = false
    for await result in Transaction.currentEntitlements {
      if case .verified(let transaction) = result,
         transaction.productID == Self.productID,
         transaction.revocationDate == nil {
        owned = true
      }
    }
    CounterStore.shared.setPro(owned)
  }

  func purchase() async {
    if product == nil { await loadProduct() }
    guard let product, !isPurchasing else { return }
    isPurchasing = true
    notice = nil
    defer { isPurchasing = false }

    let result: Product.PurchaseResult
    do {
      result = try await product.purchase()
    } catch StoreKitError.userCancelled {
      return
    } catch {
      notice = .purchaseFailed
      return
    }
    switch result {
    case .success(.verified(let transaction)):
      await transaction.finish()
      justPurchased = true
      Analytics.track(.purchase(
        product: product.id,
        price: product.price,
        currency: product.priceFormatStyle.currencyCode
      ))
      await refreshEntitlement()
    case .success(.unverified):
      notice = .purchaseFailed
    case .pending:
      // 가족의 구입 요청처럼 승인이 끝나야 하는 구매. 승인되면 Transaction.updates로 들어온다
      notice = .pending
    case .userCancelled:
      break
    @unknown default:
      notice = .purchaseFailed
    }
  }

  func restore() async {
    guard !isPurchasing else { return }
    isPurchasing = true
    notice = nil
    defer { isPurchasing = false }
    do {
      try await AppStore.sync()
    } catch StoreKitError.userCancelled {
      return
    } catch {
      notice = .restoreFailed
      return
    }
    await refreshEntitlement()
    if !CounterStore.shared.isPro { notice = .nothingToRestore }
  }

  /// 저장된 데이터가 없어도 예전 버전으로 처음 설치한 사용자라면 기존 사용자로 인정
  /// 결과를 한 번 확인하면 다시 묻지 않음 (App Store 로그인이 안 된 기기에서 매번 로그인 창이 뜨지 않도록)
  private func checkLegacyUser() async {
    let checkedKey = "LegacyUserChecked"
    guard !SharedStorage.isLegacyUser,
          !UserDefaults.standard.bool(forKey: checkedKey),
          let result = try? await AppTransaction.shared,
          case .verified(let appTransaction) = result else { return }
    UserDefaults.standard.set(true, forKey: checkedKey)
    if let originalBuild = Int(appTransaction.originalAppVersion),
       originalBuild < Self.firstProBuild {
      CounterStore.shared.markLegacyUser()
    }
  }
}
