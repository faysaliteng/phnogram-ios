import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import ItemListUI
import PresentationDataUtils
import AccountContext

/// Asks for the secret code and then shows the locked chats. Without a code on this device it lets the user choose one; if chats
/// were locked on another device, a code sent to the login email has to prove the owner first.
public func phnoChatLockController(context: AccountContext) -> ViewController {
    return PhnoChatLockScreen(context: context, provesOwner: false, finished: {}).controller()
}

/// Locks an open chat or unlocks a locked one, with all the questions that takes.
public func phnoToggleChatLock(context: AccountContext, peerId: EnginePeer.Id, push: @escaping (ViewController) -> Void) {
    let _ = (context.engine.phno.chatLockState()
    |> take(1)
    |> deliverOnMainQueue).startStandalone(next: { state in
        let isLocked = !state.lockedPeerIds.contains(peerId)
        let apply: () -> Void = {
            phnoSetChatLocked(context: context, peerId: peerId, isLocked: isLocked, push: push)
        }
        if !state.hasCode || state.hiddenPeerIds.contains(peerId) {
            push(PhnoChatLockScreen(context: context, provesOwner: false, finished: apply).controller())
        } else {
            apply()
        }
    })
}

private func phnoSetChatLocked(context: AccountContext, peerId: EnginePeer.Id, isLocked: Bool, push: @escaping (ViewController) -> Void) {
    let _ = (context.engine.phno.setChatLocked(peerId: peerId, isLocked: isLocked)
    |> deliverOnMainQueue).startStandalone(error: { error in
        if error.code == "CHAT_LOCK_PROOF_NEEDED" {
            push(PhnoChatLockScreen(context: context, provesOwner: true, finished: {
                phnoSetChatLocked(context: context, peerId: peerId, isLocked: isLocked, push: push)
            }).controller())
        } else {
            context.sharedContext.presentGlobalController(phnoErrorAlert(context: context, error: error), nil)
        }
    }, completed: {
        if isLocked {
            let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
            context.sharedContext.presentGlobalController(phnoTextAlert(context: context, text: strings.PhnoChatLock_Locked), nil)
        }
    })
}

private struct PhnoChatLockScreenState: Equatable {
    struct Email: Equatable {
        let address: String
        /// Unlocks every chat, for who forgot the code. Otherwise it only proves the owner.
        let isReset: Bool
    }
    
    var step: PhnoChatLockRules.Step = .loading
    /// A code is on its way there; this comes before the step.
    var email: Email?
    var code = ""
    var emailCode = ""
    var isBusy = false
}

private final class PhnoChatLockScreen {
    private let context: AccountContext
    /// The server wants a proof from this device, also if it has a secret code.
    private let provesOwner: Bool
    private let finished: () -> Void
    private let state = PhnoFormState(PhnoChatLockScreenState())
    private let lockDisposable = MetaDisposable()
    private let requestDisposable = MetaDisposable()
    private var lock: (state: PhnoChatLockState, hasLockedChats: Bool)?
    private var isOwnerProven = false
    private var isFinished = false
    private weak var viewController: ViewController?
    
    init(context: AccountContext, provesOwner: Bool, finished: @escaping () -> Void) {
        self.context = context
        self.provesOwner = provesOwner
        self.finished = finished
        let _ = context.engine.phno.reloadLockedChats().startStandalone()
        self.lockDisposable.set((context.engine.phno.chatLock()
        |> deliverOnMainQueue).start(next: { [weak self] lock in
            self?.lock = lock
            self?.updateStep()
        }))
    }
    
    deinit {
        self.lockDisposable.dispose()
        self.requestDisposable.dispose()
    }
    
    func controller() -> ViewController {
        let controller = phnoFormController(context: self.context, state: self.state.signal, disposable: EmptyDisposable, form: { presentationData, state in
            return self.form(strings: presentationData.strings, state: state)
        })
        self.viewController = controller
        return controller
    }
    
    private func updateStep() {
        guard let lock = self.lock, !self.isFinished else {
            return
        }
        let step: PhnoChatLockRules.Step
        if self.provesOwner && !self.isOwnerProven {
            step = .proveOwner
        } else {
            step = PhnoChatLockRules.step(hasCode: lock.state.hasCode, isListKnown: lock.state.isListKnown, hasLockedChats: lock.hasLockedChats, isOwnerProven: self.isOwnerProven)
        }
        self.state.update { $0.step = step }
    }
    
    // MARK: Form
    
    private func form(strings: PresentationStrings, state: PhnoChatLockScreenState) -> PhnoForm {
        var form = PhnoForm(title: strings.PhnoChatLock_Title)
        if let email = state.email {
            form.sections = self.emailSections(email, strings: strings, state: state)
            return form
        }
        switch state.step {
        case .loading:
            form.isLoading = true
        case .proveOwner:
            form.sections = [[
                PhnoRow("send", .button(title: strings.PhnoChatLock_SendEmailCode, kind: state.isBusy ? .disabled : .generic), action: { [weak self] in
                    self?.sendEmailCode(isReset: false)
                }),
                PhnoRow("sendNote", .note(self.provesOwner ? strings.PhnoChatLock_ProveOwner : strings.PhnoChatLock_VerifyOwner))
            ]]
        case .newCode:
            form.sections = [
                self.codeRows(note: strings.PhnoChatLock_SetCode, strings: strings, state: state),
                [self.buttonRow(title: strings.Common_Done, state: state, action: { $0.setCode() })]
            ]
        case .enterCode:
            form.sections = [
                self.codeRows(note: strings.PhnoChatLock_EnterCode, strings: strings, state: state),
                [
                    self.buttonRow(title: strings.PhnoChatLock_Show, state: state, action: { $0.checkCode() }),
                    PhnoRow("forgot", .button(title: strings.PhnoChatLock_Forgot, kind: state.isBusy ? .disabled : .generic), action: { [weak self] in
                        self?.sendEmailCode(isReset: true)
                    })
                ]
            ]
        }
        return form
    }
    
    private func codeRows(note: String, strings: PresentationStrings, state: PhnoChatLockScreenState) -> [PhnoRow] {
        return [
            PhnoRow("code", .input(title: "", text: state.code, placeholder: strings.PhnoChatLock_Code, type: .password, maxLength: 64), action: { [weak self] in
                self?.submitCode()
            }, textUpdated: { [weak self] text in
                self?.state.update { $0.code = text }
            }),
            PhnoRow("codeNote", .note(note))
        ]
    }
    
    private func emailSections(_ email: PhnoChatLockScreenState.Email, strings: PresentationStrings, state: PhnoChatLockScreenState) -> [[PhnoRow]] {
        let note = email.isReset ? strings.PhnoChatLock_ResetSent(email.address).string : strings.PhnoChatLock_VerifySent(email.address).string
        return [
            [
                PhnoRow("emailCode", .input(title: "", text: state.emailCode, placeholder: strings.PhnoChatLock_EmailCode, type: .number, maxLength: 16), textUpdated: { [weak self] text in
                    self?.state.update { $0.emailCode = text }
                }),
                PhnoRow("emailNote", .note(note))
            ],
            [self.buttonRow(title: email.isReset ? strings.PhnoChatLock_UnlockAll : strings.PhnoChatLock_Confirm, state: state, action: { $0.submitEmailCode() })]
        ]
    }
    
    private func buttonRow(title: String, state: PhnoChatLockScreenState, action: @escaping (PhnoChatLockScreen) -> Void) -> PhnoRow {
        return PhnoRow("done", .button(title: title, kind: state.isBusy ? .disabled : .generic), action: { [weak self] in
            if let self {
                action(self)
            }
        })
    }
    
    // MARK: Secret code
    
    private func submitCode() {
        switch self.state.current.step {
        case .newCode:
            self.setCode()
        case .enterCode:
            self.checkCode()
        case .loading, .proveOwner:
            break
        }
    }
    
    private func setCode() {
        let code = self.state.current.code
        guard code.count >= PhnoChatLockRules.minCodeLength else {
            let strings = self.context.sharedContext.currentPresentationData.with { $0 }.strings
            self.presentAlert(strings.PhnoChatLock_CodeShort("\(PhnoChatLockRules.minCodeLength)").string)
            return
        }
        self.run(self.context.engine.phno.setChatLockCode(code) |> castError(PhnoError.self), completed: { screen in
            screen.finish()
        })
    }
    
    private func checkCode() {
        self.requestDisposable.set((self.context.engine.phno.showLockedChats(code: self.state.current.code)
        |> deliverOnMainQueue).start(next: { [weak self] isRight in
            guard let self else {
                return
            }
            if isRight {
                self.finish()
            } else {
                self.state.update { $0.code = "" }
                self.presentAlert(self.context.sharedContext.currentPresentationData.with { $0 }.strings.PhnoChatLock_WrongCode)
            }
        }))
    }
    
    // MARK: Email
    
    private func sendEmailCode(isReset: Bool) {
        self.state.update { $0.isBusy = true }
        self.requestDisposable.set((self.context.engine.phno.sendChatLockEmailCode()
        |> deliverOnMainQueue).start(next: { [weak self] address in
            self?.state.update { state in
                state.isBusy = false
                state.emailCode = ""
                state.email = PhnoChatLockScreenState.Email(address: address, isReset: isReset)
            }
        }, error: { [weak self] error in
            self?.failed(error)
        }))
    }
    
    private func submitEmailCode() {
        guard let email = self.state.current.email else {
            return
        }
        let emailCode = self.state.current.emailCode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !emailCode.isEmpty else {
            return
        }
        let phno = self.context.engine.phno
        if email.isReset {
            self.run(phno.unlockAllChats(emailCode: emailCode), completed: { screen in
                screen.presentAlert(screen.context.sharedContext.currentPresentationData.with { $0 }.strings.PhnoChatLock_ResetDone)
                screen.close()
            })
        } else {
            self.run(phno.proveChatLockOwner(emailCode: emailCode), completed: { screen in
                screen.isOwnerProven = true
                if screen.provesOwner {
                    screen.finish()
                } else {
                    screen.state.update { $0.email = nil }
                    screen.updateStep()
                }
            })
        }
    }
    
    // MARK: Requests
    
    private func run(_ request: Signal<Never, PhnoError>, completed: @escaping (PhnoChatLockScreen) -> Void) {
        self.state.update { $0.isBusy = true }
        self.requestDisposable.set((request
        |> deliverOnMainQueue).start(error: { [weak self] error in
            self?.failed(error)
        }, completed: { [weak self] in
            guard let self else {
                return
            }
            self.state.update { $0.isBusy = false }
            completed(self)
        }))
    }
    
    private func failed(_ error: PhnoError) {
        self.state.update { $0.isBusy = false }
        let strings = self.context.sharedContext.currentPresentationData.with { $0 }.strings
        if error.code == "EMAIL_NOT_SETUP" && self.state.current.step == .proveOwner {
            self.presentAlert(strings.PhnoChatLock_NeedEmail)
        } else {
            self.presentAlert(phnoErrorText(error, strings: strings))
        }
    }
    
    private func finish() {
        self.close()
        self.finished()
    }
    
    private func close() {
        self.isFinished = true
        self.viewController?.dismiss()
    }
    
    private func presentAlert(_ text: String) {
        self.context.sharedContext.presentGlobalController(phnoTextAlert(context: self.context, text: text), nil)
    }
}
