import Foundation
import Postbox
import SwiftSignalKit
import MtProtoKit
internal import TelegramApi

/// What an invoice sells, as its bot declared it, and whether it can be paid in this app.
public struct PhnoGoodsClass: Equatable {
    public enum Kind {
        case physical
        case service
        case other
    }
    
    public let kind: Kind
    public let isPayable: Bool
    
    init(apiGoodsClass: Api.phno.GoodsClass) {
        switch apiGoodsClass {
        case let .goodsClass(data):
            switch data.goodsClass {
            case "physical":
                self.kind = .physical
            case "service_offline":
                self.kind = .service
            default:
                self.kind = .other
            }
            self.isPayable = (data.flags & (1 << 0)) != 0
        }
    }
}

private struct InvoiceKey: Hashable {
    let accountPeerId: PeerId
    let messageId: MessageId
}

// The invoices that were on screen. Nil while the server has not answered, and when it refused; each is asked once.
private let askedInvoices = Atomic<[InvoiceKey: PhnoGoodsClass?]>(value: [:])

/// For the layout of messages, so it can be called from any queue. `loaded` is called on the main queue once the answer is there.
public func phnoGoodsClass(account: Account, messageId: EngineMessage.Id, loaded: @escaping () -> Void) -> PhnoGoodsClass? {
    guard messageId.namespace == Namespaces.Message.Cloud else {
        return nil
    }
    let key = InvoiceKey(accountPeerId: account.peerId, messageId: messageId)
    var isAsked = false
    var known: PhnoGoodsClass?
    let _ = askedInvoices.modify { asked in
        if let value = asked[key] {
            isAsked = true
            known = value
            return asked
        }
        var updated = asked
        updated.updateValue(nil, forKey: key)
        return updated
    }
    if isAsked {
        return known
    }
    let network = account.network
    let _ = (account.postbox.transaction { transaction -> Api.InputInvoice? in
        return _internal_parseInputInvoice(transaction: transaction, source: .message(messageId))
    }
    |> mapToSignal { invoice -> Signal<PhnoGoodsClass?, NoError> in
        guard let invoice else {
            return .single(nil)
        }
        return network.request(Api.functions.phno.getGoodsClass(flags: 1 << 1, bot: nil, invoice: invoice))
        |> map { result -> PhnoGoodsClass? in
            return PhnoGoodsClass(apiGoodsClass: result)
        }
        |> `catch` { _ -> Signal<PhnoGoodsClass?, NoError> in
            return .single(nil)
        }
    }
    |> deliverOnMainQueue).startStandalone(next: { goodsClass in
        guard let goodsClass else {
            return
        }
        let _ = askedInvoices.modify { asked in
            var updated = asked
            updated.updateValue(goodsClass, forKey: key)
            return updated
        }
        loaded()
    })
    return nil
}
