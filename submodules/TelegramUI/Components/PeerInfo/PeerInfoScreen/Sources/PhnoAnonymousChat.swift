import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import ItemListUI
import PresentationDataUtils
import AccountContext
import ContextUI

extension PeerInfoScreenNode {
    /// "Message anonymously", for people only and when the server has it.
    func phnoStartAnonymousChatItem(user: TelegramUser) -> ContextMenuItem? {
        let apiLayer = self.context.currentAppConfiguration.with { $0 }.data?["phno_api_layer"] as? Double ?? 0
        guard apiLayer >= PhnoAnonymousChat.apiLayer, user.id.namespace == Namespaces.Peer.CloudUser, user.id != self.context.account.peerId, !user.id.isPhnoAnonymousAlias, !user.isDeleted, user.botInfo == nil, !user.flags.contains(.isSupport) else {
            return nil
        }
        return .action(ContextMenuActionItem(text: self.presentationData.strings.PhnoAnonymous_Start, icon: { theme in
            return generateTintedImage(image: UIImage(bundleImageName: "Chat/Context Menu/UnknownUser"), color: theme.contextMenu.primaryColor)
        }, action: { [weak self] _, f in
            f(.dismissWithoutContent)
            guard let self else {
                return
            }
            self.controller?.push(phnoStartAnonymousChatController(context: self.context, peer: EnginePeer(user)))
        }))
    }
    
    /// Adds what the user can do in an anonymous chat, once the server has said which side of it they are.
    func phnoWithAnonymousChatItems(_ items: [ContextMenuItem]) -> Signal<[ContextMenuItem], NoError> {
        let peerId = self.peerId
        guard peerId.isPhnoAnonymousAlias else {
            return .single(items)
        }
        return .single(items)
        |> then(
            self.context.engine.peers.phnoAnonymousChats()
            |> deliverOnMainQueue
            |> map { [weak self] chats -> [ContextMenuItem] in
                guard let self, let chat = chats.first(where: { $0.peerId == peerId }), !chat.isEnded else {
                    return items
                }
                return items + self.phnoAnonymousChatItems(chat: chat)
            }
        )
    }
    
    private func phnoAnonymousChatItems(chat: PhnoAnonymousChat) -> [ContextMenuItem] {
        let strings = self.presentationData.strings
        let peers = self.context.engine.peers
        var items: [ContextMenuItem] = [.separator]
        if chat.isSender && !chat.isRevealed {
            items.append(.action(ContextMenuActionItem(text: strings.PhnoAnonymous_Reveal, icon: { theme in
                return generateTintedImage(image: UIImage(bundleImageName: "Chat/Context Menu/Eye"), color: theme.contextMenu.primaryColor)
            }, action: { [weak self] _, f in
                f(.dismissWithoutContent)
                self?.phnoConfirm(title: strings.PhnoAnonymous_Reveal, text: strings.PhnoAnonymous_RevealText, action: peers.phnoRevealMyself(peerId: chat.peerId))
            })))
        }
        items.append(.action(ContextMenuActionItem(text: strings.PhnoAnonymous_End, textColor: .destructive, icon: { theme in
            return generateTintedImage(image: UIImage(bundleImageName: "Chat/Context Menu/Clear"), color: theme.contextMenu.destructiveColor)
        }, action: { [weak self] _, f in
            f(.dismissWithoutContent)
            self?.phnoConfirm(title: strings.PhnoAnonymous_End, text: strings.PhnoAnonymous_EndText, action: peers.phnoEndAnonymousChat(peerId: chat.peerId))
        })))
        return items
    }
    
    private func phnoConfirm(title: String, text: String, action: Signal<Never, PhnoAnonymousChatError>) {
        let context = self.context
        let strings = self.presentationData.strings
        self.controller?.present(textAlertController(context: context, title: title, text: text, actions: [
            TextAlertAction(type: .genericAction, title: strings.Common_Cancel, action: {}),
            TextAlertAction(type: .destructiveAction, title: title, action: { [weak self] in
                let _ = (action
                |> deliverOnMainQueue).start(error: { error in
                    self?.controller?.present(phnoErrorAlert(context: context, error: error), in: .window(.root))
                })
            })
        ]), in: .window(.root))
    }
}

/// The server never says why a person cannot be reached.
private func phnoErrorAlert(context: AccountContext, error: PhnoAnonymousChatError) -> ViewController {
    let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
    let text: String
    switch error {
    case .refused:
        text = strings.PhnoAnonymous_ErrorRefused
    case .accountTooNew:
        text = strings.PhnoAnonymous_ErrorTooNew
    case .accountRestricted:
        text = strings.PhnoAnonymous_ErrorRestricted
    case .invalidName:
        text = strings.PhnoAnonymous_ErrorName
    case .tooMany:
        text = strings.PhnoAnonymous_ErrorTooMany
    case .notAccepted:
        text = strings.PhnoAnonymous_ErrorNotAccepted
    case .ended:
        text = strings.PhnoAnonymous_Ended
    case .generic:
        text = strings.Login_UnknownError
    }
    return textAlertController(context: context, title: nil, text: text, actions: [TextAlertAction(type: .defaultAction, title: strings.Common_OK, action: {})])
}

private let nameMaxLength = 32
private let pictures = ["👻", "🦄", "👾", "🙈", "😎", "🌚", "🎃", "🐳", "⚡", "🔥"]

private struct StartState: Equatable {
    var name = ""
    var picture = pictures[0]
    var isStarting = false
}

private final class StartArguments {
    let updateName: (String) -> Void
    let choosePicture: () -> Void
    let start: () -> Void
    
    init(updateName: @escaping (String) -> Void, choosePicture: @escaping () -> Void, start: @escaping () -> Void) {
        self.updateName = updateName
        self.choosePicture = choosePicture
        self.start = start
    }
}

private enum StartEntry: ItemListNodeEntry {
    case about(String)
    case name(String, String)
    case picture(String, String)
    case notice(String)
    case start(String, Bool)
    
    var section: ItemListSectionId {
        switch self {
        case .about, .name, .picture, .notice:
            return 0
        case .start:
            return 1
        }
    }
    
    var stableId: Int32 {
        switch self {
        case .about:
            return 0
        case .name:
            return 1
        case .picture:
            return 2
        case .notice:
            return 3
        case .start:
            return 4
        }
    }
    
    static func <(lhs: StartEntry, rhs: StartEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }
    
    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! StartArguments
        switch self {
        case let .about(text), let .notice(text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        case let .name(placeholder, text):
            return ItemListSingleLineInputItem(presentationData: presentationData, systemStyle: .glass, title: NSAttributedString(), text: text, placeholder: placeholder, maxLength: nameMaxLength, sectionId: self.section, textUpdated: arguments.updateName, action: arguments.start)
        case let .picture(title, picture):
            return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, title: title, label: picture, sectionId: self.section, style: .blocks, action: arguments.choosePicture)
        case let .start(title, isEnabled):
            return ItemListActionItem(presentationData: presentationData, systemStyle: .glass, title: title, kind: isEnabled ? .generic : .disabled, alignment: .center, sectionId: self.section, style: .blocks, action: arguments.start)
        }
    }
}

private func phnoStartAnonymousChatController(context: AccountContext, peer: EnginePeer) -> ViewController {
    let state = Atomic(value: StartState())
    let statePromise = ValuePromise(StartState(), ignoreRepeated: true)
    let updateState: ((inout StartState) -> Void) -> Void = { change in
        statePromise.set(state.modify { current in
            var updated = current
            change(&updated)
            return updated
        })
    }
    let startDisposable = MetaDisposable()
    weak var weakController: ItemListController?
    
    let arguments = StartArguments(updateName: { name in
        updateState { $0.name = name }
    }, choosePicture: {
        weakController?.view.endEditing(true)
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        let actionSheet = ActionSheetController(presentationData: presentationData)
        let buttons = pictures.map { picture in
            return ActionSheetButtonItem(title: picture, action: { [weak actionSheet] in
                actionSheet?.dismissAnimated()
                updateState { $0.picture = picture }
            })
        }
        actionSheet.setItemGroups([ActionSheetItemGroup(items: buttons), ActionSheetItemGroup(items: [
            ActionSheetButtonItem(title: presentationData.strings.Common_Cancel, color: .accent, font: .bold, action: { [weak actionSheet] in
                actionSheet?.dismissAnimated()
            })
        ])])
        weakController?.present(actionSheet, in: .window(.root))
    }, start: {
        let current = state.with { $0 }
        if current.isStarting {
            return
        }
        updateState { $0.isStarting = true }
        let chatPeer = context.engine.peers.phnoStartAnonymousChat(peerId: peer.id, name: current.name.trimmingCharacters(in: .whitespacesAndNewlines), emoji: current.picture)
        |> mapToSignal { peerId in
            return context.engine.data.get(TelegramEngine.EngineData.Item.Peer.Peer(id: peerId))
            |> castError(PhnoAnonymousChatError.self)
        }
        startDisposable.set((chatPeer
        |> deliverOnMainQueue).start(next: { chatPeer in
            updateState { $0.isStarting = false }
            guard let chatPeer, let navigationController = weakController?.navigationController as? NavigationController else {
                return
            }
            context.sharedContext.navigateToChatController(NavigateToChatControllerParams(navigationController: navigationController, context: context, chatLocation: .peer(chatPeer)))
        }, error: { error in
            updateState { $0.isStarting = false }
            weakController?.present(phnoErrorAlert(context: context, error: error), in: .window(.root))
        }))
    })
    
    let signal = combineLatest(queue: .mainQueue(), context.sharedContext.presentationData, statePromise.get())
    |> map { presentationData, state -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let strings = presentationData.strings
        let entries: [StartEntry] = [
            .about(strings.PhnoAnonymous_StartText(peer.displayTitle(strings: strings, displayOrder: presentationData.nameDisplayOrder)).string),
            .name(strings.PhnoAnonymous_Name, state.name),
            .picture(strings.PhnoAnonymous_Picture, state.picture),
            .notice(strings.PhnoAnonymous_Notice),
            .start(strings.PhnoAnonymous_StartButton, !state.isStarting)
        ]
        let itemListData = ItemListPresentationData(presentationData)
        let controllerState = ItemListControllerState(presentationData: itemListData, title: .text(strings.PhnoAnonymous_Start), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: strings.Common_Back))
        return (controllerState, (ItemListNodeState(presentationData: itemListData, entries: entries, style: .blocks), arguments))
    }
    |> afterDisposed {
        startDisposable.dispose()
    }
    
    let controller = ItemListController(context: context, state: signal)
    weakController = controller
    return controller
}
