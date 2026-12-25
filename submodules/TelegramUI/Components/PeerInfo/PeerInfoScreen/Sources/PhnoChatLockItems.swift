import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import AccountContext
import ContextUI
import SettingsUI

extension PeerInfoScreenNode {
    /// For the row in Settings, and to close the profile of a chat that is hidden while it is open.
    func phnoFollowChatLock() {
        let peerId = self.peerId
        self.phnoChatLockDisposable = (self.context.engine.phno.chatLock()
        |> deliverOnMainQueue).startStrict(next: { [weak self] lock in
            guard let self else {
                return
            }
            let previous = self.phnoChatLock
            self.phnoChatLock = lock
            if self.isSettings {
                if previous?.hasLockedChats != lock.hasLockedChats || previous?.state.isRevealed != lock.state.isRevealed, let (layout, navigationHeight) = self.validLayout {
                    self.containerLayoutUpdated(layout: layout, navigationHeight: navigationHeight, transition: .immediate)
                }
            } else if let previous, !previous.state.hiddenPeerIds.contains(peerId), lock.state.hiddenPeerIds.contains(peerId), let controller = self.controller {
                (controller.navigationController as? NavigationController)?.filterController(controller, animated: true)
            }
        })
    }
    
    func phnoChatLockItems() -> [ContextMenuItem] {
        let context = self.context
        let peerId = self.peerId
        let apiLayer = context.currentAppConfiguration.with { $0 }.data?["phno_api_layer"] as? Double ?? 0
        guard apiLayer >= PhnoApiLayer.chatLock, peerId != context.account.peerId, peerId.namespace != Namespaces.Peer.SecretChat, !peerId.isPhnoAnonymousAlias else {
            return []
        }
        let isLocked = self.phnoChatLock?.state.lockedPeerIds.contains(peerId) ?? false
        return [.action(ContextMenuActionItem(text: isLocked ? self.presentationData.strings.PhnoChatLock_Unlock : self.presentationData.strings.PhnoChatLock_Lock, icon: { theme in
            return generateTintedImage(image: UIImage(bundleImageName: "Chat/Context Menu/Lock"), color: theme.contextMenu.primaryColor)
        }, action: { [weak self] _, f in
            f(.dismissWithoutContent)
            phnoToggleChatLock(context: context, peerId: peerId, push: { controller in
                self?.controller?.push(controller)
            })
        }))]
    }
}
