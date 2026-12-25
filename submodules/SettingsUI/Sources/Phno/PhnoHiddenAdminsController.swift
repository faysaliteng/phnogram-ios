import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import AccountContext

private struct PhnoHiddenAdminsState: Equatable {
    var peer: EnginePeer?
    var hiding: PhnoAdminHiding?
    var isBusy = false
    /// Set when there is nothing to show.
    var loadError: PhnoError?
}

/// Every admin of a supergroup or channel hides or shows themselves here. The owner also says whether others may.
public func phnoHiddenAdminsController(context: AccountContext, peerId: EnginePeer.Id) -> ViewController {
    return PhnoHiddenAdminsScreen(context: context, peerId: peerId).controller()
}

private final class PhnoHiddenAdminsScreen {
    private let context: AccountContext
    private let peerId: EnginePeer.Id
    private let state = PhnoFormState(PhnoHiddenAdminsState())
    private let disposable = DisposableSet()
    private weak var viewController: ViewController?
    
    init(context: AccountContext, peerId: EnginePeer.Id) {
        self.context = context
        self.peerId = peerId
        self.disposable.add((context.engine.data.subscribe(PhnogramEngine.EngineData.Item.Peer.Peer(id: peerId))
        |> deliverOnMainQueue).start(next: { [weak self] peer in
            self?.state.update { $0.peer = peer }
        }))
        self.load()
    }
    
    deinit {
        self.disposable.dispose()
    }
    
    func controller() -> ViewController {
        let controller = phnoFormController(context: self.context, state: self.state.signal, disposable: EmptyDisposable, form: { presentationData, state in
            return self.form(strings: presentationData.strings, state: state)
        })
        self.viewController = controller
        return controller
    }
    
    /// Also puts a refused switch back.
    private func load() {
        self.disposable.add((self.context.engine.phno.adminHiding(peerId: self.peerId)
        |> deliverOnMainQueue).start(next: { [weak self] hiding in
            self?.state.update {
                $0.hiding = hiding
                $0.isBusy = false
            }
        }, error: { [weak self] error in
            self?.state.update {
                $0.isBusy = false
                $0.loadError = error
            }
        }))
    }
    
    private func form(strings: PresentationStrings, state: PhnoHiddenAdminsState) -> PhnoForm {
        var form = PhnoForm(title: strings.PhnoHideAdmin_Title)
        if state.hiding == nil, let error = state.loadError {
            form.emptyText = phnoErrorText(error, strings: strings)
            return form
        }
        guard let hiding = state.hiding, case let .channel(channel)? = state.peer else {
            form.isLoading = true
            return form
        }
        let isOwner = channel.flags.contains(.isCreator)
        var isGroup = false
        if case .group = channel.info {
            isGroup = true
        }
        
        var rows: [PhnoRow] = []
        if hiding.isForbidden && !isOwner && !hiding.isHidden {
            rows.append(PhnoRow("forbidden", .note(strings.PhnoHideAdmin_Forbidden)))
        } else {
            rows.append(PhnoRow("hide", .toggle(title: strings.PhnoHideAdmin_HideMe, value: hiding.isHidden), valueUpdated: { value in
                self.save(self.context.engine.phno.setAdminHidden(peerId: self.peerId, isHidden: value), change: { $0.isHidden = value })
            }))
            var hint = [isGroup ? strings.PhnoHideAdmin_HintGroup : strings.PhnoHideAdmin_HintChannel, strings.PhnoHideAdmin_Info]
            if hiding.isListed {
                hint.append(strings.PhnoHideAdmin_Listed)
            }
            rows.append(PhnoRow("hint", .note(hint.joined(separator: "\n\n"))))
        }
        form.sections = [rows]
        if isOwner {
            form.sections.append([
                PhnoRow("allow", .toggle(title: strings.PhnoHideAdmin_Allow, value: !hiding.isForbidden), valueUpdated: { value in
                    self.save(self.context.engine.phno.setAdminHidingAllowed(peerId: self.peerId, isAllowed: value), change: { $0.isForbidden = !value })
                }),
                PhnoRow("allowHint", .note(strings.PhnoHideAdmin_AllowHint))
            ])
        }
        return form
    }
    
    private func save(_ signal: Signal<Never, PhnoError>, change: @escaping (inout PhnoAdminHiding) -> Void) {
        let previous = self.state.current.hiding
        self.state.update { state in
            if var hiding = state.hiding {
                change(&hiding)
                state.hiding = hiding
            }
        }
        guard !self.state.current.isBusy else {
            // The switch was touched while the last change is on its way.
            Queue.mainQueue().justDispatch {
                self.state.update { $0.hiding = previous }
            }
            return
        }
        self.state.update { $0.isBusy = true }
        let context = self.context
        let peerId = self.peerId
        let _ = (signal
        |> deliverOnMainQueue).startStandalone(error: { [weak self] error in
            self?.state.update { $0.hiding = previous }
            self?.show(error)
            self?.load()
        }, completed: { [weak self] in
            // The server drops the saved "send as", so what the app knows of it is old.
            context.account.viewTracker.forceUpdateCachedPeerData(peerId: peerId)
            self?.load()
        })
    }
    
    private func show(_ error: PhnoError) {
        let strings = self.context.sharedContext.currentPresentationData.with { $0 }.strings
        let text = error.code == "ADMIN_HIDING_FORBIDDEN" ? strings.PhnoHideAdmin_Forbidden : strings.PhnoHideAdmin_Failed
        self.viewController?.present(phnoTextAlert(context: self.context, text: text), in: .window(.root))
    }
}
