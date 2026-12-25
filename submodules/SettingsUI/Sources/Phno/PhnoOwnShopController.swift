import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import ItemListUI
import PresentationDataUtils
import AccountContext

/// Settings → Shop: the current user's own products and payment methods. Any account can sell.
public func phnoOwnShopController(context: AccountContext) -> ViewController {
    return PhnoOwnShopScreen(context: context).controller()
}

private let maxPaymentMethods = 10
let phnoMaxPaymentMethodLength = 256

private struct PhnoOwnShopState: Equatable {
    var catalog: PhnoCatalog?
    var error: PhnoError?
    var thumbnails: [EngineMedia.Id: UIImage] = [:]
    var methods = ""
    var savedMethods = ""
    var isSavingMethods = false
    /// Nil while the server has not said.
    var hasAutoLabels: Bool?
}

private final class PhnoOwnShopScreen {
    private let context: AccountContext
    private let state = PhnoFormState(PhnoOwnShopState())
    private let loadDisposable = MetaDisposable()
    private let methodsDisposable = MetaDisposable()
    private let labelsDisposable = MetaDisposable()
    private weak var viewController: ViewController?
    private lazy var thumbnails = PhnoThumbnails(context: self.context, loaded: { [weak self] id, image in
        self?.state.update { $0.thumbnails[id] = image }
    })
    
    init(context: AccountContext) {
        self.context = context
        self.load()
        if phnoApiLayer(context: context) >= PhnoApiLayer.autoLabels {
            self.labelsDisposable.set((context.engine.phno.businessAutoLabels()
            |> deliverOnMainQueue).start(next: { [weak self] isOn in
                self?.state.update { $0.hasAutoLabels = isOn }
            }))
        }
    }
    
    deinit {
        self.loadDisposable.dispose()
        self.methodsDisposable.dispose()
        self.labelsDisposable.dispose()
    }
    
    func controller() -> ViewController {
        let controller = phnoFormController(context: self.context, state: self.state.signal, disposable: EmptyDisposable, form: { presentationData, state in
            return self.form(strings: presentationData.strings, state: state)
        })
        self.viewController = controller
        return controller
    }
    
    private func load() {
        let context = self.context
        self.loadDisposable.set((context.engine.phno.catalog(sellerId: context.account.peerId)
        |> deliverOnMainQueue).start(next: { [weak self] catalog in
            guard let self else {
                return
            }
            let before = self.state.current.catalog?.products
            self.state.update { state in
                let methods = catalog.paymentMethods.joined(separator: "\n")
                // The shop is read again after each saved product; what is being typed here stays.
                if state.methods == state.savedMethods {
                    state.methods = methods
                }
                state.savedMethods = methods
                state.catalog = catalog
                state.error = nil
            }
            if let before {
                self.thumbnails.loadNew(in: catalog.products, before: before)
            }
        }, error: { [weak self] error in
            self?.state.update { $0.error = error }
        }))
    }
    
    private func form(strings: PresentationStrings, state: PhnoOwnShopState) -> PhnoForm {
        var form = PhnoForm(title: strings.PhnoShop_Open)
        guard let catalog = state.catalog else {
            form.isLoading = state.error == nil
            form.emptyText = state.error.flatMap { phnoErrorText($0, strings: strings) }
            return form
        }
        form.sections.append(self.productRows(catalog, state: state, strings: strings))
        
        let canSaveMethods = state.methods != state.savedMethods && !state.isSavingMethods
        form.sections.append([
            PhnoRow("methodsHeader", .header(strings.PhnoShop_Methods.uppercased())),
            PhnoRow("methods", .multilineInput(text: state.methods, placeholder: strings.PhnoShop_MethodsLabel, maxLength: maxPaymentMethods * phnoMaxPaymentMethodLength), textUpdated: { [weak self] text in
                self?.state.update { $0.methods = text }
            }),
            PhnoRow("saveMethods", .button(title: strings.Common_Save, kind: canSaveMethods ? .generic : .disabled), action: { [weak self] in
                self?.saveMethods()
            }),
            PhnoRow("methodsHint", .note(strings.PhnoShop_MethodsHint))
        ])
        if let hasAutoLabels = state.hasAutoLabels {
            form.sections.append([
                PhnoRow("labelsHeader", .header(strings.PhnoShop_AutoLabels.uppercased())),
                PhnoRow("labels", .toggle(title: strings.PhnoShop_AutoLabelsToggle, value: hasAutoLabels), valueUpdated: { [weak self] value in
                    self?.setAutoLabels(value)
                }),
                PhnoRow("labelsHint", .note(strings.PhnoShop_AutoLabelsHint))
            ])
        }
        return form
    }
    
    private func productRows(_ catalog: PhnoCatalog, state: PhnoOwnShopState, strings: PresentationStrings) -> [PhnoRow] {
        var rows = [PhnoRow("productsHeader", .header(strings.PhnoShop_Catalog.uppercased()))]
        for product in catalog.products {
            var label = [product.priceText]
            if let collection = product.collection, !collection.isEmpty {
                label.append(collection)
            }
            if product.isHidden {
                label.append(strings.PhnoProduct_Hidden)
            }
            let id = product.id
            rows.append(PhnoRow("product-\(id)", .disclosure(title: product.title, label: label.joined(separator: " · "), isDetail: true, icon: product.photo.flatMap { state.thumbnails[$0.imageId] }), action: { [weak self] in
                self?.openEditor(productId: id)
            }, appeared: { [weak self] in
                self?.thumbnails.load(product.photo)
            }))
        }
        rows.append(PhnoRow("add", .button(title: strings.PhnoProduct_New, kind: .generic), action: { [weak self] in
            self?.openEditor(productId: nil)
        }))
        if !catalog.products.isEmpty {
            rows.append(PhnoRow("preview", .button(title: strings.PhnoShop_Preview, kind: .generic), action: { [weak self] in
                guard let self else {
                    return
                }
                self.viewController?.push(phnoShopController(context: self.context, sellerId: self.context.account.peerId))
            }))
        }
        rows.append(PhnoRow("productsHint", .note(strings.PhnoShop_CatalogHint)))
        return rows
    }
    
    private func openEditor(productId: Int64?) {
        guard let catalog = self.state.current.catalog else {
            return
        }
        let product = catalog.products.first(where: { $0.id == productId })
        self.viewController?.push(phnoProductEditController(context: self.context, product: product, defaultCurrency: catalog.products.first?.currency ?? "USD", saved: { [weak self] in
            self?.load()
        }))
    }
    
    private func saveMethods() {
        let context = self.context
        let methods = self.state.current.methods.components(separatedBy: .newlines).map({ $0.trimmingCharacters(in: .whitespaces) }).filter({ !$0.isEmpty })
        guard methods.count <= maxPaymentMethods else {
            let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
            context.sharedContext.presentGlobalController(phnoTextAlert(context: context, text: strings.PhnoShop_MethodsTooMany("\(maxPaymentMethods)").string), nil)
            return
        }
        guard methods.allSatisfy({ $0.unicodeScalars.count <= phnoMaxPaymentMethodLength }) else {
            context.sharedContext.presentGlobalController(phnoErrorAlert(context: context, error: PhnoError(code: "PAYMENT_METHODS_INVALID")), nil)
            return
        }
        self.state.update { $0.isSavingMethods = true }
        self.methodsDisposable.set((context.engine.phno.setPaymentMethods(methods)
        |> deliverOnMainQueue).start(error: { [weak self] error in
            self?.state.update { $0.isSavingMethods = false }
            context.sharedContext.presentGlobalController(phnoErrorAlert(context: context, error: error), nil)
        }, completed: { [weak self] in
            self?.state.update { state in
                state.isSavingMethods = false
                state.methods = methods.joined(separator: "\n")
                state.savedMethods = state.methods
            }
        }))
    }
    
    private func setAutoLabels(_ isOn: Bool) {
        let context = self.context
        self.state.update { $0.hasAutoLabels = isOn }
        self.labelsDisposable.set((context.engine.phno.setBusinessAutoLabels(isOn)
        |> deliverOnMainQueue).start(error: { [weak self] error in
            self?.state.update { $0.hasAutoLabels = !isOn }
            context.sharedContext.presentGlobalController(phnoErrorAlert(context: context, error: error), nil)
        }))
    }
}
