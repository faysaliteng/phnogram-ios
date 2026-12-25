import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import ItemListUI
import PresentationDataUtils
import AccountContext
import LocalizedPeerData
import TelegramStringFormatting

/// An order, a payment request, a split payment or an event with all it holds and what the current user can do about it.
/// For products open `phnoShopController`.
public func phnoCardController(context: AccountContext, card: PhnoCard) -> ViewController {
    return PhnoCardScreen(context: context, card: card).controller()
}

/// The payment link behind a card's Pay button.
public func phnoCardPaymentLink(state: PhnoCardState) -> String? {
    switch state {
    case let .paymentRequest(request):
        return request.link
    case let .splitPayment(split):
        return split.link
    default:
        return nil
    }
}

/// The title of a card is a link to what the card shows. False for any other link.
public func phnoOpenCardLink(context: AccountContext, url: String, push: @escaping (ViewController) -> Void) -> Bool {
    guard let card = PhnoCard(url: url) else {
        return false
    }
    phnoOpenCard(context: context, card: card, push: push)
    return true
}

public func phnoOpenCard(context: AccountContext, card: PhnoCard, push: @escaping (ViewController) -> Void) {
    guard card.kind == .product else {
        push(phnoCardController(context: context, card: card))
        return
    }
    let _ = (context.engine.phno.product(id: card.id)
    |> deliverOnMainQueue).startStandalone(next: { product in
        push(phnoShopController(context: context, sellerId: product.sellerId, productId: product.id))
    }, error: { error in
        context.sharedContext.presentGlobalController(phnoErrorAlert(context: context, error: error), nil)
    })
}

private struct PhnoCardScreenState: Equatable {
    var card: PhnoCardState?
    var error: PhnoError?
    var peers: [EnginePeer.Id: EnginePeer] = [:]
    var isBusy = false
}

private final class PhnoCardScreen {
    private let context: AccountContext
    private let card: PhnoCard
    private let state = PhnoFormState(PhnoCardScreenState())
    private let loadDisposable = MetaDisposable()
    private let peersDisposable = MetaDisposable()
    private let actionDisposable = MetaDisposable()
    
    init(context: AccountContext, card: PhnoCard) {
        self.context = context
        self.card = card
        self.load()
    }
    
    deinit {
        self.loadDisposable.dispose()
        self.peersDisposable.dispose()
        self.actionDisposable.dispose()
    }
    
    func controller() -> ViewController {
        return phnoFormController(context: self.context, state: self.state.signal, disposable: EmptyDisposable, form: { presentationData, state in
            return self.form(presentationData: presentationData, state: state)
        })
    }
    
    private func load() {
        self.loadDisposable.set((self.context.engine.phno.cardState(card: self.card)
        |> deliverOnMainQueue).start(next: { [weak self] card in
            self?.state.update { $0.card = card }
            self?.loadPeers(card: card)
        }, error: { [weak self] error in
            self?.state.update { $0.error = error }
        }))
    }
    
    private func loadPeers(card: PhnoCardState) {
        let ids: [EnginePeer.Id]
        switch card {
        case let .splitPayment(split):
            ids = split.shares.map { $0.userId }
        case let .event(event):
            ids = event.goingIds + event.maybeIds + event.declinedIds
        case let .order(order):
            ids = [order.buyerId, order.sellerId]
        case let .paymentRequest(request):
            ids = [request.fromId, request.toId]
        case let .offers(offers):
            ids = [offers.businessId]
        case .product, .unavailable:
            return
        }
        self.peersDisposable.set((self.context.engine.data.get(EngineDataMap(Set(ids).map(PhnogramEngine.EngineData.Item.Peer.Peer.init(id:))))
        |> deliverOnMainQueue).start(next: { [weak self] peers in
            self?.state.update { $0.peers = peers.compactMapValues { $0 } }
        }))
    }
    
    private func perform(_ request: Signal<Never, PhnoError>) {
        guard !self.state.current.isBusy else {
            return
        }
        self.state.update { $0.isBusy = true }
        let context = self.context
        self.actionDisposable.set((request
        |> deliverOnMainQueue).start(error: { [weak self] error in
            self?.state.update { $0.isBusy = false }
            context.sharedContext.presentGlobalController(phnoErrorAlert(context: context, error: error), nil)
        }, completed: { [weak self] in
            self?.state.update { $0.isBusy = false }
            self?.load()
        }))
    }
    
    private func perform(_ action: PhnoCardAction) {
        guard let state = self.state.current.card else {
            return
        }
        if let request = self.context.engine.phno.perform(action: action, card: self.card, state: state) {
            self.perform(request)
        } else if let link = phnoCardPaymentLink(state: state) {
            phnoOpenLink(context: self.context, url: link)
        }
    }
    
    // MARK: Form
    
    private func form(presentationData: PresentationData, state: PhnoCardScreenState) -> PhnoForm {
        let strings = presentationData.strings
        guard let card = state.card else {
            return PhnoForm(title: self.title(strings: strings), isLoading: state.error == nil, emptyText: state.error.flatMap { phnoErrorText($0, strings: strings) })
        }
        var form = PhnoForm(title: self.title(strings: strings))
        switch card {
        case .product, .unavailable:
            form.emptyText = self.unavailableText(strings: strings)
            return form
        case let .order(order):
            form.sections = self.orderSections(order, state: state, presentationData: presentationData)
        case let .paymentRequest(request):
            form.sections = self.requestSections(request, state: state, presentationData: presentationData)
        case let .splitPayment(split):
            form.sections = self.splitSections(split, state: state, presentationData: presentationData)
        case let .event(event):
            form.sections = self.eventSections(event, state: state, presentationData: presentationData)
        case let .offers(offers):
            form.sections = [self.personRows(offers.businessId, offers.businessId, state: state)]
        }
        let actions = PhnoCardAction.rows(state: card, accountPeerId: self.context.account.peerId).flatMap({ $0 }).filter({ $0 != .openSplit })
        if !actions.isEmpty {
            form.sections.append(actions.map { action in
                let isDestructive = action == .cancelOrder || action == .cancelSplit || action == .cancelRequest || action == .declineRequest || action == .stopOffers
                let kind: ItemListActionKind = state.isBusy ? .disabled : (isDestructive ? .destructive : .generic)
                return PhnoRow(action.rawValue, .button(title: phnoCardActionTitle(action, state: card, strings: strings), kind: kind), action: { [weak self] in
                    self?.perform(action)
                })
            })
        }
        return form
    }
    
    private func title(strings: PresentationStrings) -> String {
        switch self.card.kind {
        case .product:
            return strings.PhnoProduct_Send
        case .order:
            return strings.PhnoOrder_Title("\(self.card.id % 1_000_000)").string
        case .paymentRequest:
            return strings.PhnoPayRequest_Title
        case .split:
            return strings.PhnoSplit_Title
        case .event:
            return strings.PhnoEvent_Menu
        case .offers:
            return strings.PhnoOffers_Title
        }
    }
    
    private func unavailableText(strings: PresentationStrings) -> String {
        switch self.card.kind {
        case .product:
            return strings.PhnoProduct_Unavailable
        case .order:
            return strings.PhnoOrder_Unavailable
        case .paymentRequest:
            return strings.PhnoPayRequest_Unavailable
        case .split:
            return strings.PhnoSplit_Unavailable
        case .event:
            return strings.PhnoEvent_Unavailable
        case .offers:
            return strings.PhnoOffers_Unavailable
        }
    }
    
    /// The other side of an order or a request.
    private func personRows(_ first: EnginePeer.Id, _ second: EnginePeer.Id, state: PhnoCardScreenState) -> [PhnoRow] {
        guard let peer = state.peers[first == self.context.account.peerId ? second : first] else {
            return []
        }
        return [PhnoRow("person", .person(peer, label: "", isChecked: nil))]
    }
    
    private func orderSections(_ order: PhnoOrder, state: PhnoCardScreenState, presentationData: PresentationData) -> [[PhnoRow]] {
        let strings = presentationData.strings
        var items = order.items.enumerated().map { index, item in
            return PhnoRow("item-\(index)", .value(title: "\(item.quantity) × \(item.title)", label: PhnoMoney.text(item.price * Int64(item.quantity), currency: order.currency)))
        }
        items.append(PhnoRow("total", .value(title: strings.PhnoCart_Total, label: PhnoMoney.text(order.total, currency: order.currency))))
        let status: String
        switch order.status {
        case .placed:
            status = strings.PhnoOrder_Placed
        case .accepted:
            status = strings.PhnoOrder_Accepted
        case .shipped:
            status = strings.PhnoOrder_Shipped
        case .done:
            status = strings.PhnoOrder_Done
        case .cancelled:
            status = strings.PhnoOrder_Cancelled
        }
        return [self.personRows(order.buyerId, order.sellerId, state: state), items, self.noteRows(order.note), [PhnoRow("status", .text(status))]]
    }
    
    private func requestSections(_ request: PhnoPaymentRequest, state: PhnoCardScreenState, presentationData: PresentationData) -> [[PhnoRow]] {
        let strings = presentationData.strings
        let status: String
        switch request.status {
        case .open:
            status = strings.PhnoPayRequest_Open
        case .declined:
            status = strings.PhnoPayRequest_Declined
        case .cancelled:
            status = strings.PhnoPayRequest_Cancelled
        case .paid:
            status = strings.PhnoPayRequest_Paid
        }
        return [
            self.personRows(request.fromId, request.toId, state: state),
            [PhnoRow("amount", .value(title: strings.PhnoPayRequest_Amount, label: PhnoMoney.text(request.amount, currency: request.currency)))],
            self.noteRows(request.note),
            [PhnoRow("status", .text(status))]
        ]
    }
    
    private func splitSections(_ split: PhnoSplitPayment, state: PhnoCardScreenState, presentationData: PresentationData) -> [[PhnoRow]] {
        let strings = presentationData.strings
        let canMark = split.fromId == self.context.account.peerId && !split.isCancelled
        let shares = split.shares.map { share -> PhnoRow in
            let amount = PhnoMoney.text(share.amount, currency: split.currency)
            let id = "share-\(share.userId.toInt64())"
            // The requester says who has paid by a tap on the person.
            var mark: (() -> Void)?
            if canMark {
                mark = { [weak self] in
                    self?.toggleShare(userId: share.userId)
                }
            }
            guard let peer = state.peers[share.userId] else {
                return PhnoRow(id, .check(title: amount, isChecked: share.isPaid), action: mark)
            }
            return PhnoRow(id, .person(peer, label: amount, isChecked: share.isPaid), action: mark)
        }
        let status = split.isCancelled ? strings.PhnoSplit_Cancelled : strings.PhnoSplit_PaidCount("\(split.paidCount)", "\(split.shares.count)").string
        return [
            [PhnoRow("amount", .value(title: strings.PhnoPayRequest_Amount, label: PhnoMoney.text(split.total, currency: split.currency)))],
            self.noteRows(split.note),
            shares + [PhnoRow("status", .note(status))]
        ]
    }
    
    private func toggleShare(userId: EnginePeer.Id) {
        guard case let .splitPayment(split)? = self.state.current.card, let share = split.shares.first(where: { $0.userId == userId }) else {
            return
        }
        self.perform(self.context.engine.phno.setSplitPaid(id: split.id, userId: userId, isPaid: !share.isPaid) |> ignoreValues)
    }
    
    private func eventSections(_ event: PhnoEvent, state: PhnoCardScreenState, presentationData: PresentationData) -> [[PhnoRow]] {
        let strings = presentationData.strings
        var date = stringForMediumDate(timestamp: event.startDate, strings: strings, dateTimeFormat: presentationData.dateTimeFormat)
        if let endDate = event.endDate {
            date += " – " + stringForMediumDate(timestamp: endDate, strings: strings, dateTimeFormat: presentationData.dateTimeFormat)
        }
        var about = [PhnoRow("title", .text(event.title)), PhnoRow("date", .text(date))]
        let details: [(String, String?)] = [("place", event.place), ("callLink", event.callLink), ("description", event.description)]
        for (id, text) in details {
            if let text, !text.isEmpty {
                about.append(PhnoRow(id, .text(text)))
            }
        }
        var sections = [about]
        let answers: [(String, [EnginePeer.Id])] = [(strings.PhnoEvent_Going, event.goingIds), (strings.PhnoEvent_Maybe, event.maybeIds), (strings.PhnoEvent_Declined, event.declinedIds)]
        for (title, ids) in answers where !ids.isEmpty {
            let people = ids.compactMap { state.peers[$0] }.map { peer in
                return PhnoRow("\(title)-\(peer.id.toInt64())", .person(peer, label: "", isChecked: nil))
            }
            sections.append([PhnoRow("\(title)-count", .header("\(title): \(ids.count)".uppercased()))] + people)
        }
        return sections
    }
    
    private func noteRows(_ note: String) -> [PhnoRow] {
        return note.isEmpty ? [] : [PhnoRow("note", .text(note))]
    }
}
