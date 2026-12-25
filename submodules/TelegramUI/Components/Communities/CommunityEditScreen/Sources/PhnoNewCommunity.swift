import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import AccountContext
import PeerSelectionScreen

/// A community starts with a chat of the current user: it is picked or made first, then the community gets its name.
public func phnoOpenNewCommunity(context: AccountContext, navigationController: NavigationController) -> Disposable {
    return (context.engine.peers.adminedPublicChannels(scope: .forCommunity)
    |> take(1)
    |> deliverOnMainQueue).start(next: { [weak navigationController] channels in
        weak var openSelectionController: ViewController?
        let selectionController = PeerSelectionScreen(context: context, initialData: PeerSelectionScreen.communityInitialData(channels: channels), updatedPresentationData: nil, completion: { [weak navigationController] channel in
            guard let channel, let navigationController else {
                return
            }
            let createController = CommunityEditScreen(context: context, mode: .create(peerId: channel.peer.id), completed: { [weak navigationController] in
                navigationController?.popToRoot(animated: true)
            })
            createController.navigationPresentation = .modal
            // The selection leaves in the same step, so that its own dismissal cannot disturb the new screen.
            navigationController.setViewControllers(navigationController.viewControllers.filter { $0 !== openSelectionController } + [createController], animated: true)
        })
        openSelectionController = selectionController
        selectionController.navigationPresentation = .modal
        navigationController?.pushViewController(selectionController)
    })
}
