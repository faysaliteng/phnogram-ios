import Foundation
import UIKit
import StoreKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import ItemListUI
import PresentationDataUtils
import AccountContext
import TelegramStringFormatting
import InAppPurchaseManager

/// Phnogram Verified as the server describes it (`phno_plan` in the app configuration).
private struct PhnoVerifiedPlan: Equatable {
    let months: [Int32]
    let activeUntil: Int32
    /// "none", "pending", "approved", "renamed", "rejected" (correct something and ask again) or "refused" (final).
    let review: String
    let reason: String
    /// Paid months that start on the day of approval.
    let waitingMonths: Int32
    let canAskAgain: Bool
    /// Waiting payments that only Apple can return, by transaction id.
    let appleOrders: [String]
    /// The server returns the other waiting payments itself.
    let hasOtherWaiting: Bool
    let canChangeReview: Bool
    
    init(appConfiguration: AppConfiguration) {
        let plan = appConfiguration.data?["phno_plan"] as? [String: Any]
        let prices = plan?["prices"] as? [[String: Any]] ?? []
        self.months = prices.compactMap { ($0["months"] as? Double).flatMap { Int32(exactly: $0) } }
        self.activeUntil = (plan?["active_until"] as? Double).flatMap { Int32(exactly: $0) } ?? 0
        self.review = plan?["review"] as? String ?? "none"
        self.reason = plan?["reason"] as? String ?? ""
        self.waitingMonths = (plan?["waiting_months"] as? Double).flatMap { Int32(exactly: $0) } ?? 0
        self.canAskAgain = plan?["can_ask_again"] as? Bool ?? false
        let waiting = plan?["waiting"] as? [[String: Any]] ?? []
        self.appleOrders = waiting.filter { $0["from"] as? String == "apple" }.compactMap { $0["order"] as? String }
        self.hasOtherWaiting = waiting.contains { $0["from"] as? String != "apple" }
        self.canChangeReview = (appConfiguration.data?["phno_api_layer"] as? Double ?? 0) >= phnoVerifiedReviewApiLayer
    }
    
    static func productId(months: Int32) -> String {
        return "phnogram.verified.\(months)m"
    }
}

private final class PhnoVerifiedControllerArguments {
    let buy: (InAppPurchaseManager.Product) -> Void
    let askAgain: () -> Void
    let withdraw: () -> Void
    let askAppleForRefund: (String) -> Void
    
    init(buy: @escaping (InAppPurchaseManager.Product) -> Void, askAgain: @escaping () -> Void, withdraw: @escaping () -> Void, askAppleForRefund: @escaping (String) -> Void) {
        self.buy = buy
        self.askAgain = askAgain
        self.withdraw = withdraw
        self.askAppleForRefund = askAppleForRefund
    }
}

private enum PhnoVerifiedEntry: ItemListNodeEntry {
    case status(String, String)
    case review(String, String)
    case reason(String)
    case askAgain(String)
    case withdraw(String)
    case refund(Int32, String, String)
    case about(String)
    case product(Int32, String, InAppPurchaseManager.Product, Bool)
    case pricesMissing(String)
    case info(String)
    
    var section: ItemListSectionId {
        switch self {
        case .status, .review, .reason, .askAgain, .withdraw, .refund, .about:
            return 0
        case .product, .pricesMissing, .info:
            return 1
        }
    }
    
    var stableId: Int32 {
        switch self {
        case .status:
            return 0
        case .review:
            return 1
        case .reason:
            return 2
        case .askAgain:
            return 3
        case .withdraw:
            return 4
        case let .refund(index, _, _):
            return 5 + index
        case .about:
            return 99
        case let .product(months, _, _, _):
            return 100 + months
        case .pricesMissing:
            return 999
        case .info:
            return 1000
        }
    }
    
    static func <(lhs: PhnoVerifiedEntry, rhs: PhnoVerifiedEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }
    
    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! PhnoVerifiedControllerArguments
        switch self {
        case let .status(title, value), let .review(title, value):
            return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, title: title, label: value, sectionId: self.section, style: .blocks, disclosureStyle: .none, action: nil)
        case let .about(text), let .info(text), let .reason(text), let .pricesMissing(text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        case let .askAgain(title):
            return ItemListActionItem(presentationData: presentationData, systemStyle: .glass, title: title, kind: .generic, alignment: .natural, sectionId: self.section, style: .blocks, action: {
                arguments.askAgain()
            })
        case let .withdraw(title):
            return ItemListActionItem(presentationData: presentationData, systemStyle: .glass, title: title, kind: .destructive, alignment: .natural, sectionId: self.section, style: .blocks, action: {
                arguments.withdraw()
            })
        case let .refund(_, title, order):
            return ItemListActionItem(presentationData: presentationData, systemStyle: .glass, title: title, kind: .destructive, alignment: .natural, sectionId: self.section, style: .blocks, action: {
                arguments.askAppleForRefund(order)
            })
        case let .product(_, title, product, isEnabled):
            return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, title: title, enabled: isEnabled, label: product.price, sectionId: self.section, style: .blocks, disclosureStyle: .none, action: {
                arguments.buy(product)
            })
        }
    }
}

/// Status and Apple in-app purchase of Phnogram Verified. Shown only when the server allows buying in this app.
public func phnoVerifiedController(context: AccountContext) -> ViewController {
    let isBuying = ValuePromise(false, ignoreRepeated: true)
    let buyDisposable = MetaDisposable()
    let reviewDisposable = MetaDisposable()
    let reloadDisposable = MetaDisposable()
    var presentImpl: ((ViewController) -> Void)?
    var windowSceneImpl: (() -> UIWindowScene?)?
    
    let reload: () -> Void = {
        reloadDisposable.set(context.engine.payments.phnoReloadAppConfiguration().start())
    }
    
    let showText: (String) -> Void = { text in
        let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
        presentImpl?(textAlertController(context: context, title: nil, text: text, actions: [TextAlertAction(type: .defaultAction, title: strings.Common_OK, action: {})]))
    }
    
    let changeReview: (Signal<Never, PhnoVerifiedReviewError>, String) -> Void = { request, doneText in
        reviewDisposable.set((request
        |> deliverOnMainQueue).start(error: { error in
            reload()
            let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
            switch error {
            case .notPossible:
                showText(strings.PhnoVerified_ReviewChanged)
            case .generic:
                showText(strings.Login_UnknownError)
            }
        }, completed: {
            reload()
            showText(doneText)
        }))
    }
    
    let arguments = PhnoVerifiedControllerArguments(buy: { product in
        guard let inAppPurchaseManager = context.inAppPurchaseManager else {
            return
        }
        isBuying.set(true)
        // The server grants what the signed product id stands for; this purpose only has to exist.
        let (currency, amount) = product.priceCurrencyAndAmount
        let purpose: AppStoreTransactionPurpose = .lunins(count: 0, currency: currency, amount: amount, peerId: nil)
        let purchase = context.engine.payments.canPurchasePremium(purpose: purpose)
        |> castError(InAppPurchaseManager.PurchaseError.self)
        |> mapToSignal { isAvailable -> Signal<InAppPurchaseManager.PurchaseState, InAppPurchaseManager.PurchaseError> in
            if !isAvailable {
                return .fail(.notAllowed)
            }
            return inAppPurchaseManager.buyProduct(product, purpose: purpose, reportPending: true)
        }
        buyDisposable.set((purchase
        |> deliverOnMainQueue).start(next: { state in
            switch state {
            case .waiting:
                break
            case .pending:
                // A parent has to approve it; Apple says so itself.
                isBuying.set(false)
            case .purchased:
                isBuying.set(false)
                reload()
                showText(context.sharedContext.currentPresentationData.with { $0 }.strings.PhnoVerified_Paid)
            }
        }, error: { error in
            isBuying.set(false)
            let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
            switch error {
            case .cancelled:
                break
            case .assignFailed:
                showText(strings.PhnoPurchase_NotCredited)
            case .network:
                showText(strings.Premium_Purchase_ErrorNetwork)
            case .notAllowed:
                showText(strings.Premium_Purchase_ErrorNotAllowed)
            case .cantMakePayments:
                showText(strings.Premium_Purchase_ErrorCantMakePayments)
            case .generic, .tryLater:
                showText(strings.Premium_Purchase_ErrorUnknown)
            }
        }))
    }, askAgain: {
        changeReview(context.engine.payments.phnoAskVerifiedReview(), context.sharedContext.currentPresentationData.with { $0 }.strings.PhnoVerified_AskedAgain)
    }, withdraw: {
        let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
        presentImpl?(textAlertController(context: context, title: strings.PhnoVerified_Withdraw, text: strings.PhnoVerified_WithdrawText, actions: [
            TextAlertAction(type: .genericAction, title: strings.Common_Cancel, action: {}),
            TextAlertAction(type: .destructiveAction, title: strings.PhnoVerified_Withdraw, action: {
                changeReview(context.engine.payments.phnoWithdrawVerifiedReview(), strings.PhnoVerified_Withdrawn)
            })
        ]))
    }, askAppleForRefund: { order in
        let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
        guard #available(iOS 15.0, *), let transactionId = UInt64(order), let windowScene = windowSceneImpl?() else {
            showText(strings.PhnoVerified_RefundElsewhere)
            return
        }
        Task { @MainActor in
            do {
                let status = try await StoreKit.Transaction.beginRefundRequest(for: transactionId, in: windowScene)
                if case .success = status {
                    showText(strings.PhnoVerified_RefundAsked)
                }
            } catch {
                showText(strings.PhnoVerified_RefundElsewhere)
            }
        }
    })
    
    let plan = context.engine.data.subscribe(PhnogramEngine.EngineData.Item.Configuration.App())
    |> map { PhnoVerifiedPlan(appConfiguration: $0) }
    |> distinctUntilChanged
    |> beforeNext { plan in
        context.inAppPurchaseManager?.offer(productIds: plan.months.map { PhnoVerifiedPlan.productId(months: $0) })
    }
    let products = context.inAppPurchaseManager?.availableProducts ?? .single([])
    
    let signal = combineLatest(queue: .mainQueue(), context.sharedContext.presentationData, plan, products, isBuying.get())
    |> map { presentationData, plan, products, isBuying -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let strings = presentationData.strings
        var entries: [PhnoVerifiedEntry] = []
        if Double(plan.activeUntil) > Date().timeIntervalSince1970 {
            entries.append(.status(strings.PhnoVerified_ActiveUntil, stringForMediumDate(timestamp: plan.activeUntil, strings: strings, dateTimeFormat: presentationData.dateTimeFormat, withTime: false)))
        }
        if plan.waitingMonths > 0 {
            let months = strings.MessageTimer_Months(plan.waitingMonths)
            // Paid is not active: the months start on the day of approval.
            entries.append(.review(plan.review == "rejected" ? strings.PhnoVerified_ChangesNeeded : strings.PhnoVerified_Waiting, months))
        } else if plan.review == "refused" {
            entries.append(.review(strings.PhnoVerified_Review, strings.PhnoVerified_Refused))
        }
        if ["rejected", "refused"].contains(plan.review) && !plan.reason.isEmpty {
            entries.append(.reason(plan.reason))
        }
        if plan.canChangeReview && plan.canAskAgain {
            entries.append(.askAgain(strings.PhnoVerified_AskAgain))
        }
        if plan.canChangeReview && plan.waitingMonths > 0 {
            if plan.hasOtherWaiting {
                entries.append(.withdraw(strings.PhnoVerified_Withdraw))
            }
            for (index, order) in plan.appleOrders.enumerated().prefix(20) {
                entries.append(.refund(Int32(index), strings.PhnoVerified_AppleRefund, order))
            }
        }
        entries.append(.about(strings.PhnoVerified_About))
        for months in plan.months {
            if let product = products.first(where: { $0.id == PhnoVerifiedPlan.productId(months: months) }) {
                entries.append(.product(months, strings.MessageTimer_Months(months), product, !isBuying))
            }
        }
        // The purchase manager asks Apple again every ten seconds.
        if !plan.months.isEmpty && !entries.contains(where: { if case .product = $0 { return true } else { return false } }) {
            entries.append(.pricesMissing(strings.PhnoPurchase_PricesLoading))
        }
        entries.append(.info(strings.PhnoVerified_Info))
        
        let itemListData = ItemListPresentationData(presentationData)
        let controllerState = ItemListControllerState(presentationData: itemListData, title: .text(strings.PhnoVerified_Title), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: strings.Common_Back))
        let listState = ItemListNodeState(presentationData: itemListData, entries: entries, style: .blocks)
        return (controllerState, (listState, arguments))
    }
    
    let controller = ItemListController(context: context, state: signal)
    presentImpl = { [weak controller] alert in
        controller?.present(alert, in: .window(.root))
    }
    windowSceneImpl = { [weak controller] in
        return controller?.view.window?.windowScene
    }
    reload()
    return controller
}
