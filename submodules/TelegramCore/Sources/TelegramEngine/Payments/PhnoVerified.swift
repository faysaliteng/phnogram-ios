import Foundation
import Postbox
import SwiftSignalKit
import MtProtoKit
internal import TelegramApi

/// The first Phnogram API layer with `askVerifiedReview` and `withdrawVerifiedReview`.
public let phnoVerifiedReviewApiLayer: Double = 20

public enum PhnoVerifiedReviewError {
    /// Nothing is waiting, or it was decided meanwhile: the new configuration says what.
    case notPossible
    case generic
}

/// The server never pushes a changed plan: the screen asks when it opens and after everything that changes the plan.
func _internal_phnoReloadAppConfiguration(account: Account) -> Signal<Never, NoError> {
    return updateAppConfigurationOnce(postbox: account.postbox, network: account.network)
    |> ignoreValues
}

func _internal_phnoAskVerifiedReview(account: Account) -> Signal<Never, PhnoVerifiedReviewError> {
    return phnoVerifiedReviewRequest(account: account, request: Api.functions.phno.askVerifiedReview(peer: .inputPeerSelf))
}

func _internal_phnoWithdrawVerifiedReview(account: Account) -> Signal<Never, PhnoVerifiedReviewError> {
    return phnoVerifiedReviewRequest(account: account, request: Api.functions.phno.withdrawVerifiedReview(peer: .inputPeerSelf))
}

private func phnoVerifiedReviewRequest(account: Account, request: (FunctionDescription, Buffer, DeserializeFunctionResponse<Api.Bool>)) -> Signal<Never, PhnoVerifiedReviewError> {
    return account.network.request(request, automaticFloodWait: false)
    |> mapError { error -> PhnoVerifiedReviewError in
        return error.errorDescription == "REVIEW_NOT_POSSIBLE" ? .notPossible : .generic
    }
    |> ignoreValues
}
