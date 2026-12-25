import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import AccountContext

private struct PhnoMessageRequestsState: Equatable {
    var peers: [EnginePeer]?
    var isBusy = false
}

/// People who are no contacts and wrote. `updated` tells how many are left.
func phnoMessageRequestsController(context: AccountContext, blockedPeersContext: BlockedPeersContext, updated: @escaping (Int) -> Void) -> ViewController {
    return PhnoMessageRequestsScreen(context: context, blockedPeersContext: blockedPeersContext, updated: updated).controller()
}

private final class PhnoMessageRequestsScreen {
    private let context: AccountContext
    private let blockedPeersContext: BlockedPeersContext
    private let updated: (Int) -> Void
    private let state = PhnoFormState(PhnoMessageRequestsState())
    private let loadDisposable = MetaDisposable()
    private weak var viewController: ViewController?
    
    init(context: AccountContext, blockedPeersContext: BlockedPeersContext, updated: @escaping (Int) -> Void) {
        self.context = context
        self.blockedPeersContext = blockedPeersContext
        self.updated = updated
    }
    
    deinit {
        self.loadDisposable.dispose()
    }
    
    func controller() -> ViewController {
        let controller = phnoFormController(context: self.context, state: self.state.signal, disposable: EmptyDisposable, form: { presentationData, state in
            return self.form(strings: presentationData.strings, state: state)
        })
        // Also after a chat was opened from here: an answer accepts the request.
        controller.didAppear = { [weak self] _ in
            self?.load()
        }
        self.viewController = controller
        return controller
    }
    
    private func load() {
        self.loadDisposable.set((self.context.engine.phno.messageRequests()
        |> deliverOnMainQueue).start(next: { [weak self] peers in
            self?.state.update { $0.peers = peers }
            self?.updated(peers.count)
        }, error: { [weak self] error in
            guard let self, self.state.current.peers == nil else {
                return
            }
            self.state.update { $0.peers = [] }
            self.show(error)
        }))
    }
    
    private func form(strings: PresentationStrings, state: PhnoMessageRequestsState) -> PhnoForm {
        var form = PhnoForm(title: strings.PhnoRequests_Title)
        guard let peers = state.peers else {
            form.isLoading = true
            return form
        }
        guard !peers.isEmpty else {
            form.emptyText = strings.PhnoRequests_Empty
            return form
        }
        var rows = peers.map { peer in
            return PhnoRow("peer\(peer.id.toInt64())", .person(peer, label: "", isChecked: nil), action: {
                self.showActions(peer)
            })
        }
        rows.append(PhnoRow("hint", .note(strings.PhnoRequests_Hint)))
        form.sections = [rows]
        if peers.count > 1 {
            form.sections.append([PhnoRow("declineAll", .button(title: strings.PhnoRequests_DeclineAll, kind: .destructive), action: {
                self.confirmDeclineAll()
            })])
        }
        return form
    }
    
    // MARK: Actions
    
    private func showActions(_ peer: EnginePeer) {
        let presentationData = self.context.sharedContext.currentPresentationData.with { $0 }
        let strings = presentationData.strings
        self.showSheet(title: peer.displayTitle(strings: strings, displayOrder: presentationData.nameDisplayOrder), items: [
            (strings.PhnoRequests_Open, false, { self.open(peer) }),
            (strings.PhnoRequests_Accept, false, { self.perform(self.context.engine.phno.acceptMessageRequest(peerId: peer.id)) }),
            (strings.PhnoRequests_Decline, true, { self.decline([peer.id], block: false) }),
            (strings.PhnoRequests_DeclineAndBlock, true, { self.decline([peer.id], block: true) })
        ])
    }
    
    private func confirmDeclineAll() {
        let strings = self.context.sharedContext.currentPresentationData.with { $0 }.strings
        self.showSheet(title: strings.PhnoRequests_Title, items: [
            (strings.PhnoRequests_DeclineAll, true, { self.decline(self.state.current.peers?.map { $0.id } ?? [], block: true) })
        ])
    }
    
    private func showSheet(title: String, items: [(title: String, isDestructive: Bool, action: () -> Void)]) {
        let presentationData = self.context.sharedContext.currentPresentationData.with { $0 }
        let sheet = ActionSheetController(presentationData: presentationData)
        let dismiss: () -> Void = { [weak sheet] in
            sheet?.dismissAnimated()
        }
        var sheetItems: [ActionSheetItem] = [ActionSheetTextItem(title: title)]
        for item in items {
            sheetItems.append(ActionSheetButtonItem(title: item.title, color: item.isDestructive ? .destructive : .accent, action: {
                dismiss()
                item.action()
            }))
        }
        sheet.setItemGroups([
            ActionSheetItemGroup(items: sheetItems),
            ActionSheetItemGroup(items: [ActionSheetButtonItem(title: presentationData.strings.Common_Cancel, color: .accent, font: .bold, action: dismiss)])
        ])
        self.viewController?.present(sheet, in: .window(.root))
    }
    
    private func open(_ peer: EnginePeer) {
        guard let navigationController = self.viewController?.navigationController as? NavigationController else {
            return
        }
        self.context.sharedContext.navigateToChatController(NavigateToChatControllerParams(navigationController: navigationController, context: self.context, chatLocation: .peer(peer), keepStack: .always))
    }
    
    private func decline(_ peerIds: [EnginePeer.Id], block: Bool) {
        let blockedPeersContext = self.blockedPeersContext
        self.perform(self.context.engine.phno.declineMessageRequests(peerIds: peerIds, block: block), completed: {
            if block {
                blockedPeersContext.phnoReload()
            }
        })
    }
    
    private func perform(_ signal: Signal<Never, PhnoError>, completed: @escaping () -> Void = {}) {
        guard !self.state.current.isBusy else {
            return
        }
        self.state.update { $0.isBusy = true }
        // Not tied to the screen: a decline goes on when it is closed.
        let _ = (signal
        |> deliverOnMainQueue).startStandalone(error: { error in
            self.state.update { $0.isBusy = false }
            self.show(error)
            self.load()
        }, completed: {
            self.state.update { $0.isBusy = false }
            completed()
            self.load()
        })
    }
    
    private func show(_ error: PhnoError) {
        self.viewController?.present(phnoErrorAlert(context: self.context, error: error), in: .window(.root))
    }
}
