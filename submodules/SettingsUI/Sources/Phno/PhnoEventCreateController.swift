import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import TelegramStringFormatting
import ItemListUI
import PresentationDataUtils
import AccountContext

/// The form for a new event, which goes to the chat as a card.
public func phnoEventCreateController(context: AccountContext, peerId: EnginePeer.Id) -> ViewController {
    return PhnoEventCreateScreen(context: context, peerId: peerId).controller()
}

private let hour: Int32 = 60 * 60

private struct PhnoEventCreateState: Equatable {
    enum DateField {
        case start
        case end
    }
    
    var title = ""
    var description = ""
    var startDate: Int32
    var endDate: Int32?
    var place = ""
    var callLink = ""
    var cover: UIImage?
    /// The one whose wheels are open.
    var editedDate: DateField?
    var isSending = false
}

private final class PhnoEventCreateScreen {
    private let context: AccountContext
    private let peerId: EnginePeer.Id
    private let state: PhnoFormState<PhnoEventCreateState>
    private let sendDisposable = MetaDisposable()
    private var photoPicker: PhnoPhotoPicker?
    private weak var viewController: ViewController?
    
    init(context: AccountContext, peerId: EnginePeer.Id) {
        self.context = context
        self.peerId = peerId
        // The full hour after the next one, as in the web app.
        let now = Int32(Date().timeIntervalSince1970)
        self.state = PhnoFormState(PhnoEventCreateState(startDate: (now / hour + 2) * hour))
    }
    
    deinit {
        self.sendDisposable.dispose()
    }
    
    func controller() -> ViewController {
        let controller = phnoFormController(context: self.context, state: self.state.signal, disposable: EmptyDisposable, form: { presentationData, state in
            return self.form(presentationData: presentationData, state: state)
        })
        self.viewController = controller
        return controller
    }
    
    // MARK: Form
    
    private func form(presentationData: PresentationData, state: PhnoEventCreateState) -> PhnoForm {
        let strings = presentationData.strings
        var form = PhnoForm(title: strings.PhnoEvent_New)
        form.doneButton = ItemListNavigationButton(content: .text(strings.MediaPicker_Send), style: state.isSending ? .activity : .bold, enabled: !state.isSending, action: { [weak self] in
            self?.send()
        })
        form.sections = [
            [
                self.inputRow("title", placeholder: strings.PhnoEvent_Title, text: state.title, maxLength: 128, field: \.title),
                PhnoRow("description", .multilineInput(text: state.description, placeholder: strings.PhnoEvent_Description, maxLength: 2048), textUpdated: { [weak self] text in
                    self?.state.update { $0.description = text }
                })
            ],
            self.dateRows(presentationData: presentationData, state: state),
            [
                self.inputRow("place", placeholder: strings.PhnoEvent_Place, text: state.place, maxLength: 256, field: \.place),
                self.inputRow("callLink", placeholder: strings.PhnoEvent_CallLink, text: state.callLink, type: .regular(capitalization: false, autocorrection: false), maxLength: 256, field: \.callLink)
            ],
            self.coverRows(strings: strings, state: state)
        ]
        return form
    }
    
    private func inputRow(_ id: String, placeholder: String, text: String, type: ItemListSingleLineInputItemType = .regular(capitalization: true, autocorrection: true), maxLength: Int, field: WritableKeyPath<PhnoEventCreateState, String>) -> PhnoRow {
        return PhnoRow(id, .input(title: "", text: text, placeholder: placeholder, type: type, maxLength: maxLength), textUpdated: { [weak self] text in
            self?.state.update { $0[keyPath: field] = text }
        })
    }
    
    private func dateRows(presentationData: PresentationData, state: PhnoEventCreateState) -> [PhnoRow] {
        let strings = presentationData.strings
        let text: (Int32) -> String = { timestamp in
            return stringForMediumDate(timestamp: timestamp, strings: strings, dateTimeFormat: presentationData.dateTimeFormat)
        }
        var rows = [PhnoRow("start", .disclosure(title: strings.PhnoEvent_Start, label: text(state.startDate), isDetail: false, icon: nil), action: { [weak self] in
            self?.toggleDate(.start)
        })]
        if state.editedDate == .start {
            rows.append(PhnoRow("startWheels", .date(state.startDate), dateUpdated: { [weak self] timestamp in
                self?.state.update { state in
                    // The event keeps its length.
                    state.endDate = state.endDate.map { $0 + timestamp - state.startDate }
                    state.startDate = timestamp
                }
            }))
        }
        rows.append(PhnoRow("end", .disclosure(title: strings.PhnoEvent_End, label: state.endDate.map(text) ?? "", isDetail: false, icon: nil), action: { [weak self] in
            self?.toggleDate(.end)
        }))
        if let endDate = state.endDate, state.editedDate == .end {
            rows.append(PhnoRow("endWheels", .date(endDate), dateUpdated: { [weak self] timestamp in
                self?.state.update { $0.endDate = timestamp }
            }))
            rows.append(PhnoRow("removeEnd", .button(title: strings.PhnoEvent_EndRemove, kind: .destructive), action: { [weak self] in
                self?.state.update { state in
                    state.endDate = nil
                    state.editedDate = nil
                }
            }))
        }
        return rows
    }
    
    private func toggleDate(_ field: PhnoEventCreateState.DateField) {
        self.viewController?.view.endEditing(true)
        self.state.update { state in
            state.editedDate = state.editedDate == field ? nil : field
            if field == .end && state.endDate == nil {
                state.endDate = state.startDate + hour
            }
        }
    }
    
    private func coverRows(strings: PresentationStrings, state: PhnoEventCreateState) -> [PhnoRow] {
        guard let cover = state.cover else {
            return [PhnoRow("pickCover", .button(title: strings.PhnoEvent_Cover, kind: .generic), action: { [weak self] in
                self?.pickCover()
            })]
        }
        return [
            PhnoRow("cover", .photo(cover)),
            PhnoRow("removeCover", .button(title: strings.PhnoEvent_CoverRemove, kind: .destructive), action: { [weak self] in
                self?.state.update { $0.cover = nil }
            })
        ]
    }
    
    private func pickCover() {
        self.viewController?.view.endEditing(true)
        let picker = PhnoPhotoPicker(picked: { [weak self] image in
            let cover = phnoScaledImage(image, maxSide: 1280.0)
            self?.state.update { $0.cover = cover }
        })
        self.photoPicker = picker
        picker.present(context: self.context)
    }
    
    // MARK: Sending
    
    private func send() {
        let context = self.context
        let peerId = self.peerId
        let state = self.state.current
        let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
        guard !state.isSending else {
            return
        }
        let trim: (String) -> String = { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        let title = trim(state.title)
        let place = trim(state.place)
        let callLink = trim(state.callLink)
        guard !title.isEmpty else {
            self.presentAlert(strings.PhnoEvent_TitleMissing)
            return
        }
        if let endDate = state.endDate, endDate < state.startDate {
            self.presentAlert(strings.PhnoEvent_DateInvalid)
            return
        }
        let cover: Signal<PhnogramMediaImage?, PhnoError>
        if let image = state.cover {
            cover = phnoUploadImage(context: context, image: image)
            |> map { photo -> PhnogramMediaImage? in
                return photo
            }
        } else {
            cover = .single(nil)
        }
        self.state.update { $0.isSending = true }
        self.sendDisposable.set((cover
        |> mapToSignal { photo -> Signal<Never, PhnoError> in
            return context.engine.phno.createEvent(peerId: peerId, draft: PhnoEventDraft(title: title, description: trim(state.description), startDate: state.startDate, endDate: state.endDate, place: place.isEmpty ? nil : place, callLink: callLink.isEmpty ? nil : callLink, photo: photo))
        }
        |> deliverOnMainQueue).start(error: { [weak self] error in
            self?.state.update { $0.isSending = false }
            // For an event that does not exist yet this answer is about its texts.
            self?.presentAlert(error.code == "EVENT_INVALID" ? strings.PhnoError_TextTooLong : phnoErrorText(error, strings: strings))
        }, completed: { [weak self] in
            self?.viewController?.dismiss()
        }))
    }
    
    private func presentAlert(_ text: String) {
        self.viewController?.present(phnoTextAlert(context: self.context, text: text), in: .window(.root))
    }
}
