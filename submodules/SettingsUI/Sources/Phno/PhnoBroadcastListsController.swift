import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import AccountContext

/// The broadcast lists of the current user.
func phnoBroadcastListsController(context: AccountContext) -> ViewController {
    return PhnoBroadcastListsScreen(context: context).controller()
}

private struct PhnoBroadcastListsState: Equatable {
    var lists: [PhnoBroadcastList]?
    var error: PhnoError?
}

private final class PhnoBroadcastListsScreen {
    private let context: AccountContext
    private let state = PhnoFormState(PhnoBroadcastListsState())
    private let loadDisposable = MetaDisposable()
    private weak var viewController: ViewController?
    
    init(context: AccountContext) {
        self.context = context
    }
    
    deinit {
        self.loadDisposable.dispose()
    }
    
    func controller() -> ViewController {
        let controller = phnoFormController(context: self.context, state: self.state.signal, disposable: EmptyDisposable, form: { presentationData, state in
            return self.form(strings: presentationData.strings, state: state)
        })
        // Also after a list was changed on the next screen.
        controller.didAppear = { [weak self] _ in
            self?.load()
        }
        self.viewController = controller
        return controller
    }
    
    private func load() {
        self.loadDisposable.set((self.context.engine.phno.broadcastLists()
        |> deliverOnMainQueue).start(next: { [weak self] lists in
            self?.state.update { state in
                state.lists = lists
                state.error = nil
            }
        }, error: { [weak self] error in
            self?.state.update { $0.error = error }
        }))
    }
    
    private func form(strings: PresentationStrings, state: PhnoBroadcastListsState) -> PhnoForm {
        var form = PhnoForm(title: strings.PhnoBroadcast_Title)
        guard let lists = state.lists else {
            form.isLoading = state.error == nil
            form.emptyText = state.error.flatMap { phnoErrorText($0, strings: strings) }
            return form
        }
        if !lists.isEmpty {
            form.sections.append(lists.map { list in
                return PhnoRow("list\(list.id)", .disclosure(title: list.title, label: "\(list.userIds.count)", isDetail: false, icon: nil), action: {
                    self.showActions(listId: list.id)
                })
            })
        }
        form.sections.append([
            PhnoRow("new", .button(title: strings.PhnoBroadcast_New, kind: .generic), action: {
                self.viewController?.push(PhnoBroadcastListEditScreen(context: self.context, list: nil).controller())
            }),
            PhnoRow("hint", .note(strings.PhnoBroadcast_Hint))
        ])
        return form
    }
    
    private func showActions(listId: Int64) {
        guard let list = self.state.current.lists?.first(where: { $0.id == listId }) else {
            return
        }
        let context = self.context
        let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
        self.showSheet(title: list.title, items: [
            (strings.PhnoBroadcast_Send, false, { self.viewController?.push(PhnoBroadcastSendScreen(context: context, list: list).controller()) }),
            (strings.PhnoBroadcast_Edit, false, { self.viewController?.push(PhnoBroadcastListEditScreen(context: context, list: list).controller()) }),
            (strings.PhnoBroadcast_Delete, true, { self.confirmDelete(list) })
        ])
    }
    
    private func confirmDelete(_ list: PhnoBroadcastList) {
        let context = self.context
        let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
        self.showSheet(title: strings.PhnoBroadcast_DeleteConfirm, items: [
            (strings.PhnoBroadcast_Delete, true, {
                let _ = (context.engine.phno.deleteBroadcastList(id: list.id)
                |> deliverOnMainQueue).startStandalone(error: { error in
                    context.sharedContext.presentGlobalController(phnoErrorAlert(context: context, error: error), nil)
                }, completed: { [weak self] in
                    self?.load()
                })
            })
        ])
    }
    
    private func showSheet(title: String, items: [PhnoSheetItem]) {
        self.viewController?.present(phnoActionSheet(context: self.context, title: title, items: items), in: .window(.root))
    }
}

// MARK: Name and people

private struct PhnoBroadcastListEditState: Equatable {
    var title: String
    var userIds: [EnginePeer.Id]
    /// Those of them that may be shown: nobody whose chat is hidden.
    var people: [EnginePeer] = []
    var isSaving = false
}

private final class PhnoBroadcastListEditScreen {
    private let context: AccountContext
    private let listId: Int64?
    private let state: PhnoFormState<PhnoBroadcastListEditState>
    private let peopleDisposable = MetaDisposable()
    private let pickDisposable = MetaDisposable()
    private let saveDisposable = MetaDisposable()
    private weak var viewController: ViewController?
    
    init(context: AccountContext, list: PhnoBroadcastList?) {
        self.context = context
        self.listId = list?.id
        self.state = PhnoFormState(PhnoBroadcastListEditState(title: list?.title ?? "", userIds: list?.userIds ?? []))
        self.loadPeople()
    }
    
    deinit {
        self.peopleDisposable.dispose()
        self.pickDisposable.dispose()
        self.saveDisposable.dispose()
    }
    
    func controller() -> ViewController {
        let controller = phnoFormController(context: self.context, state: self.state.signal, disposable: EmptyDisposable, form: { presentationData, state in
            return self.form(strings: presentationData.strings, state: state)
        })
        self.viewController = controller
        return controller
    }
    
    private func loadPeople() {
        let userIds = self.state.current.userIds
        self.peopleDisposable.set((combineLatest(
            self.context.engine.data.get(EngineDataMap(Set(userIds).map(PhnogramEngine.EngineData.Item.Peer.Peer.init(id:)))),
            self.context.engine.phno.hiddenChats()
        )
        |> deliverOnMainQueue).start(next: { [weak self] peers, hiddenChats in
            self?.state.update { state in
                state.people = userIds.compactMap { id -> EnginePeer? in
                    guard !hiddenChats.contains(id), let peer = peers[id] else {
                        return nil
                    }
                    return peer
                }
            }
        }))
    }
    
    private func form(strings: PresentationStrings, state: PhnoBroadcastListEditState) -> PhnoForm {
        var form = PhnoForm(title: self.listId == nil ? strings.PhnoBroadcast_New : strings.PhnoBroadcast_Edit)
        form.doneButton = phnoDoneButton(title: strings.Common_Save, isBusy: state.isSaving, action: { [weak self] in
            self?.save()
        })
        form.sections.append([PhnoRow("title", .input(title: "", text: state.title, placeholder: strings.PhnoBroadcast_Name, type: .regular(capitalization: true, autocorrection: true), maxLength: 128), textUpdated: { [weak self] text in
            self?.state.update { $0.title = text }
        })])
        var rows = [
            PhnoRow("count", .header(strings.PhnoBroadcast_Recipients("\(state.userIds.count)").string.uppercased())),
            PhnoRow("pick", .button(title: strings.PhnoBroadcast_Choose, kind: .generic), action: { [weak self] in
                self?.pickPeople()
            })
        ]
        rows.append(contentsOf: state.people.map { peer in
            return PhnoRow("peer\(peer.id.toInt64())", .person(peer, label: "", isChecked: nil))
        })
        rows.append(PhnoRow("hint", .note(strings.PhnoBroadcast_Hint)))
        form.sections.append(rows)
        return form
    }
    
    private func pickPeople() {
        self.viewController?.view.endEditing(true)
        let context = self.context
        let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
        let controller = context.sharedContext.makeContactMultiselectionController(ContactMultiselectionControllerParams(context: context, mode: .chatSelection(ContactMultiselectionControllerMode.ChatSelection(
            title: strings.PhnoBroadcast_Choose,
            searchPlaceholder: strings.ChatListFilter_AddChatsSearchPlaceholder,
            selectedChats: Set(self.state.current.userIds),
            additionalCategories: nil,
            chatListFilters: nil,
            onlyUsers: true,
            disableChannels: true,
            disableBots: true
        )), filters: [], alwaysEnabled: true, limit: Int32(phnoMaxBroadcastListPeople)))
        controller.navigationPresentation = .modal
        self.pickDisposable.set((controller.result
        |> take(1)
        |> deliverOnMainQueue).start(next: { [weak self, weak controller] result in
            controller?.dismiss()
            guard let self, case let .result(peerIds, _) = result else {
                return
            }
            let userIds = peerIds.compactMap { peerId -> EnginePeer.Id? in
                guard case let .peer(id) = peerId, id != context.account.peerId else {
                    return nil
                }
                return id
            }
            self.state.update { $0.userIds = userIds }
            self.loadPeople()
        }))
        self.viewController?.push(controller)
    }
    
    private func save() {
        let context = self.context
        let state = self.state.current
        let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
        let title = state.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !state.isSaving else {
            return
        }
        guard !title.isEmpty, !state.userIds.isEmpty else {
            self.viewController?.present(phnoTextAlert(context: context, text: strings.PhnoBroadcast_Incomplete), in: .window(.root))
            return
        }
        self.state.update { $0.isSaving = true }
        self.saveDisposable.set((context.engine.phno.saveBroadcastList(id: self.listId, title: title, userIds: state.userIds)
        |> deliverOnMainQueue).start(error: { [weak self] error in
            self?.state.update { $0.isSaving = false }
            self?.viewController?.present(phnoErrorAlert(context: context, error: error), in: .window(.root))
        }, completed: { [weak self] in
            self?.viewController?.dismiss()
        }))
    }
}

// MARK: Sending

private struct PhnoBroadcastSendState: Equatable {
    var text = ""
    var isSending = false
}

private final class PhnoBroadcastSendScreen {
    private let context: AccountContext
    private let list: PhnoBroadcastList
    private let state = PhnoFormState(PhnoBroadcastSendState())
    private let randomId = PhnogramEngine.Phno.newRandomId()
    private weak var viewController: ViewController?
    
    init(context: AccountContext, list: PhnoBroadcastList) {
        self.context = context
        self.list = list
    }
    
    func controller() -> ViewController {
        let controller = phnoFormController(context: self.context, state: self.state.signal, disposable: EmptyDisposable, form: { presentationData, state in
            return self.form(strings: presentationData.strings, state: state)
        })
        self.viewController = controller
        return controller
    }
    
    private func form(strings: PresentationStrings, state: PhnoBroadcastSendState) -> PhnoForm {
        var form = PhnoForm(title: self.list.title)
        form.doneButton = phnoDoneButton(title: strings.MediaPicker_Send, isBusy: state.isSending, isEnabled: !state.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, action: { [weak self] in
            self?.send()
        })
        form.sections = [[
            PhnoRow("count", .header(strings.PhnoBroadcast_Recipients("\(self.list.userIds.count)").string.uppercased())),
            PhnoRow("text", .multilineInput(text: state.text, placeholder: strings.PhnoBroadcast_Message, maxLength: 4096), textUpdated: { [weak self] text in
                self?.state.update { $0.text = text }
            }),
            PhnoRow("hint", .note(strings.PhnoBroadcast_Hint))
        ]]
        return form
    }
    
    private func send() {
        let context = self.context
        let total = self.list.userIds.count
        let text = self.state.current.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !self.state.current.isSending else {
            return
        }
        self.state.update { $0.isSending = true }
        // Not tied to the screen: the result is told also when it was closed meanwhile.
        let _ = (context.engine.phno.sendBroadcast(listId: self.list.id, text: text, randomId: self.randomId)
        |> deliverOnMainQueue).startStandalone(next: { [weak self] sent in
            let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
            self?.viewController?.dismiss()
            context.sharedContext.presentGlobalController(phnoTextAlert(context: context, text: strings.PhnoBroadcast_Result("\(sent)", "\(max(0, total - sent))").string), nil)
        }, error: { [weak self] error in
            self?.state.update { $0.isSending = false }
            context.sharedContext.presentGlobalController(phnoErrorAlert(context: context, error: error), nil)
        })
    }
}
