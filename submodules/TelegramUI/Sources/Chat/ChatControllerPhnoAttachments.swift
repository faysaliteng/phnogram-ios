import Foundation
import UIKit
import SwiftSignalKit
import TelegramCore
import Display
import AccountContext
import AttachmentUI
import ChatPresentationInterfaceState
import SettingsUI

extension ChatControllerImpl {
    /// Events, products, requests for money and stickers in the attach menu. They are sent at once and to the chat itself: the server takes no
    /// time, no topic and no price for them.
    func phnoAttachmentButtons(canSendPolls: Bool) -> [AttachmentButtonType] {
        guard case .peer = self.chatLocation, let peer = self.presentationInterfaceState.renderedPeer?.peer, self.presentationInterfaceState.sendPaidMessageLunins == nil else {
            return []
        }
        switch self.presentationInterfaceState.subject {
        case .scheduledMessages?, .customChatContents?:
            return []
        default:
            break
        }
        // An anonymous chat must not name the sender's shop or payment page.
        guard !(peer is PhnogramSecretChat), !peer.id.isPhnoAnonymousAlias, (peer as? PhnogramChannel)?.isMonoForum != true else {
            return []
        }
        let apiLayer = self.context.currentAppConfiguration.with { $0 }.data?["phno_api_layer"] as? Double ?? 0
        var buttons: [AttachmentButtonType] = []
        // Polls are not for chats with a person, but events are.
        let isPerson = (peer as? PhnogramUser).flatMap { $0.botInfo == nil && !$0.isDeleted && !isServicePeer($0) } ?? false
        if apiLayer >= PhnoApiLayer.events && (canSendPolls || isPerson) {
            buttons.append(.phnoEvent)
        }
        guard apiLayer >= PhnoApiLayer.shop else {
            return buttons
        }
        buttons.append(.phnoProduct)
        if let user = peer as? PhnogramUser {
            if isPerson && user.id != self.context.account.peerId && !user.flags.contains(.isSupport) {
                buttons.append(.phnoPayment)
            }
        } else if apiLayer >= PhnoApiLayer.splitPayments {
            if peer is PhnogramGroup {
                buttons.append(.phnoSplitPayment)
            } else if let channel = peer as? PhnogramChannel, case .group = channel.info {
                buttons.append(.phnoSplitPayment)
            }
        }
        if apiLayer >= PhnoApiLayer.stickers {
            let canSendStickers: Bool
            if let channel = peer as? PhnogramChannel {
                canSendStickers = channel.hasBannedPermission(.banSendStickers) == nil
            } else if let group = peer as? PhnogramGroup {
                canSendStickers = !group.hasBannedPermission(.banSendStickers)
            } else {
                canSendStickers = true
            }
            if canSendStickers {
                buttons.append(.phnoStickers)
            }
        }
        return buttons
    }
    
    func phnoOpenComposer(_ type: AttachmentButtonType) {
        guard let peerId = self.chatLocation.peerId else {
            return
        }
        switch type {
        case .phnoEvent:
            self.push(phnoEventCreateController(context: self.context, peerId: peerId))
        case .phnoProduct:
            self.push(phnoSendProductController(context: self.context, peerId: peerId))
        case .phnoPayment, .phnoSplitPayment:
            self.push(phnoPaymentRequestController(context: self.context, peerId: peerId))
        case .phnoStickers:
            self.push(phnoStickersController(context: self.context, peerId: peerId, sendSticker: { [weak self] sticker in
                self?.enqueueStickerFile(sticker)
            }))
        default:
            break
        }
    }
}
