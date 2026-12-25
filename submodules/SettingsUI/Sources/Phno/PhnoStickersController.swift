import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import ItemListUI
import PresentationDataUtils
import AccountContext

private let stickerSide: CGFloat = 512.0
private let defaultEmoji = "🙂"

/// Makes a sticker out of a photo, or sends the card of a sticker pack to the chat. `sendSticker` gets the finished sticker.
public func phnoStickersController(context: AccountContext, peerId: EnginePeer.Id, sendSticker: @escaping (PhnogramMediaFile) -> Void) -> ViewController {
    return PhnoStickersScreen(context: context, peerId: peerId, sendSticker: sendSticker).controller()
}

private struct PhnoStickersState: Equatable {
    var image: UIImage?
    var preview: UIImage?
    var emoji = defaultEmoji
    var isOutlined = true
    /// Not known until the first answer of the database.
    var packs: [StickerPackCollectionInfo]?
    var isSending = false
}

private final class PhnoStickersScreen {
    private let context: AccountContext
    private let peerId: EnginePeer.Id
    private let sendSticker: (PhnogramMediaFile) -> Void
    private let state = PhnoFormState(PhnoStickersState())
    private let packsDisposable = MetaDisposable()
    private let sendDisposable = MetaDisposable()
    private var photoPicker: PhnoPhotoPicker?
    private weak var viewController: ViewController?
    
    init(context: AccountContext, peerId: EnginePeer.Id, sendSticker: @escaping (PhnogramMediaFile) -> Void) {
        self.context = context
        self.peerId = peerId
        self.sendSticker = sendSticker
        self.packsDisposable.set((context.engine.data.subscribe(PhnogramEngine.EngineData.Item.ItemCollections.InstalledPackInfos(namespace: Namespaces.ItemCollection.CloudStickerPacks))
        |> deliverOnMainQueue).start(next: { [weak self] entries in
            self?.state.update { $0.packs = entries.compactMap { $0.info as? StickerPackCollectionInfo } }
        }))
    }
    
    deinit {
        self.packsDisposable.dispose()
        self.sendDisposable.dispose()
    }
    
    func controller() -> ViewController {
        let controller = phnoFormController(context: self.context, state: self.state.signal, disposable: EmptyDisposable, form: { presentationData, state in
            return self.form(strings: presentationData.strings, state: state)
        })
        self.viewController = controller
        return controller
    }
    
    private func form(strings: PresentationStrings, state: PhnoStickersState) -> PhnoForm {
        var form = PhnoForm(title: strings.PhnoSticker_Menu)
        form.doneButton = phnoDoneButton(title: strings.MediaPicker_Send, isBusy: state.isSending, isEnabled: state.image != nil, action: { [weak self] in
            self?.makeSticker()
        })
        var makeRows = [PhnoRow("makeHeader", .header(strings.PhnoSticker_Make.uppercased()))]
        if let preview = state.preview {
            makeRows.append(PhnoRow("photo", .photo(preview)))
        }
        makeRows.append(PhnoRow("pick", .button(title: state.image == nil ? strings.Common_ChoosePhoto : strings.PhnoProduct_PhotoChange, kind: .generic), action: { [weak self] in
            self?.pickPhoto()
        }))
        makeRows.append(PhnoRow("emoji", .input(title: strings.PhnoSticker_Emoji, text: state.emoji, placeholder: defaultEmoji, type: .regular(capitalization: false, autocorrection: false), maxLength: 16), textUpdated: { [weak self] text in
            self?.state.update { $0.emoji = text }
        }))
        makeRows.append(PhnoRow("outline", .toggle(title: strings.PhnoSticker_Outline, value: state.isOutlined), valueUpdated: { [weak self] value in
            self?.state.update { $0.isOutlined = value }
        }))
        form.sections.append(makeRows)
        
        guard let packs = state.packs else {
            return form
        }
        var packRows = [PhnoRow("packHeader", .header(strings.PhnoSticker_SendPack.uppercased()))]
        if packs.isEmpty {
            packRows.append(PhnoRow("noPacks", .note(strings.PhnoSticker_NoPacks)))
        }
        for pack in packs {
            packRows.append(PhnoRow("pack-\(pack.id.id)", .disclosure(title: pack.title, label: "", isDetail: false, icon: nil), action: { [weak self] in
                self?.sendPack(pack)
            }))
        }
        form.sections.append(packRows)
        return form
    }
    
    private func pickPhoto() {
        self.viewController?.view.endEditing(true)
        let picker = PhnoPhotoPicker(picked: { [weak self] image in
            self?.state.update { state in
                state.image = phnoScaledImage(image, maxSide: stickerSide, isOpaque: false)
                state.preview = phnoScaledImage(image, maxSide: 640.0)
            }
        })
        self.photoPicker = picker
        picker.present(context: self.context)
    }
    
    private func makeSticker() {
        let state = self.state.current
        guard !state.isSending, let image = state.image else {
            return
        }
        let context = self.context
        let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
        // PNG, so that see-through parts stay so.
        guard let data = image.pngData() else {
            self.viewController?.present(phnoTextAlert(context: context, text: strings.PhnoSticker_MakeFailed), in: .window(.root))
            return
        }
        self.state.update { $0.isSending = true }
        let emoji = state.emoji.trimmingCharacters(in: .whitespacesAndNewlines)
        self.sendDisposable.set((context.engine.phno.makeSticker(imageData: data, emoji: emoji.isEmpty ? defaultEmoji : emoji, isOutlined: state.isOutlined)
        |> deliverOnMainQueue).start(next: { [weak self] sticker in
            guard let self else {
                return
            }
            self.viewController?.dismiss()
            self.sendSticker(sticker)
        }, error: { [weak self] error in
            let isBadPicture = error.code.isEmpty || error.code == "PHOTO_INVALID"
            self?.failed(text: isBadPicture ? strings.PhnoSticker_MakeFailed : phnoErrorText(error, strings: strings))
        }))
    }
    
    private func sendPack(_ pack: StickerPackCollectionInfo) {
        guard !self.state.current.isSending else {
            return
        }
        self.state.update { $0.isSending = true }
        let context = self.context
        let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
        self.sendDisposable.set((context.engine.phno.sendStickerPack(pack, peerId: self.peerId)
        |> deliverOnMainQueue).start(error: { [weak self] error in
            self?.failed(text: phnoErrorText(error, strings: strings))
        }, completed: { [weak self] in
            self?.viewController?.dismiss()
        }))
    }
    
    private func failed(text: String) {
        self.state.update { $0.isSending = false }
        self.viewController?.present(phnoTextAlert(context: self.context, text: text), in: .window(.root))
    }
}
