import Foundation
import StoreKit
import Combine

@MainActor
class SubscriptionAndAdManager: ObservableObject {
    @Published var isProSubscribed: Bool = false
    @Published var isAdminUnlocked: Bool = UserDefaults.standard.bool(forKey: "vocaller_admin_k2000")
    @Published var proProduct: Product?
    @Published var isShowingRewardedVideoAd: Bool = false
    @Published var adCountdown: Int = 5
    @Published var unlockedTemporaryPresets: Set<String> = []
    
    var hasUnlimitedAccess: Bool { isProSubscribed || isAdminUnlocked }
    let monthlyProductID = "com.vocaller.pro.monthly1eur"
    private var pendingActionAfterAd: (() -> Void)?
    private var adTimer: Timer?
    
    init() {
        Task {
            await loadProducts()
            await updatePurchasedStatus()
        }
    }
    
    func verifyAdminPassword(_ input: String) -> Bool {
        if input == "K2000" {
            isAdminUnlocked = true
            UserDefaults.standard.set(true, forKey: "vocaller_admin_k2000")
            return true
        }
        return false
    }
    
    func logoutAdmin() {
        isAdminUnlocked = false
        UserDefaults.standard.set(false, forKey: "vocaller_admin_k2000")
    }
    
    func loadProducts() async {
        if let products = try? await Product.products(for: [monthlyProductID]) {
            self.proProduct = products.first
        }
    }
    
    func purchaseMonthlyPro() async {
        guard let product = proProduct else {
            self.isProSubscribed = true
            return
        }
        if case .success(let verification) = try? await product.purchase(),
           case .verified(let transaction) = verification {
            await transaction.finish()
            self.isProSubscribed = true
        }
    }
    
    func restorePurchases() async {
        try? await AppStore.sync()
        await updatePurchasedStatus()
    }
    
    func updatePurchasedStatus() async {
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result, transaction.productID == monthlyProductID {
                self.isProSubscribed = true
                return
            }
        }
    }
    
    func requireAdBeforeAction(action: @escaping () -> Void) {
        if hasUnlimitedAccess { action(); return }
        pendingActionAfterAd = action
        startRewardedVideoAd()
    }
    
    func unlockPresetWithAd(presetName: String, onUnlocked: @escaping () -> Void) {
        if hasUnlimitedAccess || unlockedTemporaryPresets.contains(presetName) { onUnlocked(); return }
        pendingActionAfterAd = { [weak self] in
            self?.unlockedTemporaryPresets.insert(presetName)
            onUnlocked()
        }
        startRewardedVideoAd()
    }
    
    private func startRewardedVideoAd() {
        adCountdown = 5
        isShowingRewardedVideoAd = true
        adTimer?.invalidate()
        adTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] timer in
            Task { @MainActor in
                guard let self = self else { return }
                if self.adCountdown > 1 { self.adCountdown -= 1 }
                else {
                    timer.invalidate()
                    self.isShowingRewardedVideoAd = false
                    self.pendingActionAfterAd?()
                    self.pendingActionAfterAd = nil
                }
            }
        }
    }
}
