import Foundation
import UIKit
import Display
import SwiftSignalKit
import ComponentFlow
import TelegramCore
import TelegramPresentationData
import AccountContext
import ChatPresentationInterfaceState
import HeaderPanelContainerComponent
import SettingsUI
import TextFormat

/// The buttons of a business above the message field, in private chats with it.
final class ChatPhnoQuickButtons {
    private let context: AccountContext
    private weak var controller: ChatControllerImpl?
    private let requestLayout: () -> Void
    private let disposable = MetaDisposable()
    private var loadedPeerId: EnginePeer.Id?
    private var chips: [PhnoBusinessChip] = []
    
    init(context: AccountContext, controller: ChatControllerImpl?, requestLayout: @escaping () -> Void) {
        self.context = context
        self.controller = controller
        self.requestLayout = requestLayout
    }
    
    deinit {
        self.disposable.dispose()
    }
    
    /// Called for every layout. The first time it asks for the buttons.
    func panel(interfaceState: ChatPresentationInterfaceState) -> HeaderPanelContainerComponent.Panel? {
        guard let peerId = self.businessId(interfaceState: interfaceState) else {
            return nil
        }
        if self.loadedPeerId != peerId {
            self.load(peerId)
        }
        guard !self.chips.isEmpty, interfaceState.search == nil, interfaceState.interfaceState.selectionState == nil, interfaceState.interfaceState.editMessage == nil else {
            return nil
        }
        return HeaderPanelContainerComponent.Panel(
            key: "phnoQuickButtons",
            orderIndex: 1,
            component: AnyComponent(ChatPhnoQuickButtonsComponent(theme: interfaceState.theme, chips: self.chips, pressed: { [weak self] chip in
                self?.press(chip, peerId: peerId)
            }))
        )
    }
    
    private func businessId(interfaceState: ChatPresentationInterfaceState) -> EnginePeer.Id? {
        guard case .peer = interfaceState.chatLocation, case .standard(.default) = interfaceState.mode, !interfaceState.peerIsBlocked, !interfaceState.isPremiumRequiredForMessaging else {
            return nil
        }
        switch interfaceState.subject {
        case nil, .message?:
            break
        default:
            return nil
        }
        guard let peer = interfaceState.renderedPeer?.peer.flatMap(EnginePeer.init), case let .user(user) = peer, user.botInfo == nil, !peer.isDeleted, user.id != self.context.account.peerId, !user.id.isPhnoAnonymousAlias else {
            return nil
        }
        guard (self.context.currentAppConfiguration.with { $0 }.data?["phno_api_layer"] as? Double ?? 0) >= PhnoApiLayer.business else {
            return nil
        }
        return user.id
    }
    
    private func load(_ peerId: EnginePeer.Id) {
        self.loadedPeerId = peerId
        self.chips = []
        // Buttons that are known already arrive before `start` returns, in the middle of a layout.
        var isStarting = true
        self.disposable.set((self.context.engine.phno.businessChips(userId: peerId)
        |> deliverOnMainQueue).start(next: { [weak self] chips in
            guard let self, self.chips != chips else {
                return
            }
            self.chips = chips
            if !isStarting {
                self.requestLayout()
            }
        }))
        isStarting = false
    }
    
    private func press(_ chip: PhnoBusinessChip, peerId: EnginePeer.Id) {
        guard let controller = self.controller else {
            return
        }
        switch chip.action {
        case .catalog:
            controller.chatDisplayNode.dismissInput()
            controller.push(phnoShopController(context: self.context, sellerId: peerId))
        case let .link(url):
            phnoOpenLink(context: self.context, url: url)
        case let .message(text):
            // Asks first where a message costs something.
            controller.presentPaidMessageAlertIfNeeded(completion: { [weak controller] postpone in
                guard let controller, canSendMessagesToChat(controller.presentationInterfaceState) else {
                    return
                }
                let entities = generateTextEntities(text, enabledTypes: .all)
                let attributes: [EngineMessage.Attribute] = entities.isEmpty ? [] : [TextEntitiesMessageAttribute(entities: entities)]
                controller.sendMessages([.message(text: text, attributes: attributes, inlineStickers: [:], mediaReference: nil, threadId: nil, replyToMessageId: nil, replyToStoryId: nil, localGroupingKey: nil, correlationId: nil, bubbleUpEmojiOrStickersets: [])], postpone: postpone)
            })
        }
    }
}

private final class ChatPhnoQuickButtonsComponent: Component {
    let theme: PresentationTheme
    let chips: [PhnoBusinessChip]
    let pressed: (PhnoBusinessChip) -> Void
    
    init(theme: PresentationTheme, chips: [PhnoBusinessChip], pressed: @escaping (PhnoBusinessChip) -> Void) {
        self.theme = theme
        self.chips = chips
        self.pressed = pressed
    }
    
    static func ==(lhs: ChatPhnoQuickButtonsComponent, rhs: ChatPhnoQuickButtonsComponent) -> Bool {
        return lhs.theme === rhs.theme && lhs.chips == rhs.chips
    }
    
    final class View: UIView {
        private let scrollView = UIScrollView()
        private var buttons: [HighlightableButton] = []
        private var component: ChatPhnoQuickButtonsComponent?
        
        override init(frame: CGRect) {
            super.init(frame: frame)
            self.scrollView.showsHorizontalScrollIndicator = false
            self.scrollView.showsVerticalScrollIndicator = false
            self.scrollView.contentInsetAdjustmentBehavior = .never
            self.scrollView.scrollsToTop = false
            self.addSubview(self.scrollView)
        }
        
        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }
        
        @objc private func buttonPressed(_ sender: UIButton) {
            guard let component = self.component, sender.tag < component.chips.count else {
                return
            }
            component.pressed(component.chips[sender.tag])
        }
        
        func update(component: ChatPhnoQuickButtonsComponent, availableSize: CGSize) -> CGSize {
            let isChanged = self.component.flatMap { $0 != component } ?? true
            self.component = component
            if isChanged {
                self.buttons.forEach { $0.removeFromSuperview() }
                self.buttons = component.chips.enumerated().map { index, chip in
                    let button = HighlightableButton()
                    button.tag = index
                    button.setTitle(chip.text, for: [])
                    button.setTitleColor(component.theme.chat.inputPanel.panelControlAccentColor, for: [])
                    button.titleLabel?.font = Font.medium(15.0)
                    button.addTarget(self, action: #selector(self.buttonPressed(_:)), for: .touchUpInside)
                    self.scrollView.addSubview(button)
                    return button
                }
            }
            let size = CGSize(width: availableSize.width, height: 40.0)
            let widths = self.buttons.map { ceil($0.sizeThatFits(CGSize(width: 1000.0, height: size.height)).width) + 28.0 }
            // Buttons that leave room share it.
            let spare = max(0.0, size.width - widths.reduce(0.0, +)) / CGFloat(max(1, widths.count))
            var x: CGFloat = 0.0
            for (button, width) in zip(self.buttons, widths) {
                button.frame = CGRect(origin: CGPoint(x: x, y: 0.0), size: CGSize(width: width + spare, height: size.height))
                x += width + spare
            }
            self.scrollView.frame = CGRect(origin: CGPoint(), size: size)
            self.scrollView.contentSize = CGSize(width: max(size.width, x), height: size.height)
            return size
        }
    }
    
    func makeView() -> View {
        return View(frame: CGRect())
    }
    
    func update(view: View, availableSize: CGSize, state: EmptyComponentState, environment: Environment<Empty>, transition: ComponentTransition) -> CGSize {
        return view.update(component: self, availableSize: availableSize)
    }
}
