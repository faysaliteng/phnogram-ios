import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import AccountContext

private struct PhnoCallWaitingState: Equatable {
    var room: PhnoCallWaitingRoom?
    /// Set when there is nothing to show.
    var loadError: PhnoError?
}

/// The host's side of the waiting room: the switch, and who waits.
public func phnoCallWaitingController(context: AccountContext, callId: Int64, accessHash: Int64) -> ViewController {
    return PhnoCallWaitingScreen(context: context, callId: callId, accessHash: accessHash).controller()
}

private final class PhnoCallWaitingScreen {
    private let context: AccountContext
    private let callId: Int64
    private let reference: InternalGroupCallReference
    private let state = PhnoFormState(PhnoCallWaitingState())
    private let loadDisposable = MetaDisposable()
    /// Changes the server has not answered yet.
    private var pendingChanges = 0
    private weak var viewController: ViewController?
    
    init(context: AccountContext, callId: Int64, accessHash: Int64) {
        self.context = context
        self.callId = callId
        self.reference = .id(id: callId, accessHash: accessHash)
        self.load()
    }
    
    deinit {
        self.loadDisposable.dispose()
    }
    
    func controller() -> ViewController {
        let controller = phnoFormController(context: self.context, state: self.state.signal, disposable: EmptyDisposable, form: { presentationData, state in
            return self.form(strings: presentationData.strings, state: state)
        })
        controller.navigationPresentation = .modal
        self.viewController = controller
        return controller
    }
    
    private func load() {
        self.loadDisposable.set((self.context.engine.phno.callWaitingRoom(callId: self.callId, reference: self.reference)
        |> deliverOnMainQueue).start(next: { [weak self] result in
            self?.state.update { state in
                switch result {
                case let .success(room):
                    state.room = room
                    state.loadError = nil
                case let .failure(error):
                    // Anything else may pass, and the host may be about to tap a button.
                    if state.room == nil || error.code == "GROUPCALL_INVALID" || error.code == "GROUPCALL_ADMIN_REQUIRED" {
                        state.room = nil
                        state.loadError = error
                    }
                }
            }
        }))
    }
    
    private func form(strings: PresentationStrings, state: PhnoCallWaitingState) -> PhnoForm {
        var form = PhnoForm(title: strings.PhnoCall_WaitingRoom)
        form.doneButton = phnoDoneButton(title: strings.Common_Done, isBusy: false, action: {
            self.viewController?.dismiss()
        })
        guard let room = state.room else {
            if let error = state.loadError {
                form.emptyText = phnoErrorText(error, strings: strings)
            } else {
                form.isLoading = true
            }
            return form
        }
        form.sections = [[
            PhnoRow("room", .toggle(title: strings.PhnoCall_WaitingRoom, value: room.isEnabled), valueUpdated: { value in
                self.perform(self.context.engine.phno.setCallWaitingRoom(reference: self.reference, isEnabled: value), change: { $0.isEnabled = value })
            }),
            PhnoRow("hint", .note(strings.PhnoCall_WaitingRoomHint))
        ]]
        guard room.isEnabled else {
            return form
        }
        form.sections.append([PhnoRow("waiting", .header(strings.PhnoCall_JoinRequests.uppercased()))])
        if room.peers.isEmpty {
            form.sections[1].append(PhnoRow("empty", .note(strings.PhnoCall_NoJoinRequests)))
        }
        for (index, peer) in room.peers.enumerated() {
            let id = "\(peer.id.toInt64())"
            // Rows of their own: a long name takes no room from the two buttons.
            let rows = [
                PhnoRow("peer\(id)", .person(peer, label: "", isChecked: nil)),
                PhnoRow("admit\(id)", .button(title: strings.PhnoCall_Admit, kind: .generic), action: {
                    self.resolve(peer, isAdmitted: true)
                }),
                PhnoRow("decline\(id)", .button(title: strings.PhnoCall_Decline, kind: .destructive), action: {
                    self.resolve(peer, isAdmitted: false)
                })
            ]
            if index == 0 {
                form.sections[1].append(contentsOf: rows)
            } else {
                form.sections.append(rows)
            }
        }
        return form
    }
    
    private func resolve(_ peer: EnginePeer, isAdmitted: Bool) {
        self.perform(self.context.engine.phno.resolveCallJoinRequest(reference: self.reference, peerId: peer.id, isAdmitted: isAdmitted), change: { room in
            room.peers.removeAll(where: { $0.id == peer.id })
        })
    }
    
    /// Shows the change at once. What the server has is read again after its answer, so a refused change goes back.
    private func perform(_ signal: Signal<Never, PhnoError>, change: (inout PhnoCallWaitingRoom) -> Void) {
        // An answer that is on its way would bring the old state back.
        self.loadDisposable.set(nil)
        self.pendingChanges += 1
        if var room = self.state.current.room {
            change(&room)
            self.state.update { $0.room = room }
        }
        // Not tied to the screen: a decision counts when it is closed right after.
        let _ = (signal
        |> deliverOnMainQueue).startStandalone(error: { error in
            self.viewController?.present(phnoErrorAlert(context: self.context, error: error), in: .window(.root))
            self.finishChange()
        }, completed: {
            self.finishChange()
        })
    }
    
    private func finishChange() {
        self.pendingChanges -= 1
        if self.pendingChanges == 0 {
            self.load()
        }
    }
}
