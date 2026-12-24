import Foundation
import UIKit

/// What the shop this build came from lets the app sell or spend. The server sends it as `store_policy` in the app
/// configuration; anything it does not send stays hidden.
public struct PhnoStorePolicy: Equatable {
    /// Stars can be bought in the app, by Apple in-app purchase only.
    public let starsBuy: Bool
    /// Stars and gifts can be seen and spent in the app.
    public let starsSpend: Bool
    /// False until the server has answered for this account: what is refused now may open in a moment.
    public let isKnown: Bool
    
    public init(settings: Any?) {
        let policy = settings as? [String: Any]
        self.isKnown = policy != nil
        self.starsBuy = policy?["stars_buy"] as? String == "apple"
        self.starsSpend = policy?["stars_spend"] as? Bool ?? false
    }
    
    /// The policy of the account in use. Main thread only.
    public static var current = PhnoStorePolicy(settings: nil)
    
    /// Shows the neutral "not available" notice. Set once at launch; it must name no other place to buy.
    public static var showNotAvailable: (() -> Void)?
    
    /// Invoices in money. The checkout screens are closed below (`BotCheckout...`); open them together with this.
    public static let paysInvoicesInMoney = false
    
    private enum Rule {
        case never
        case starsBuy
        case starsSpend
    }
    
    // Class names, because the screens live in modules above this one. phnogram/check_paid_screens.py fails when a
    // listed class no longer exists or when a new paid screen is missing here.
    private static let rules: [String: Rule] = [
        // Premium
        "PremiumIntroScreen": .never,
        "PremiumDemoScreen": .never,
        "PremiumLimitsListScreen": .never,
        "PremiumGiftCodeScreen": .never,
        "PremiumPrivacyScreen": .never,
        "PremiumBoostLevelsScreen": .never,
        "AuthorizationSequencePaymentScreen": .never,
        // Card forms
        "BotCheckoutController": .never,
        "AddPaymentMethodSheetScreen": .never,
        "PaymentCardEntryScreen": .never,
        "BotCheckoutInfoController": .never,
        "BotCheckoutNativeCardEntryController": .never,
        "BotCheckoutPaymentMethodScreen": .never,
        "BotCheckoutShippingOptionScreen": .never,
        "BotCheckoutWebInteractionController": .never,
        // Ads
        "AdsInfoScreen": .never,
        "AdsReportScreen": .never,
        // Wallet
        "CocoonInfoScreen": .never,
        "PeerWalletScreen": .never,
        "WalletAppInfoScreen": .never,
        "WalletAppsScreen": .never,
        "WalletCollectibleScreen": .never,
        "WalletConnectScreen": .never,
        "WalletImportScreen": .never,
        "WalletInfoScreen": .never,
        "WalletPeerSelectionScreen": .never,
        "WalletReceiveScreen": .never,
        "WalletScreen": .never,
        "WalletSendScreen": .never,
        "WalletSettingsScreen": .never,
        "WalletTransactionPreviewScreen": .never,
        "WalletTransactionScreen": .never,
        "WalletTransferScreen": .never,
        "WalletWordsScreen": .never,
        // Sells upstream's coin through its exchange site.
        "BalanceNeededScreen": .never,
        // Stars
        "StarsPurchaseScreen": .starsBuy,
        "ChatSendStarsScreen": .starsSpend,
        "StarsIntroScreen": .starsSpend,
        "StarsStatisticsScreen": .starsSpend,
        "StarsTransactionScreen": .starsSpend,
        "StarsTransactionsScreen": .starsSpend,
        "StarsTransferScreen": .starsSpend,
        "StarsWithdrawScreen": .starsSpend,
        // Gifts
        "AddGiftsScreen": .starsSpend,
        "GiftAuctionAcquiredScreen": .starsSpend,
        "GiftAuctionActiveBidsScreen": .starsSpend,
        "GiftAuctionBidScreen": .starsSpend,
        "GiftAuctionInfoScreen": .starsSpend,
        "GiftAuctionViewScreen": .starsSpend,
        "GiftAuctionWearPreviewScreen": .starsSpend,
        "GiftContextPreviewController": .starsSpend,
        "GiftCraftScreen": .starsSpend,
        "GiftDemoScreen": .starsSpend,
        "GiftMessageScreen": .starsSpend,
        "GiftOptionsScreen": .starsSpend,
        "GiftSetupScreen": .starsSpend,
        "GiftStoreScreen": .starsSpend,
        "GiftUnpinScreen": .starsSpend,
        "GiftUpgradeCostScreen": .starsSpend,
        "GiftUpgradeVariantsScreen": .starsSpend,
        "GiftValueScreen": .starsSpend,
        "GiftViewScreen": .starsSpend,
        "SelectCraftGiftScreen": .starsSpend
    ]
    
    func allows(_ controller: UIViewController) -> Bool {
        switch PhnoStorePolicy.rules[String(describing: type(of: controller))] {
        case .none:
            return true
        case .some(.never):
            return false
        case .some(.starsBuy):
            return self.starsBuy
        case .some(.starsSpend):
            return self.starsSpend
        }
    }
}
