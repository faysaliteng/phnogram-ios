import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import ItemListUI
import PresentationDataUtils
import AccountContext

/// Picks one of the current user's products and sends it to the chat as a card.
public func phnoSendProductController(context: AccountContext, peerId: EnginePeer.Id) -> ViewController {
    return PhnoSendProductScreen(context: context, peerId: peerId).controller()
}

private struct PhnoSendProductState: Equatable {
    var products: [PhnoProduct]?
    var error: PhnoError?
    var thumbnails: [EngineMedia.Id: UIImage] = [:]
    var isSending = false
}

private final class PhnoSendProductScreen {
    private let context: AccountContext
    private let peerId: EnginePeer.Id
    private let state = PhnoFormState(PhnoSendProductState())
    private let loadDisposable = MetaDisposable()
    private let sendDisposable = MetaDisposable()
    private lazy var thumbnails = PhnoThumbnails(context: self.context, loaded: { [weak self] id, image in
        self?.state.update { $0.thumbnails[id] = image }
    })
    private weak var viewController: ViewController?
    
    init(context: AccountContext, peerId: EnginePeer.Id) {
        self.context = context
        self.peerId = peerId
        self.loadDisposable.set((context.engine.phno.catalog(sellerId: context.account.peerId)
        |> deliverOnMainQueue).start(next: { [weak self] catalog in
            self?.state.update { $0.products = catalog.products }
        }, error: { [weak self] error in
            self?.state.update { $0.error = error }
        }))
    }
    
    deinit {
        self.loadDisposable.dispose()
        self.sendDisposable.dispose()
    }
    
    func controller() -> ViewController {
        let controller = phnoFormController(context: self.context, state: self.state.signal, disposable: EmptyDisposable, form: { presentationData, state in
            return self.form(strings: presentationData.strings, state: state)
        })
        self.viewController = controller
        return controller
    }
    
    private func form(strings: PresentationStrings, state: PhnoSendProductState) -> PhnoForm {
        var form = PhnoForm(title: strings.PhnoProduct_Send)
        guard let products = state.products else {
            form.isLoading = state.error == nil
            form.emptyText = state.error.flatMap { phnoErrorText($0, strings: strings) }
            return form
        }
        guard !products.isEmpty else {
            form.emptyText = strings.PhnoProduct_None
            return form
        }
        form.sections = [products.map { product in
            let id = product.id
            return PhnoRow("product-\(id)", .disclosure(title: product.title, label: product.priceText, isDetail: true, icon: product.photo.flatMap { state.thumbnails[$0.imageId] }), action: { [weak self] in
                self?.send(productId: id)
            }, appeared: { [weak self] in
                self?.thumbnails.load(product.photo)
            })
        }]
        return form
    }
    
    private func send(productId: Int64) {
        guard !self.state.current.isSending else {
            return
        }
        self.state.update { $0.isSending = true }
        let context = self.context
        self.sendDisposable.set((context.engine.phno.sendProduct(id: productId, peerId: self.peerId)
        |> deliverOnMainQueue).start(error: { [weak self] error in
            self?.state.update { $0.isSending = false }
            self?.viewController?.present(phnoErrorAlert(context: context, error: error), in: .window(.root))
        }, completed: { [weak self] in
            self?.viewController?.dismiss()
        }))
    }
}
