import Foundation
import TelegramCore
import TelegramPresentationData

/// The words on a card's button, the same as in the web app.
public func phnoCardActionTitle(_ action: PhnoCardAction, state: PhnoCardState, strings: PresentationStrings) -> String {
    switch action {
    case .addToCart:
        return strings.PhnoCart_Add
    case .openShop:
        return strings.PhnoShop_Open
    case .acceptOrder:
        return strings.PhnoOrder_Accepted
    case .shipOrder:
        return strings.PhnoOrder_Shipped
    case .finishOrder:
        return strings.PhnoOrder_Done
    case .cancelOrder:
        return strings.PhnoOrder_Cancel
    case .payRequest, .payShare:
        return strings.PhnoPayRequest_Pay
    case .declineRequest:
        return strings.PhnoPayRequest_Decline
    case .cancelRequest, .cancelSplit:
        return strings.PhnoPayRequest_Cancel
    case .remindRequest:
        return strings.PhnoPayRequest_Remind
    case .markRequestPaid, .markSharePaid:
        return strings.PhnoPayRequest_MarkPaid
    case .markShareUnpaid:
        return strings.PhnoSplit_MarkUnpaid
    case .openSplit:
        guard case let .splitPayment(split) = state else {
            return strings.PhnoSplit_Title
        }
        return strings.PhnoSplit_PaidCount("\(split.paidCount)", "\(split.shares.count)").string
    case .eventGoing:
        return phnoEventAnswerTitle(strings.PhnoEvent_Going, response: .going, state: state)
    case .eventMaybe:
        return phnoEventAnswerTitle(strings.PhnoEvent_Maybe, response: .maybe, state: state)
    case .stopOffers:
        return strings.PhnoOffers_Stop
    case .resumeOffers:
        return strings.PhnoOffers_Resume
    case .eventDeclined:
        return phnoEventAnswerTitle(strings.PhnoEvent_Declined, response: .declined, state: state)
    }
}

private func phnoEventAnswerTitle(_ title: String, response: PhnoEvent.Response, state: PhnoCardState) -> String {
    if case let .event(event) = state, event.myResponse == response {
        return "✓ " + title
    }
    return title
}
