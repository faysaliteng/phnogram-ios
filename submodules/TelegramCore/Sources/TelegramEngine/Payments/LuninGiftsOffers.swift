import Foundation
import Postbox
import MtProtoKit
import SwiftSignalKit
internal import TelegramApi

public enum ResolveLuninGiftOfferError {
    case generic
}

func _internal_resolveLuninGiftOffer(account: Account, messageId: EngineMessage.Id, accept: Bool) -> Signal<Never, ResolveLuninGiftOfferError> {
    var flags: Int32 = 0
    if !accept {
        flags |= (1 << 0)
    }
    return account.network.request(Api.functions.payments.resolveLuninGiftOffer(flags: flags, offerMsgId: messageId.id))
    |> mapError { _ -> ResolveLuninGiftOfferError in
        return .generic
    }
    |> mapToSignal { updates -> Signal<Never, ResolveLuninGiftOfferError> in
        account.stateManager.addUpdates(updates)
        return .complete()
    }
    |> ignoreValues
}


public enum SendLuninGiftOfferError {
    case generic
}

func _internal_sendLuninGiftOffer(account: Account, peerId: EnginePeer.Id, slug: String, amount: CurrencyAmount, duration: Int32, allowPaidLunins: Int64?) -> Signal<Never, SendLuninGiftOfferError> {
    var flags: Int32 = 0
    if let _ = allowPaidLunins {
        flags |= (1 << 0)
    }
    return account.postbox.transaction { transaction in
        return transaction.getPeer(peerId).flatMap(apiInputPeer)
    }
    |> castError(SendLuninGiftOfferError.self)
    |> mapToSignal { inputPeer -> Signal<Never, SendLuninGiftOfferError> in
        guard let inputPeer else {
            return .fail(.generic)
        }
        return account.network.request(Api.functions.payments.sendLuninGiftOffer(flags: flags, peer: inputPeer, slug: slug, price: amount.apiAmount, duration: duration, randomId: Int64.random(in: .min ..< .max), allowPaidLunins: allowPaidLunins))
        |> mapError { _ -> SendLuninGiftOfferError in
            return .generic
        }
        |> mapToSignal { updates -> Signal<Never, SendLuninGiftOfferError> in
            account.stateManager.addUpdates(updates)
            return .complete()
        }
    }
    |> ignoreValues
}
