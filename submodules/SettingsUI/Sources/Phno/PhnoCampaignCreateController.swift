import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import AccountContext

private let maxCampaignTextLength = 3000
/// Of the text below a photo.
private let maxCampaignCaptionLength = 900

private struct PhnoCampaignAudienceOption: Equatable {
    let audience: PhnoCampaignAudience
    let title: String
}

private struct PhnoCampaignCreateState: Equatable {
    /// Nil while they are loading.
    var options: [PhnoCampaignAudienceOption]?
    /// Kept apart from the options, so that it survives a reload of them.
    var audience: PhnoCampaignAudience?
    var error: PhnoError?
    var title = ""
    var message = ""
    var photo: UIImage?
    /// The same picture, small enough for the form.
    var photoPreview: UIImage?
    var isSending = false
    
    /// Nil if the picked list or folder is gone.
    var validAudience: PhnoCampaignAudience? {
        return self.options?.first(where: { $0.audience == self.audience })?.audience
    }
}

/// The form for a new offer.
final class PhnoCampaignCreateScreen {
    private let context: AccountContext
    private let state = PhnoFormState(PhnoCampaignCreateState())
    /// One for the whole form: however often it is sent, the customers get it once.
    private let randomId = PhnogramEngine.Phno.newRandomId()
    private let loadDisposable = MetaDisposable()
    private var photoPicker: PhnoPhotoPicker?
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
        // Also after a list was made on the next screen.
        controller.didAppear = { [weak self] _ in
            self?.load()
        }
        self.viewController = controller
        return controller
    }
    
    private func load() {
        self.loadDisposable.set((combineLatest(
            self.context.engine.phno.broadcastLists(),
            self.context.engine.peers.currentChatListFilters() |> castError(PhnoError.self)
        )
        |> deliverOnMainQueue).start(next: { [weak self] lists, filters in
            var options = lists.map { PhnoCampaignAudienceOption(audience: .list($0.id), title: $0.title) }
            for case let .filter(id, title, _, data) in filters {
                // The server takes only the people who were put into the folder by hand.
                let people = (data.includePeers.pinnedPeers + data.includePeers.peers).filter { $0.namespace == Namespaces.Peer.CloudUser }
                if !people.isEmpty {
                    options.append(PhnoCampaignAudienceOption(audience: .folder(id), title: title.text))
                }
            }
            self?.state.update { state in
                state.options = options
                state.error = nil
            }
        }, error: { [weak self] error in
            self?.state.update { $0.error = error }
        }))
    }
    
    // MARK: Form
    
    private func form(strings: PresentationStrings, state: PhnoCampaignCreateState) -> PhnoForm {
        var form = PhnoForm(title: strings.PhnoCampaign_New)
        guard let options = state.options else {
            form.isLoading = state.error == nil
            form.emptyText = state.error.flatMap { phnoErrorText($0, strings: strings) }
            return form
        }
        guard !options.isEmpty else {
            form.sections = [[
                PhnoRow("noAudience", .text(strings.PhnoCampaign_NoAudience)),
                PhnoRow("lists", .button(title: strings.PhnoBroadcast_Title, kind: .generic), action: {
                    self.viewController?.push(phnoBroadcastListsController(context: self.context))
                })
            ]]
            return form
        }
        form.doneButton = phnoDoneButton(title: strings.MediaPicker_Send, isBusy: state.isSending, action: { [weak self] in
            self?.send()
        })
        form.sections.append([PhnoRow("title", .input(title: "", text: state.title, placeholder: strings.PhnoCampaign_Name, type: .regular(capitalization: true, autocorrection: true), maxLength: 64), textUpdated: { [weak self] text in
            self?.state.update { $0.title = text }
        })])
        form.sections.append(self.photoRows(strings: strings, state: state) + [
            PhnoRow("message", .multilineInput(text: state.message, placeholder: strings.PhnoCampaign_Text, maxLength: maxCampaignTextLength), textUpdated: { [weak self] text in
                self?.state.update { $0.message = text }
            }),
            PhnoRow("footer", .note(strings.PhnoCampaign_FooterHint))
        ])
        form.sections.append([PhnoRow("audience", .header(strings.PhnoCampaign_Audience.uppercased()))] + options.map { option in
            return PhnoRow("option-\(option.audience)", .check(title: option.title, isChecked: option.audience == state.audience), action: { [weak self] in
                self?.state.update { $0.audience = option.audience }
            })
        })
        return form
    }
    
    private func photoRows(strings: PresentationStrings, state: PhnoCampaignCreateState) -> [PhnoRow] {
        guard let preview = state.photoPreview else {
            return [PhnoRow("pickPhoto", .button(title: strings.PhnoProduct_PhotoAdd, kind: .generic), action: { [weak self] in
                self?.pickPhoto()
            })]
        }
        return [
            PhnoRow("photo", .photo(preview)),
            PhnoRow("pickPhoto", .button(title: strings.PhnoProduct_PhotoChange, kind: .generic), action: { [weak self] in
                self?.pickPhoto()
            }),
            PhnoRow("removePhoto", .button(title: strings.PhnoProduct_PhotoRemove, kind: .destructive), action: { [weak self] in
                self?.state.update { state in
                    state.photo = nil
                    state.photoPreview = nil
                }
            })
        ]
    }
    
    private func pickPhoto() {
        self.viewController?.view.endEditing(true)
        let picker = PhnoPhotoPicker(picked: { [weak self] image in
            self?.state.update { state in
                state.photo = image
                state.photoPreview = phnoScaledImage(image, maxSide: 640.0)
            }
        })
        self.photoPicker = picker
        picker.present(context: self.context)
    }
    
    // MARK: Sending
    
    private func send() {
        let context = self.context
        let state = self.state.current
        let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
        let title = state.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let message = state.message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !state.isSending else {
            return
        }
        guard !title.isEmpty else {
            self.presentAlert(strings.PhnoCampaign_NameMissing)
            return
        }
        guard !message.isEmpty || state.photo != nil else {
            self.presentAlert(strings.PhnoCampaign_TextMissing)
            return
        }
        guard state.photo == nil || message.count <= maxCampaignCaptionLength else {
            self.presentAlert(strings.PhnoCampaign_TooLong)
            return
        }
        guard let audience = state.validAudience else {
            self.presentAlert(strings.PhnoCampaign_AudienceMissing)
            return
        }
        let photo: Signal<PhnogramMediaImage?, PhnoError>
        if let image = state.photo {
            photo = phnoUploadImage(context: context, image: image)
            |> map(Optional.init)
        } else {
            photo = .single(nil)
        }
        let randomId = self.randomId
        self.state.update { $0.isSending = true }
        // Not tied to the screen: the result is told also when it was closed meanwhile.
        let _ = (photo
        |> mapToSignal { photo -> Signal<PhnoCampaign, PhnoError> in
            return context.engine.phno.sendCampaign(audience: audience, title: title, message: message, photo: photo, randomId: randomId)
        }
        |> deliverOnMainQueue).startStandalone(next: { [weak self] campaign in
            self?.viewController?.dismiss()
            context.sharedContext.presentGlobalController(phnoTextAlert(context: context, text: strings.PhnoCampaign_Result("\(campaign.sentCount)", "\(campaign.skippedCount)").string), nil)
        }, error: { [weak self] error in
            self?.state.update { $0.isSending = false }
            context.sharedContext.presentGlobalController(phnoErrorAlert(context: context, error: error), nil)
        })
    }
    
    private func presentAlert(_ text: String) {
        self.viewController?.present(phnoTextAlert(context: self.context, text: text), in: .window(.root))
    }
}
