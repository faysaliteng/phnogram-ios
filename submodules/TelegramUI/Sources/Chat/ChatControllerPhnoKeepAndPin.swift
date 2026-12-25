import Foundation
import UIKit
import SwiftSignalKit
import TelegramCore
import Display
import AccountContext
import ContextUI
import ChatControllerInteraction
import SettingsUI

private let day: Int32 = 24 * 60 * 60

private func apiLayer(context: AccountContext) -> Double {
    return context.currentAppConfiguration.with { $0 }.data?["phno_api_layer"] as? Double ?? 0
}

extension ChatControllerImpl {
    /// The last step of the pin menu: for how long. Without a menu or with an older server a pin stays until it is taken off.
    func phnoChoosePinDuration(in contextController: ContextControllerProtocol?, completion: @escaping (Int32?) -> Void) {
        guard let contextController else {
            completion(nil)
            return
        }
        guard apiLayer(context: self.context) >= PhnoApiLayer.pinDuration else {
            contextController.dismiss(completion: {
                completion(nil)
            })
            return
        }
        let strings = self.presentationData.strings
        let choices: [(String, Int32?)] = [
            (strings.PhnoPin_Forever, nil),
            (strings.PhnoPin_Day, day),
            (strings.PhnoPin_Week, 7 * day),
            (strings.PhnoPin_Month, 30 * day)
        ]
        let items = choices.map { title, seconds -> ContextMenuItem in
            return .action(ContextMenuActionItem(text: title, textColor: .primary, icon: { _ in nil }, action: { c, _ in
                c?.dismiss(completion: {
                    completion(seconds)
                })
            }))
        }
        contextController.setItems(.single(ContextController.Items(content: .list(items))), minHeight: nil, animated: true)
    }
    
    func phnoSetPinDuration(messageId: EngineMessage.Id, seconds: Int32) {
        let context = self.context
        let _ = (context.engine.phno.setPinDuration(messageId: messageId, seconds: seconds)
        |> deliverOnMainQueue).startStandalone(error: { [weak self] error in
            self?.present(phnoErrorAlert(context: context, error: error), in: .window(.root))
        })
    }
    
    /// Which messages were kept, while the chat is open: a kept message looks like any other.
    func phnoKeepListOfKeptMessages() {
        guard case let .peer(peerId) = self.chatLocation, peerId.namespace == Namespaces.Peer.CloudUser, apiLayer(context: self.context) >= PhnoApiLayer.keptMessages else {
            return
        }
        self.phnoDisposables.add(self.context.engine.phno.refreshKeptMessages(peerId: peerId).startStrict())
    }
}

/// "Keep in chat" for messages that will disappear, "Don't keep" for those that somebody kept.
func phnoKeepMessagesItem(context: AccountContext, messages: [EngineRawMessage], controllerInteraction: ChatControllerInteraction?) -> ContextMenuItem? {
    guard let peerId = messages.first?.id.peerId, peerId.namespace == Namespaces.Peer.CloudUser, apiLayer(context: context) >= PhnoApiLayer.keptMessages, messages.allSatisfy({ $0.id.namespace == Namespaces.Message.Cloud }) else {
        return nil
    }
    let keptIds = context.engine.phno.keptMessageIds(peerId: peerId)
    let isKept = messages.contains(where: { keptIds.contains($0.id.id) })
    guard isKept || messages.contains(where: { $0.attributes.contains(where: { $0 is AutoremoveTimeoutMessageAttribute }) }) else {
        return nil
    }
    let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
    let messageIds = messages.map(\.id)
    return .action(ContextMenuActionItem(text: isKept ? strings.PhnoKeep_Undo : strings.PhnoKeep_Keep, icon: { theme in
        return generateTintedImage(image: UIImage(bundleImageName: isKept ? "Chat/Context Menu/Timer" : "Chat/Context Menu/Save"), color: theme.actionSheet.primaryTextColor)
    }, action: { [weak controllerInteraction] _, f in
        f(.dismissWithoutContent)
        let _ = (context.engine.phno.setMessagesKept(messageIds: messageIds, isKept: !isKept)
        |> deliverOnMainQueue).startStandalone(error: { error in
            controllerInteraction?.presentController(phnoErrorAlert(context: context, error: error), nil)
        }, completed: {
            controllerInteraction?.displayUndo(.info(title: nil, text: isKept ? strings.PhnoKeep_Undone : strings.PhnoKeep_Done, timeout: nil, customUndoText: nil))
        })
    }))
}
