import Foundation
import Postbox
import SwiftSignalKit

/// Products, orders, payment requests, split payments and events travel as ordinary text messages. Their first line is a link
/// `https://phog.live/<kind>/<id>`, which names the thing on the server that the message shows.
public struct PhnoCard: Hashable {
    public enum Kind: String {
        case product
        case order
        case paymentRequest = "payreq"
        case split
        case event
    }
    
    public let kind: Kind
    public let id: Int64
    
    public init(kind: Kind, id: Int64) {
        self.kind = kind
        self.id = id
    }
    
    public init?(url: String) {
        guard let components = URLComponents(string: url), components.scheme == "https", components.host == "phog.live", components.query == nil, components.fragment == nil else {
            return nil
        }
        let path = components.path.split(separator: "/")
        guard path.count == 2, let kind = Kind(rawValue: String(path[0])), path[1].allSatisfy({ ("0" ... "9").contains($0) }), let id = Int64(path[1]) else {
            return nil
        }
        self.init(kind: kind, id: id)
    }
    
    /// Links further down in a message are links someone wrote, not a card.
    public init?(message: Message) {
        // An event's title comes after a calendar emoji and a space.
        let titleOffset = 3
        guard message.id.namespace == Namespaces.Message.Cloud, let entities = message.attributes.first(where: { $0 is TextEntitiesMessageAttribute }) as? TextEntitiesMessageAttribute else {
            return nil
        }
        for entity in entities.entities {
            if case let .TextUrl(url) = entity.type, entity.range.lowerBound <= titleOffset, let card = PhnoCard(url: url) {
                self = card
                return
            }
        }
        return nil
    }
    
    /// Who sells the product of a card: a forwarded card still belongs to the shop it came from.
    public static func sellerId(message: Message) -> EnginePeer.Id? {
        guard let peerId = message.forwardInfo?.author?.id ?? message.author?.id, peerId.namespace == Namespaces.Peer.CloudUser else {
            return nil
        }
        return peerId
    }
}

public enum PhnoCardState: Equatable {
    case product(PhnoProduct)
    case order(PhnoOrder)
    case paymentRequest(PhnoPaymentRequest)
    case splitPayment(PhnoSplitPayment)
    case event(PhnoEvent)
    /// Deleted, or not for the current user.
    case unavailable
}

/// A button below a card. The raw value is its callback data.
public enum PhnoCardAction: String {
    case addToCart = "phno:cart"
    case openShop = "phno:shop"
    case acceptOrder = "phno:order:1"
    case shipOrder = "phno:order:2"
    case finishOrder = "phno:order:3"
    case cancelOrder = "phno:order:4"
    case payRequest = "phno:payreq:pay"
    case declineRequest = "phno:payreq:1"
    case cancelRequest = "phno:payreq:2"
    case remindRequest = "phno:payreq:3"
    case markRequestPaid = "phno:payreq:4"
    case payShare = "phno:split:pay"
    case markSharePaid = "phno:split:1"
    case markShareUnpaid = "phno:split:0"
    case openSplit = "phno:split:members"
    case cancelSplit = "phno:split:cancel"
    case eventGoing = "phno:event:1"
    case eventMaybe = "phno:event:2"
    case eventDeclined = "phno:event:3"
    
    /// Rows of buttons, the same ones as below a card of the web app.
    public static func rows(state: PhnoCardState, accountPeerId: EnginePeer.Id) -> [[PhnoCardAction]] {
        switch state {
        case let .product(product):
            return [product.sellerId == accountPeerId ? [.openShop] : [.addToCart, .openShop]]
        case let .order(order):
            let isSeller = order.sellerId == accountPeerId
            var rows: [[PhnoCardAction]] = []
            if isSeller, let next = order.status.next {
                rows.append([next == .accepted ? .acceptOrder : (next == .shipped ? .shipOrder : .finishOrder)])
            }
            if order.status == .placed || (isSeller && order.status.next != nil) {
                rows.append([.cancelOrder])
            }
            return rows
        case let .paymentRequest(request):
            guard request.status == .open else {
                return []
            }
            if request.toId == accountPeerId {
                return [[.payRequest, .declineRequest]]
            }
            return [[.markRequestPaid], [.remindRequest, .cancelRequest]]
        case let .splitPayment(split):
            guard !split.isCancelled else {
                return []
            }
            var rows: [[PhnoCardAction]] = []
            if let mine = split.shares.first(where: { $0.userId == accountPeerId }) {
                if mine.isPaid {
                    rows.append([.markShareUnpaid])
                } else {
                    rows.append(split.link.isEmpty ? [.markSharePaid] : [.payShare, .markSharePaid])
                }
            }
            if split.fromId == accountPeerId {
                rows.append([.openSplit, .cancelSplit])
            }
            return rows
        case .event:
            return [[.eventGoing, .eventMaybe], [.eventDeclined]]
        case .unavailable:
            return []
        }
    }
}

/// What the server said about the cards that were on screen. Every edit of a message lets its card ask again; until that answer
/// is there the buttons stay as they were.
final class PhnoCardAnswers {
    private struct Key: Hashable {
        let accountPeerId: PeerId
        let kind: PhnoCard.Kind
        /// The seller for products, which are only sent as a whole shop.
        let id: Int64
    }
    
    private enum Answer {
        case card(PhnoCardState)
        case products([PhnoProduct])
    }
    
    private struct Entry {
        var answer: Answer?
        /// The text of each message when it last asked. Not a set of all texts: a card can return to an earlier one.
        var askedRevisions: [MessageId: String] = [:]
        var requestIndex = 0
        var isLoading = false
        var waiting: [MessageId: () -> Void] = [:]
    }
    
    private let entries = Atomic<[Key: Entry]>(value: [:])
    
    func state(account: Account, message: Message, card: PhnoCard, loaded: @escaping () -> Void) -> PhnoCardState? {
        guard card.kind == .product else {
            let key = Key(accountPeerId: account.peerId, kind: card.kind, id: card.id)
            guard case let .card(state)? = self.ask(key: key, isEnough: { _ in false }, joinsRunningRequest: false, revision: message.text, messageId: message.id, request: self.request(account: account, card: card), loaded: loaded) else {
                return nil
            }
            return state
        }
        guard let sellerId = PhnoCard.sellerId(message: message) else {
            return .unavailable
        }
        let key = Key(accountPeerId: account.peerId, kind: .product, id: sellerId.id._internalGetInt64Value())
        let request = PhnogramEngine.Phno(account: account).catalog(sellerId: sellerId)
        |> map { catalog -> Answer? in
            return .products(catalog.products)
        }
        |> `catch` { error -> Signal<Answer?, NoError> in
            return .single(error.isFinal ? .products([]) : nil)
        }
        // A shop that was read before may have got the product since, so each missing product asks once.
        let isKnown: (Answer) -> Bool = { answer in
            guard case let .products(products) = answer else {
                return false
            }
            return products.contains(where: { $0.id == card.id })
        }
        guard case let .products(products)? = self.ask(key: key, isEnough: isKnown, joinsRunningRequest: true, revision: "\(card.id)", messageId: message.id, request: request, loaded: loaded) else {
            return nil
        }
        return products.first(where: { $0.id == card.id }).map { PhnoCardState.product($0) } ?? .unavailable
    }
    
    func set(account: Account, card: PhnoCard, state: PhnoCardState) {
        self.set(key: Key(accountPeerId: account.peerId, kind: card.kind, id: card.id), answer: .card(state))
    }
    
    func set(account: Account, sellerId: PeerId, products: [PhnoProduct]) {
        self.set(key: Key(accountPeerId: account.peerId, kind: .product, id: sellerId.id._internalGetInt64Value()), answer: .products(products))
    }
    
    private func set(key: Key, answer: Answer) {
        let _ = self.entries.modify { entries in
            var entries = entries
            var entry = entries[key] ?? Entry()
            entry.answer = answer
            entries[key] = entry
            return entries
        }
    }
    
    /// The request answers nil when it is worth asking again later.
    private func ask(key: Key, isEnough: (Answer) -> Bool, joinsRunningRequest: Bool, revision: String, messageId: MessageId, request: Signal<Answer?, NoError>, loaded: @escaping () -> Void) -> Answer? {
        var answer: Answer?
        var newRequestIndex: Int?
        let _ = self.entries.modify { entries in
            var entries = entries
            var entry = entries[key] ?? Entry()
            answer = entry.answer
            newRequestIndex = nil
            if let answer, isEnough(answer) {
                return entries
            }
            if entry.askedRevisions[messageId] != revision && !(joinsRunningRequest && entry.isLoading) {
                entry.askedRevisions[messageId] = revision
                entry.requestIndex += 1
                entry.isLoading = true
                newRequestIndex = entry.requestIndex
            }
            if entry.isLoading {
                entry.waiting[messageId] = loaded
            }
            entries[key] = entry
            return entries
        }
        if let newRequestIndex {
            let _ = (request
            |> deliverOnMainQueue).startStandalone(next: { [weak self] answer in
                self?.finish(key: key, requestIndex: newRequestIndex, answer: answer)
            })
        }
        return answer
    }
    
    private func finish(key: Key, requestIndex: Int, answer: Answer?) {
        var waiting: [() -> Void] = []
        let _ = self.entries.modify { entries in
            waiting = []
            guard var entry = entries[key], entry.requestIndex == requestIndex else {
                return entries
            }
            if let answer {
                waiting = Array(entry.waiting.values)
                entry.answer = answer
            } else {
                // The old answer stays, and the next time a message is laid out it asks again.
                entry.askedRevisions = [:]
            }
            entry.isLoading = false
            entry.waiting = [:]
            var entries = entries
            entries[key] = entry
            return entries
        }
        for loaded in waiting {
            loaded()
        }
    }
    
    private func request(account: Account, card: PhnoCard) -> Signal<Answer?, NoError> {
        return PhnogramEngine.Phno(account: account).cardState(card: card)
        |> map { state -> Answer? in
            return .card(state)
        }
        |> `catch` { _ -> Signal<Answer?, NoError> in
            return .single(nil)
        }
    }
}

let phnoCardAnswers = PhnoCardAnswers()

/// For the layout of messages, so it can be called from any queue. Nil while the server has not answered; `loaded` is called on
/// the main queue once it has.
public func phnoCardState(account: Account, message: Message, card: PhnoCard, loaded: @escaping () -> Void) -> PhnoCardState? {
    return phnoCardAnswers.state(account: account, message: message, card: card, loaded: loaded)
}

public extension PhnogramEngine.Phno {
    /// Orders, payment requests, split payments and events. Products come with their shop: see `catalog`.
    func cardState(card: PhnoCard) -> Signal<PhnoCardState, PhnoError> {
        let state: Signal<PhnoCardState, PhnoError>
        switch card.kind {
        case .product:
            state = .single(.unavailable)
        case .order:
            state = self.order(id: card.id) |> map { PhnoCardState.order($0) }
        case .paymentRequest:
            state = self.paymentRequest(id: card.id) |> map { PhnoCardState.paymentRequest($0) }
        case .split:
            state = self.splitPayment(id: card.id) |> map { PhnoCardState.splitPayment($0) }
        case .event:
            state = self.event(id: card.id) |> map { PhnoCardState.event($0) }
        }
        return state
        |> `catch` { error -> Signal<PhnoCardState, PhnoError> in
            return error.isFinal ? .single(.unavailable) : .fail(error)
        }
    }
}

public extension PhnogramEngine.Phno {
    /// Does what a button asks of the server. Nil for the buttons that only open something. `state` is what the button was shown for.
    func perform(action: PhnoCardAction, card: PhnoCard, state: PhnoCardState?) -> Signal<Never, PhnoError>? {
        switch action {
        case .addToCart, .openShop, .payRequest, .payShare, .openSplit:
            return nil
        case .acceptOrder:
            return self.setOrderStatus(id: card.id, status: .accepted)
        case .shipOrder:
            return self.setOrderStatus(id: card.id, status: .shipped)
        case .finishOrder:
            return self.setOrderStatus(id: card.id, status: .done)
        case .cancelOrder:
            return self.setOrderStatus(id: card.id, status: .cancelled)
        case .declineRequest:
            return self.updatePaymentRequest(id: card.id, action: .decline)
        case .cancelRequest:
            return self.updatePaymentRequest(id: card.id, action: .cancel)
        case .remindRequest:
            return self.updatePaymentRequest(id: card.id, action: .remind)
        case .markRequestPaid:
            return self.updatePaymentRequest(id: card.id, action: .markPaid)
        case .markSharePaid:
            return self.setSplitPaid(id: card.id, userId: self.account.peerId, isPaid: true) |> ignoreValues
        case .markShareUnpaid:
            return self.setSplitPaid(id: card.id, userId: self.account.peerId, isPaid: false) |> ignoreValues
        case .cancelSplit:
            return self.cancelSplitPayment(id: card.id) |> ignoreValues
        case .eventGoing:
            return self.answer(.going, card: card, state: state)
        case .eventMaybe:
            return self.answer(.maybe, card: card, state: state)
        case .eventDeclined:
            return self.answer(.declined, card: card, state: state)
        }
    }
    
    /// The same answer a second time takes it back.
    private func answer(_ response: PhnoEvent.Response, card: PhnoCard, state: PhnoCardState?) -> Signal<Never, PhnoError> {
        var response = response
        if case let .event(event)? = state, event.myResponse == response {
            response = .noAnswer
        }
        return self.respondToEvent(id: card.id, response: response) |> ignoreValues
    }
}
