import Foundation
import UIKit
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import Display
import AccountContext
import SettingsUI

/// Covers a locked chat until the secret code is entered, and whenever the app is left, so that the picture in the app switcher
/// shows nothing. A chat that is locked while it is open closes at once.
final class PhnoChatLockCover: NSObject {
    private weak var controller: ChatControllerImpl?
    private let context: AccountContext
    private let peerId: EnginePeer.Id
    private let disposable = MetaDisposable()
    private var state: PhnoChatLockState?
    private var isInForeground = true
    /// The code was asked for since the chat was hidden: whoever comes back without it gave up.
    private var didAsk = false
    private var cover: UIView?
    
    init?(controller: ChatControllerImpl) {
        guard let peerId = controller.chatLocation.peerId, let context = controller.context as? AccountContextImpl else {
            return nil
        }
        self.controller = controller
        self.context = context
        self.peerId = peerId
        self.state = context.phnoChatLock.with { $0 }
        super.init()
        self.update()
        self.disposable.set(combineLatest(queue: .mainQueue(),
            context.engine.phno.chatLockState(),
            context.sharedContext.applicationBindings.applicationInForeground |> distinctUntilChanged
        ).start(next: { [weak self] state, isInForeground in
            self?.changed(state: state, isInForeground: isInForeground)
        }))
    }
    
    deinit {
        self.disposable.dispose()
    }
    
    private func isHidden(_ state: PhnoChatLockState?) -> Bool {
        return state?.hiddenPeerIds.contains(self.peerId) ?? true
    }
    
    /// The top screen of its stack; a preview never is.
    private var isOnTop: Bool {
        guard let controller = self.controller, let navigationController = controller.navigationController as? NavigationController else {
            return false
        }
        return navigationController.viewControllers.last === controller
    }
    
    private func changed(state: PhnoChatLockState, isInForeground: Bool) {
        let wasOpen = self.state != nil && !self.isHidden(self.state)
        let wasInForeground = self.isInForeground
        if self.state == nil {
            // The first cover has no button.
            self.cover?.removeFromSuperview()
            self.cover = nil
        }
        self.state = state
        self.isInForeground = isInForeground
        if !self.isHidden(state) {
            self.didAsk = false
        }
        self.update()
        guard self.isHidden(state), isInForeground else {
            return
        }
        if wasOpen && wasInForeground {
            self.close()
        } else if self.controller?.didAppear == true && self.isOnTop && !self.didAsk {
            self.ask()
        }
    }
    
    func chatAppeared() {
        guard self.state != nil, self.isHidden(self.state), self.isInForeground, self.isOnTop else {
            return
        }
        if self.didAsk {
            self.close()
        } else {
            self.ask()
        }
    }
    
    @objc private func ask() {
        self.didAsk = true
        self.controller?.push(phnoChatLockController(context: self.context))
    }
    
    private func close() {
        guard let controller = self.controller else {
            return
        }
        if let navigationController = controller.navigationController as? NavigationController {
            navigationController.filterController(controller, animated: true)
        } else {
            controller.dismiss()
        }
    }
    
    // MARK: Cover
    
    private func update() {
        let isLocked = self.state?.lockedPeerIds.contains(self.peerId) ?? true
        let isCovered = self.isHidden(self.state) || (isLocked && !self.isInForeground)
        self.controller?.phnoIsUncovered.set(!isCovered)
        if !isCovered {
            self.cover?.removeFromSuperview()
            self.cover = nil
        } else if self.cover == nil, let view = self.controller?.view {
            view.endEditing(true)
            // Photos and videos of a channel open inside the chat, not in the window.
            for (viewer, _) in self.controller?.galleryPresentationContext.controllers ?? [] {
                (viewer as? ViewController)?.dismiss(animated: false, completion: nil)
            }
            let cover = self.makeCover(frame: view.bounds)
            view.addSubview(cover)
            self.cover = cover
        }
    }
    
    func bringToFront() {
        guard let cover = self.cover, let superview = cover.superview else {
            return
        }
        cover.frame = superview.bounds
        superview.bringSubviewToFront(cover)
    }
    
    private func makeCover(frame: CGRect) -> UIView {
        let presentationData = self.context.sharedContext.currentPresentationData.with { $0 }
        let cover = UIView(frame: frame)
        cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        cover.backgroundColor = presentationData.theme.list.plainBackgroundColor
        cover.accessibilityViewIsModal = true
        // While the database is still being read nobody knows whether the chat is locked.
        guard self.state != nil else {
            return cover
        }
        let label = UILabel()
        label.text = presentationData.strings.PhnoChatLock_Title
        label.font = Font.semibold(17.0)
        label.textColor = presentationData.theme.list.itemPrimaryTextColor
        let button = UIButton(type: .system)
        button.setTitle(presentationData.strings.PhnoChatLock_Show, for: .normal)
        button.titleLabel?.font = Font.regular(17.0)
        button.tintColor = presentationData.theme.list.itemAccentColor
        button.addTarget(self, action: #selector(self.ask), for: .touchUpInside)
        let stack = UIStackView(arrangedSubviews: [label, button])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 12.0
        stack.translatesAutoresizingMaskIntoConstraints = false
        cover.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: cover.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: cover.centerYAnchor)
        ])
        return cover
    }
}
