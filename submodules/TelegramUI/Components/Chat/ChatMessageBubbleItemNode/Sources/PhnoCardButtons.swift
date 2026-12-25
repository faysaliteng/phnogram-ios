import Foundation
import Postbox
import TelegramCore
import TelegramStringFormatting
import AccountContext
import ChatControllerInteraction
import ChatMessageItem

/// The buttons below a product, an order, a payment request, a split payment or an event. The server sends these as text, so the
/// buttons are made here; the chat carries them out when `requestMessageActionCallback` brings their data.
func phnoCardMarkup(item: ChatMessageItem, message: Message) -> ReplyMarkupMessageAttribute? {
    guard let card = PhnoCard(message: message) else {
        return nil
    }
    let messageId = message.id
    let controllerInteraction = item.controllerInteraction
    guard let state = phnoCardState(account: item.context.account, message: message, card: card, loaded: { [weak controllerInteraction] in
        controllerInteraction?.requestMessageUpdate(messageId, false, nil)
    }) else {
        return nil
    }
    let strings = item.presentationData.strings
    let rows = PhnoCardAction.rows(state: state, accountPeerId: item.context.account.peerId).map { actions in
        return ReplyMarkupRow(buttons: actions.map { action in
            return ReplyMarkupButton(title: phnoCardActionTitle(action, state: state, strings: strings), titleWhenForwarded: nil, action: .callback(requiresPassword: false, data: MemoryBuffer(data: Data(action.rawValue.utf8))), style: nil)
        })
    }
    return rows.isEmpty ? nil : ReplyMarkupMessageAttribute(rows: rows, flags: [.inline], placeholder: nil)
}
