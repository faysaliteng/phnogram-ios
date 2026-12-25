import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import AccountContext

/// The buttons that customers see above the message field in their chats with the current user.
func phnoQuickButtonsController(context: AccountContext) -> ViewController {
    return PhnoQuickButtonsScreen(context: context).controller()
}

private struct PhnoQuickButtonDraft: Equatable {
    enum Kind: Int {
        case catalog
        case link
        case message
    }
    
    let id: Int
    var text = ""
    var kind: Kind = .message
    var link = ""
    var message = ""
    
    init(id: Int) {
        self.id = id
    }
    
    init(id: Int, chip: PhnoBusinessChip) {
        self.id = id
        self.text = chip.text
        switch chip.action {
        case .catalog:
            self.kind = .catalog
        case let .link(url):
            self.kind = .link
            self.link = url
        case let .message(message):
            self.kind = .message
            self.message = message
        }
    }
    
    /// Nil while something is missing.
    var chip: PhnoBusinessChip? {
        let text = self.text.trimmingCharacters(in: .whitespacesAndNewlines)
        let link = self.link.trimmingCharacters(in: .whitespacesAndNewlines)
        let message = self.message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            return nil
        }
        switch self.kind {
        case .catalog:
            return PhnoBusinessChip(text: text, action: .catalog)
        case .link:
            return phnoIsWebLink(link) ? PhnoBusinessChip(text: text, action: .link(link)) : nil
        case .message:
            return message.isEmpty ? nil : PhnoBusinessChip(text: text, action: .message(message))
        }
    }
}

private struct PhnoQuickButtonsState: Equatable {
    /// Nil until the server has answered: what is saved replaces all buttons.
    var drafts: [PhnoQuickButtonDraft]?
    var nextId = 0
    var error: PhnoError?
    var isSaving = false
}

private final class PhnoQuickButtonsScreen {
    private let context: AccountContext
    private let state = PhnoFormState(PhnoQuickButtonsState())
    private let loadDisposable = MetaDisposable()
    private let saveDisposable = MetaDisposable()
    private weak var viewController: ViewController?
    
    init(context: AccountContext) {
        self.context = context
        self.loadDisposable.set((context.engine.phno.currentBusinessChips(userId: context.account.peerId)
        |> deliverOnMainQueue).start(next: { [weak self] chips in
            self?.state.update { state in
                state.drafts = chips.enumerated().map { PhnoQuickButtonDraft(id: $0.offset, chip: $0.element) }
                state.nextId = chips.count
            }
        }, error: { [weak self] error in
            self?.state.update { $0.error = error }
        }))
    }
    
    deinit {
        self.loadDisposable.dispose()
        self.saveDisposable.dispose()
    }
    
    func controller() -> ViewController {
        let controller = phnoFormController(context: self.context, state: self.state.signal, disposable: EmptyDisposable, form: { presentationData, state in
            return self.form(strings: presentationData.strings, state: state)
        })
        self.viewController = controller
        return controller
    }
    
    // MARK: Form
    
    private func form(strings: PresentationStrings, state: PhnoQuickButtonsState) -> PhnoForm {
        var form = PhnoForm(title: strings.PhnoChips_Title)
        guard let drafts = state.drafts else {
            form.isLoading = state.error == nil
            form.emptyText = state.error.flatMap { phnoErrorText($0, strings: strings) }
            return form
        }
        form.doneButton = phnoDoneButton(title: strings.Common_Save, isBusy: state.isSaving, action: { [weak self] in
            self?.save()
        })
        form.sections = drafts.map { self.rows($0, strings: strings) }
        var last: [PhnoRow] = []
        if drafts.count < phnoMaxBusinessChips {
            last.append(PhnoRow("add", .button(title: strings.PhnoChips_New, kind: .generic), action: { [weak self] in
                self?.state.update { state in
                    state.drafts?.append(PhnoQuickButtonDraft(id: state.nextId))
                    state.nextId += 1
                }
            }))
        }
        last.append(PhnoRow("hint", .note(strings.PhnoChips_Hint)))
        form.sections.append(last)
        return form
    }
    
    private func rows(_ draft: PhnoQuickButtonDraft, strings: PresentationStrings) -> [PhnoRow] {
        let id = draft.id
        var rows = [
            PhnoRow("text\(id)", .input(title: "", text: draft.text, placeholder: strings.PhnoChips_Text, type: .regular(capitalization: true, autocorrection: true), maxLength: 24), textUpdated: { [weak self] text in
                self?.update(id) { $0.text = text }
            }),
            PhnoRow("kind\(id)", .disclosure(title: strings.PhnoChips_Action, label: self.title(draft.kind, strings: strings), isDetail: true, icon: nil), action: { [weak self] in
                self?.chooseKind(id)
            })
        ]
        switch draft.kind {
        case .catalog:
            break
        case .link:
            rows.append(PhnoRow("link\(id)", .input(title: "", text: draft.link, placeholder: strings.PhnoChips_Url, type: .regular(capitalization: false, autocorrection: false), maxLength: 1024), textUpdated: { [weak self] text in
                self?.update(id) { $0.link = text }
            }))
        case .message:
            rows.append(PhnoRow("message\(id)", .multilineInput(text: draft.message, placeholder: strings.PhnoChips_Message, maxLength: 1024), textUpdated: { [weak self] text in
                self?.update(id) { $0.message = text }
            }))
        }
        rows.append(PhnoRow("remove\(id)", .button(title: strings.Common_Delete, kind: .destructive), action: { [weak self] in
            self?.state.update { $0.drafts?.removeAll(where: { $0.id == id }) }
        }))
        return rows
    }
    
    private func title(_ kind: PhnoQuickButtonDraft.Kind, strings: PresentationStrings) -> String {
        switch kind {
        case .catalog:
            return strings.PhnoChips_ActionCatalog
        case .link:
            return strings.PhnoChips_ActionUrl
        case .message:
            return strings.PhnoChips_ActionMessage
        }
    }
    
    private func update(_ id: Int, _ change: (inout PhnoQuickButtonDraft) -> Void) {
        self.state.update { state in
            guard var drafts = state.drafts, let index = drafts.firstIndex(where: { $0.id == id }) else {
                return
            }
            change(&drafts[index])
            state.drafts = drafts
        }
    }
    
    private func chooseKind(_ id: Int) {
        self.viewController?.view.endEditing(true)
        let strings = self.context.sharedContext.currentPresentationData.with { $0 }.strings
        let kinds: [PhnoQuickButtonDraft.Kind] = [.message, .link, .catalog]
        self.viewController?.present(phnoActionSheet(context: self.context, title: strings.PhnoChips_Action, items: kinds.map { kind -> PhnoSheetItem in
            return (self.title(kind, strings: strings), false, { [weak self] in
                self?.update(id) { $0.kind = kind }
            })
        }), in: .window(.root))
    }
    
    // MARK: Saving
    
    private func save() {
        let context = self.context
        let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
        guard let drafts = self.state.current.drafts, !self.state.current.isSaving else {
            return
        }
        let chips = drafts.compactMap { $0.chip }
        guard chips.count == drafts.count else {
            self.viewController?.present(phnoTextAlert(context: context, text: strings.PhnoChips_Invalid), in: .window(.root))
            return
        }
        self.state.update { $0.isSaving = true }
        self.saveDisposable.set((context.engine.phno.setBusinessChips(chips)
        |> deliverOnMainQueue).start(error: { [weak self] error in
            self?.state.update { $0.isSaving = false }
            self?.viewController?.present(phnoErrorAlert(context: context, error: error), in: .window(.root))
        }, completed: { [weak self] in
            self?.viewController?.dismiss()
        }))
    }
}
