import Foundation
import Postbox
import SwiftSignalKit

/// Products, orders, payment requests, split payments and events travel as ordinary text messages. Their first line is a link
/// `https://phog.live/<kind>/<id>`, which names the thing on the server that the message shows. The offers of a business are the
/// other way round: their last line is the link, and the id is the business.
public struct PhnoCard: Hashable {
    public enum Kind: String {
        case product
        case order
        case paymentRequest = "payreq"
        case split
        case event
        case offers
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
    
    /// Links in other places of a message are links someone wrote, not a card.
    public init?(message: Message) {
        // An event's title comes after a calendar emoji and a space.
        let titleOffset = 3
        guard message.id.namespace == Namespaces.Message.Cloud, let entities = message.attributes.first(where: { $0 is TextEntitiesMessageAttribute }) as? TextEntitiesMessageAttribute else {
            return nil
        }
        for entity in entities.entities {
            guard case let .TextUrl(url) = entity.type, let card = PhnoCard(url: url) else {
                continue
            }
            if card.kind == .offers ? entity.range.upperBound == (message.text as NSString).length : entity.range.lowerBound <= titleOffset {
                self = card
                return
            }
        }
        return nil
    }
}

public enum PhnoCardState: Equatable {
    case product(PhnoProduct)
    case order(PhnoOrder)
    case paymentRequest(PhnoPaymentRequest)
    case splitPayment(PhnoSplitPayment)
    case event(PhnoEvent)
    case offers(PhnoOffers)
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
    case stopOffers = "phno:offers:1"
    case resumeOffers = "phno:offers:0"
    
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
        case let .offers(offers):
            guard offers.businessId != accountPeerId else {
                return []
            }
            return [[offers.isStopped ? .resumeOffers : .stopOffers]]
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
        let card: PhnoCard
    }
    
    private struct Entry {
        var answer: PhnoCardState?
        /// The text of each message when it last asked. Not a set of all texts: a card can return to an earlier one.
        var askedRevisions: [MessageId: String] = [:]
        var requestIndex = 0
        var isLoading = false
        var waiting: [MessageId: () -> Void] = [:]
    }
    
    private let entries = Atomic<[Key: Entry]>(value: [:])
    
    func state(account: Account, message: Message, card: PhnoCard, loaded: @escaping () -> Void) -> PhnoCardState? {
        let key = Key(accountPeerId: account.peerId, card: card)
        var answer: PhnoCardState?
        var newRequestIndex: Int?
        let _ = self.entries.modify { entries in
            var entries = entries
            var entry = entries[key] ?? Entry()
            answer = entry.answer
            newRequestIndex = nil
            if entry.askedRevisions[message.id] != message.text {
                entry.askedRevisions[message.id] = message.text
                entry.requestIndex += 1
                entry.isLoading = true
                newRequestIndex = entry.requestIndex
            }
            if entry.isLoading {
                entry.waiting[message.id] = loaded
            }
            entries[key] = entry
            return entries
        }
        if let newRequestIndex {
            let _ = (PhnogramEngine.Phno(account: account).cardState(card: card)
            |> map(Optional.init)
            |> `catch` { _ -> Signal<PhnoCardState?, NoError> in
                return .single(nil)
            }
            |> deliverOnMainQueue).startStandalone(next: { [weak self] answer in
                self?.finish(key: key, requestIndex: newRequestIndex, answer: answer)
            })
        }
        return answer
    }
    
    func set(account: Account, card: PhnoCard, state: PhnoCardState) {
        let _ = self.entries.modify { entries in
            var entries = entries
            var entry = entries[Key(accountPeerId: account.peerId, card: card)] ?? Entry()
            entry.answer = state
            entries[Key(accountPeerId: account.peerId, card: card)] = entry
            return entries
        }
    }
    
    private func finish(key: Key, requestIndex: Int, answer: PhnoCardState?) {
        var waiting: [() -> Void] = []
        let _ = self.entries.modify { entries in
            waiting = []
            guard var entry = entries[key], entry.requestIndex == requestIndex else {
                return entries
            }
            // Nil when it is worth asking again later.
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
}

let phnoCardAnswers = PhnoCardAnswers()

/// For the layout of messages, so it can be called from any queue. Nil while the server has not answered; `loaded` is called on
/// the main queue once it has.
public func phnoCardState(account: Account, message: Message, card: PhnoCard, loaded: @escaping () -> Void) -> PhnoCardState? {
    return phnoCardAnswers.state(account: account, message: message, card: card, loaded: loaded)
}

public extension PhnogramEngine.Phno {
    func cardState(card: PhnoCard) -> Signal<PhnoCardState, PhnoError> {
        let state: Signal<PhnoCardState, PhnoError>
        switch card.kind {
        case .product:
            state = self.product(id: card.id) |> map { PhnoCardState.product($0) }
        case .order:
            state = self.order(id: card.id) |> map { PhnoCardState.order($0) }
        case .paymentRequest:
            state = self.paymentRequest(id: card.id) |> map { PhnoCardState.paymentRequest($0) }
        case .split:
            state = self.splitPayment(id: card.id) |> map { PhnoCardState.splitPayment($0) }
        case .event:
            state = self.event(id: card.id) |> map { PhnoCardState.event($0) }
        case .offers:
            state = self.offers(businessId: phnoUserId(card.id)) |> map { PhnoCardState.offers($0) }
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
        case .stopOffers:
            return self.setOffersStopped(businessId: phnoUserId(card.id), isStopped: true)
        case .resumeOffers:
            return self.setOffersStopped(businessId: phnoUserId(card.id), isStopped: false)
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
