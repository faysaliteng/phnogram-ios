import Foundation
import UIKit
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
    
    init(appConfiguration: AppConfiguration) {
        let plan = appConfiguration.data?["phno_plan"] as? [String: Any]
        let prices = plan?["prices"] as? [[String: Any]] ?? []
        self.months = prices.compactMap { ($0["months"] as? Double).flatMap { Int32(exactly: $0) } }
        self.activeUntil = (plan?["active_until"] as? Double).flatMap { Int32(exactly: $0) } ?? 0
    }
    
    static func productId(months: Int32) -> String {
        return "phnogram.verified.\(months)m"
    }
}

private final class PhnoVerifiedControllerArguments {
    let buy: (InAppPurchaseManager.Product) -> Void
    
    init(buy: @escaping (InAppPurchaseManager.Product) -> Void) {
        self.buy = buy
    }
}

private enum PhnoVerifiedEntry: ItemListNodeEntry {
    case status(String, String)
    case about(String)
    case product(Int32, String, InAppPurchaseManager.Product, Bool)
    case info(String)
    
    var section: ItemListSectionId {
        switch self {
        case .status, .about:
            return 0
        case .product, .info:
            return 1
        }
    }
    
    var stableId: Int32 {
        switch self {
        case .status:
            return 0
        case .about:
            return 1
        case let .product(months, _, _, _):
            return 100 + months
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
        case let .status(title, value):
            return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, title: title, label: value, sectionId: self.section, style: .blocks, disclosureStyle: .none, action: nil)
        case let .about(text), let .info(text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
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
    var presentImpl: ((ViewController) -> Void)?
    
    let showText: (String) -> Void = { text in
        let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
        presentImpl?(textAlertController(context: context, title: nil, text: text, actions: [TextAlertAction(type: .defaultAction, title: strings.Common_OK, action: {})]))
    }
    
    let arguments = PhnoVerifiedControllerArguments(buy: { product in
        guard let inAppPurchaseManager = context.inAppPurchaseManager else {
            return
        }
        isBuying.set(true)
        // The server grants what the signed product id stands for; this purpose only has to exist.
        let (currency, amount) = product.priceCurrencyAndAmount
        let purpose: AppStoreTransactionPurpose = .stars(count: 0, currency: currency, amount: amount, peerId: nil)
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
    })
    
    let plan = context.engine.data.subscribe(TelegramEngine.EngineData.Item.Configuration.App())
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
        entries.append(.about(strings.PhnoVerified_About))
        for months in plan.months {
            if let product = products.first(where: { $0.id == PhnoVerifiedPlan.productId(months: months) }) {
                entries.append(.product(months, strings.MessageTimer_Months(months), product, !isBuying))
            }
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
    return controller
}
