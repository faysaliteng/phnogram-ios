import Foundation
import UIKit
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import Display
import AccountContext
import GalleryUI
import InstantPageUI
import PeerAvatarGalleryUI

/// While locked chats are shown, covers the whole window the moment the app is left, before the system takes its picture for the
/// app switcher. The cover goes once the chats are hidden again. Photos and videos of a chat that gets hidden close.
func phnoFollowChatLock(context: AccountContext, window: Window1) -> Disposable {
    let cover = WindowCoveringView()
    var previouslyHidden: Set<EnginePeer.Id>?
    let disposable = combineLatest(queue: .mainQueue(),
        context.sharedContext.applicationBindings.applicationInForeground |> distinctUntilChanged,
        context.engine.phno.chatLockState()
    ).startStrict(next: { [weak window] isInForeground, state in
        guard let window else {
            return
        }
        let isShown = state.isRevealed && !state.lockedPeerIds.isEmpty
        if !isInForeground && isShown && window.coveringView == nil {
            cover.backgroundColor = context.sharedContext.currentPresentationData.with { $0 }.theme.chatList.backgroundColor
            window.coveringView = cover
        } else if isInForeground && !isShown && window.coveringView === cover {
            window.coveringView = nil
        }
        
        if let previouslyHidden, !state.hiddenPeerIds.isSubset(of: previouslyHidden) {
            phnoCloseViewers(window: window)
        }
        previouslyHidden = state.hiddenPeerIds
    })
    return ActionDisposable { [weak window] in
        disposable.dispose()
        // The account changes or logs out while covered.
        if let window, window.coveringView === cover {
            window.coveringView = nil
        }
    }
}

/// shortcut: also closes a photo of a chat that is not locked, let the viewers tell their chat if anybody minds.
private func phnoCloseViewers(window: Window1) {
    var viewers: [ViewController] = []
    window.forEachViewController({ controller in
        if let controller = controller as? ViewController, controller is GalleryController || controller is SecretMediaPreviewController || controller is AvatarGalleryController || controller is InstantPageGalleryController {
            viewers.append(controller)
        }
        return true
    }, excludeNavigationSubControllers: true)
    for viewer in viewers {
        viewer.dismiss(animated: false, completion: nil)
    }
}
