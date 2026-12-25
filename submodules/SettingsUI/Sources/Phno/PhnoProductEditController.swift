import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import ItemListUI
import PresentationDataUtils
import AccountContext

/// The form for a new product, or for one of the current user's own.
func phnoProductEditController(context: AccountContext, product: PhnoProduct?, defaultCurrency: String, saved: @escaping () -> Void) -> ViewController {
    return PhnoProductEditScreen(context: context, product: product, defaultCurrency: defaultCurrency, saved: saved).controller()
}

private struct PhnoProductEditState: Equatable {
    var title: String
    var price: String
    var currency: String
    var description: String
    var url: String
    var collection: String
    var isHidden: Bool
    /// The photo the product keeps, if no new one is picked.
    var photo: PhnogramMediaImage?
    var pickedPhoto: UIImage?
    /// What the form shows of either.
    var photoImage: UIImage?
    var isSaving = false
}

private final class PhnoProductEditScreen {
    private let context: AccountContext
    private let productId: Int64?
    private let saved: () -> Void
    private let state: PhnoFormState<PhnoProductEditState>
    private let photoDisposable = MetaDisposable()
    private let saveDisposable = MetaDisposable()
    private var photoPicker: PhnoPhotoPicker?
    private weak var viewController: ViewController?
    
    init(context: AccountContext, product: PhnoProduct?, defaultCurrency: String, saved: @escaping () -> Void) {
        self.context = context
        self.productId = product?.id
        self.saved = saved
        self.state = PhnoFormState(PhnoProductEditState(
            title: product?.title ?? "",
            price: product.flatMap { PhnoMoney.input($0.price, currency: $0.currency) } ?? "",
            currency: product?.currency ?? defaultCurrency,
            description: product?.description ?? "",
            url: product?.url ?? "",
            collection: product?.collection ?? "",
            isHidden: product?.isHidden ?? false,
            photo: product?.photo
        ))
        if let photo = product?.photo {
            self.photoDisposable.set((phnoPhotoImage(context: context, photo: photo)
            |> deliverOnMainQueue).start(next: { [weak self] image in
                self?.state.update { $0.photoImage = image }
            }))
        }
    }
    
    deinit {
        self.photoDisposable.dispose()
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
    
    private func form(strings: PresentationStrings, state: PhnoProductEditState) -> PhnoForm {
        var form = PhnoForm(title: self.productId == nil ? strings.PhnoProduct_New : strings.PhnoProduct_Edit)
        form.doneButton = ItemListNavigationButton(content: .text(strings.Common_Save), style: state.isSaving ? .activity : .bold, enabled: !state.isSaving, action: { [weak self] in
            self?.save()
        })
        form.sections.append(self.photoRows(strings: strings, state: state))
        form.sections.append([
            self.inputRow("title", placeholder: strings.PhnoProduct_Title, text: state.title, maxLength: 128, field: \.title),
            self.inputRow("price", title: strings.PhnoProduct_Price, placeholder: "12.50", text: state.price, type: .decimal, maxLength: 15, field: \.price),
            self.inputRow("currency", title: strings.PhnoProduct_Currency, placeholder: "USD", text: state.currency, maxLength: 3, field: \.currency),
            PhnoRow("description", .multilineInput(text: state.description, placeholder: strings.PhnoProduct_Description, maxLength: 1024), textUpdated: { [weak self] text in
                self?.state.update { $0.description = text }
            })
        ])
        form.sections.append([
            self.inputRow("url", placeholder: strings.PhnoProduct_Url, text: state.url, type: .regular(capitalization: false, autocorrection: false), maxLength: 512, field: \.url),
            self.inputRow("collection", placeholder: strings.PhnoProduct_Collection, text: state.collection, maxLength: 128, field: \.collection)
        ])
        form.sections.append([PhnoRow("hidden", .toggle(title: strings.PhnoProduct_Hide, value: state.isHidden), valueUpdated: { [weak self] value in
            self?.state.update { $0.isHidden = value }
        }), PhnoRow("about", .note(strings.PhnoProduct_About))])
        if self.productId != nil {
            form.sections.append([PhnoRow("delete", .button(title: strings.Common_Delete, kind: state.isSaving ? .disabled : .destructive), action: { [weak self] in
                self?.askToDelete()
            })])
        }
        return form
    }
    
    private func inputRow(_ id: String, title: String = "", placeholder: String, text: String, type: ItemListSingleLineInputItemType = .regular(capitalization: true, autocorrection: true), maxLength: Int, field: WritableKeyPath<PhnoProductEditState, String>) -> PhnoRow {
        return PhnoRow(id, .input(title: title, text: text, placeholder: placeholder, type: type, maxLength: maxLength), textUpdated: { [weak self] text in
            self?.state.update { $0[keyPath: field] = text }
        })
    }
    
    private func photoRows(strings: PresentationStrings, state: PhnoProductEditState) -> [PhnoRow] {
        let hasPhoto = state.photo != nil || state.pickedPhoto != nil
        var rows: [PhnoRow] = []
        if hasPhoto, let image = state.photoImage {
            rows.append(PhnoRow("photo", .photo(image)))
        }
        rows.append(PhnoRow("pickPhoto", .button(title: hasPhoto ? strings.PhnoProduct_PhotoChange : strings.PhnoProduct_PhotoAdd, kind: .generic), action: { [weak self] in
            self?.pickPhoto()
        }))
        if hasPhoto {
            rows.append(PhnoRow("removePhoto", .button(title: strings.PhnoProduct_PhotoRemove, kind: .destructive), action: { [weak self] in
                self?.photoDisposable.set(nil)
                self?.state.update { state in
                    state.photo = nil
                    state.pickedPhoto = nil
                    state.photoImage = nil
                }
            }))
        }
        return rows
    }
    
    private func pickPhoto() {
        self.viewController?.view.endEditing(true)
        let picker = PhnoPhotoPicker(picked: { [weak self] image in
            self?.photoDisposable.set(nil)
            self?.state.update { state in
                state.photo = nil
                state.pickedPhoto = image
                state.photoImage = phnoScaledImage(image, maxSide: 640.0)
            }
        })
        self.photoPicker = picker
        picker.present(context: self.context)
    }
    
    // MARK: Saving
    
    private func save() {
        let context = self.context
        let state = self.state.current
        let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
        guard !state.isSaving else {
            return
        }
        let title = state.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let currency = state.currency.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let url = state.url.trimmingCharacters(in: .whitespacesAndNewlines)
        let collection = state.collection.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else {
            self.presentAlert(strings.PhnoProduct_TitleMissing)
            return
        }
        guard PhnoMoney.isValidCurrency(currency), let price = PhnoMoney.parse(state.price, currency: currency) else {
            self.presentAlert(strings.PhnoProduct_PriceInvalid)
            return
        }
        guard url.isEmpty || phnoIsWebLink(url) else {
            self.presentAlert(strings.PhnoProduct_LinkInvalid)
            return
        }
        let photo: Signal<PhnogramMediaImage?, PhnoError>
        if let pickedPhoto = state.pickedPhoto {
            photo = phnoUploadImage(context: context, image: pickedPhoto)
            |> map { image -> PhnogramMediaImage? in
                return image
            }
        } else {
            photo = .single(state.photo)
        }
        let productId = self.productId
        self.run(photo
        |> mapToSignal { photo -> Signal<Never, PhnoError> in
            return context.engine.phno.saveProduct(PhnoProductDraft(id: productId, title: title, description: state.description.trimmingCharacters(in: .whitespacesAndNewlines), price: price, currency: currency, url: url.isEmpty ? nil : url, collection: collection.isEmpty ? nil : collection, isHidden: state.isHidden, photo: photo))
            |> ignoreValues
        })
    }
    
    private func askToDelete() {
        guard let productId = self.productId else {
            return
        }
        let context = self.context
        let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
        self.viewController?.present(textAlertController(context: context, title: strings.Common_Delete, text: self.state.current.title, actions: [
            TextAlertAction(type: .genericAction, title: strings.Common_Cancel, action: {}),
            TextAlertAction(type: .destructiveAction, title: strings.Common_Delete, action: { [weak self] in
                self?.run(context.engine.phno.deleteProduct(id: productId))
            })
        ]), in: .window(.root))
    }
    
    /// Closes the form once the server has taken the change; after a refusal everything stays filled in.
    private func run(_ request: Signal<Never, PhnoError>) {
        self.state.update { $0.isSaving = true }
        let context = self.context
        self.saveDisposable.set((request
        |> deliverOnMainQueue).start(error: { [weak self] error in
            self?.state.update { $0.isSaving = false }
            self?.viewController?.present(phnoErrorAlert(context: context, error: error), in: .window(.root))
        }, completed: { [weak self] in
            self?.saved()
            self?.viewController?.dismiss()
        }))
    }
    
    private func presentAlert(_ text: String) {
        self.viewController?.present(phnoTextAlert(context: self.context, text: text), in: .window(.root))
    }
}
