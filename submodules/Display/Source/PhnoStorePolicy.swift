import Foundation
import UIKit

/// What the shop this build came from lets the app sell or spend. The server sends it as `store_policy` in the app
/// configuration; anything it does not send stays hidden.
public struct PhnoStorePolicy: Equatable {
    /// Lunin can be bought in the app, by Apple in-app purchase only.
    public let luninsBuy: Bool
    /// Lunin and gifts can be seen and spent in the app.
    public let luninsSpend: Bool
    /// False until the server has answered for this account: what is refused now may open in a moment.
    public let isKnown: Bool
    
    public init(settings: Any?) {
        let policy = settings as? [String: Any]
        self.isKnown = policy != nil
        self.luninsBuy = policy?["lunins_buy"] as? String == "apple"
        self.luninsSpend = policy?["lunins_spend"] as? Bool ?? false
    }
    
    /// The policy of the account in use. Main thread only.
    public static var current = PhnoStorePolicy(settings: nil)
    
    /// Shows the neutral "not available" notice. Set once at launch; it must name no other place to buy.
    public static var showNotAvailable: (() -> Void)?
    
    /// Invoices in money. The checkout screens are closed below (`BotCheckout...`); open them together with this.
    public static let paysInvoicesInMoney = false
    
    private enum Rule {
        case never
        case luninsBuy
        case luninsSpend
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
        // Lunin
        "LuninsPurchaseScreen": .luninsBuy,
        "ChatSendLuninsScreen": .luninsSpend,
        "LuninsIntroScreen": .luninsSpend,
        "LuninsStatisticsScreen": .luninsSpend,
        "LuninsTransactionScreen": .luninsSpend,
        "LuninsTransactionsScreen": .luninsSpend,
        "LuninsTransferScreen": .luninsSpend,
        "LuninsWithdrawScreen": .luninsSpend,
        // Gifts
        "AddGiftsScreen": .luninsSpend,
        "GiftAuctionAcquiredScreen": .luninsSpend,
        "GiftAuctionActiveBidsScreen": .luninsSpend,
        "GiftAuctionBidScreen": .luninsSpend,
        "GiftAuctionInfoScreen": .luninsSpend,
        "GiftAuctionViewScreen": .luninsSpend,
        "GiftAuctionWearPreviewScreen": .luninsSpend,
        "GiftContextPreviewController": .luninsSpend,
        "GiftCraftScreen": .luninsSpend,
        "GiftDemoScreen": .luninsSpend,
        "GiftMessageScreen": .luninsSpend,
        "GiftOptionsScreen": .luninsSpend,
        "GiftSetupScreen": .luninsSpend,
        "GiftStoreScreen": .luninsSpend,
        "GiftUnpinScreen": .luninsSpend,
        "GiftUpgradeCostScreen": .luninsSpend,
        "GiftUpgradeVariantsScreen": .luninsSpend,
        "GiftValueScreen": .luninsSpend,
        "GiftViewScreen": .luninsSpend,
        "SelectCraftGiftScreen": .luninsSpend
    ]
    
    func allows(_ controller: UIViewController) -> Bool {
        switch PhnoStorePolicy.rules[String(describing: type(of: controller))] {
        case .none:
            return true
        case .some(.never):
            return false
        case .some(.luninsBuy):
            return self.luninsBuy
        case .some(.luninsSpend):
            return self.luninsSpend
        }
    }
}
