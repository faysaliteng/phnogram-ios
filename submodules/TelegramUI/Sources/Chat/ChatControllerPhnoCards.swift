import Foundation
import UIKit
import SwiftSignalKit
import TelegramCore
import Display
import AccountContext
import UndoUI
import SettingsUI

extension ChatControllerImpl {
    /// Carries out a button below a product, order, payment request, split payment or event. False if the button belongs to a bot:
    /// a bot can write the same data, but its message has buttons of its own.
    func phnoPerformCardAction(message: EngineRawMessage, data: EngineMemoryBuffer?, progress: Promise<Bool>?) -> Bool {
        guard let card = PhnoCard(message: message), let data, let rawValue = String(data: data.makeData(), encoding: .utf8), let action = PhnoCardAction(rawValue: rawValue), !message.attributes.contains(where: { attribute in
            guard let markup = attribute as? ReplyMarkupMessageAttribute else {
                return false
            }
            return markup.flags.contains(.inline) && !markup.rows.isEmpty
        }) else {
            return false
        }
        let context = self.context
        let messageId = message.id
        // The buttons were drawn from this state, so it is known by now.
        let state = phnoCardState(account: context.account, message: message, card: card, loaded: {})
        if let request = context.engine.phno.perform(action: action, card: card, state: state) {
            progress?.set(.single(true))
            let _ = (request
            |> deliverOnMainQueue).startStandalone(error: { [weak self] error in
                progress?.set(.single(false))
                self?.present(phnoErrorAlert(context: context, error: error), in: .window(.root))
            }, completed: { [weak self] in
                progress?.set(.single(false))
                self?.controllerInteraction?.requestMessageUpdate(messageId, false, nil)
                self?.phnoTellAboutOffers(action)
            })
            return true
        }
        switch action {
        case .addToCart:
            guard case let .product(product)? = state else {
                return true
            }
            phnoAddToCart(context: context, product: product)
            self.present(UndoOverlayController(presentationData: self.presentationData, content: .succeed(text: self.presentationData.strings.PhnoCart_Added(product.title).string, timeout: nil, customUndoText: nil), elevatedLayout: false, action: { _ in return false }), in: .current)
        case .openShop, .openSplit:
            self.chatDisplayNode.dismissInput()
            phnoOpenCard(context: context, card: card, push: { [weak self] controller in
                self?.push(controller)
            })
        default:
            if let link = state.flatMap({ phnoCardPaymentLink(state: $0) }) {
                phnoOpenLink(context: context, url: link)
            }
        }
        return true
    }
    
    private func phnoTellAboutOffers(_ action: PhnoCardAction) {
        guard action == .stopOffers || action == .resumeOffers else {
            return
        }
        let strings = self.presentationData.strings
        let text = action == .stopOffers ? strings.PhnoOffers_Stopped : strings.PhnoOffers_Resumed
        self.present(UndoOverlayController(presentationData: self.presentationData, content: .succeed(text: text, timeout: nil, customUndoText: nil), elevatedLayout: false, action: { _ in return false }), in: .current)
    }
    
    /// The title of a card is a link to what the card shows. False for any other link.
    func phnoOpenCardLink(url: String) -> Bool {
        return SettingsUI.phnoOpenCardLink(context: self.context, url: url, push: { [weak self] controller in
            self?.chatDisplayNode.dismissInput()
            self?.push(controller)
        })
    }
}
