import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import ItemListUI
import PresentationDataUtils
import AccountContext
import LocalizedPeerData

/// The shop of a person or a bot as its customers see it. With `productId` that product is on top.
public func phnoShopController(context: AccountContext, sellerId: EnginePeer.Id, productId: Int64? = nil) -> ViewController {
    return PhnoShopScreens(context: context, sellerId: sellerId).shopController(productId: productId)
}

struct PhnoShopState: Equatable {
    var seller: EnginePeer?
    var catalog: PhnoCatalog?
    var error: PhnoError?
    var cart: PhnoCart
    var thumbnails: [EngineMedia.Id: UIImage] = [:]
    var note = ""
    var isSending = false
}

/// The storefront, a product and the cart share one state, so a change in one shows in the others.
private final class PhnoShopScreens {
    private let context: AccountContext
    private let sellerId: EnginePeer.Id
    private let state: PhnoFormState<PhnoShopState>
    private let disposables = DisposableSet()
    private let sendDisposable = MetaDisposable()
    private lazy var thumbnails = PhnoThumbnails(context: self.context, loaded: { [weak self] id, image in
        self?.state.update { $0.thumbnails[id] = image }
    })
    
    init(context: AccountContext, sellerId: EnginePeer.Id) {
        self.context = context
        self.sellerId = sellerId
        self.state = PhnoFormState(PhnoShopState(cart: PhnoCart.load(context: context, sellerId: sellerId)))
        
        self.disposables.add((context.engine.data.get(PhnogramEngine.EngineData.Item.Peer.Peer(id: sellerId))
        |> deliverOnMainQueue).start(next: { [weak self] seller in
            self?.state.update { $0.seller = seller }
        }))
        self.disposables.add((context.engine.phno.catalog(sellerId: sellerId)
        |> deliverOnMainQueue).start(next: { [weak self] catalog in
            guard let self else {
                return
            }
            if self.apply(catalog: catalog) {
                self.context.sharedContext.presentGlobalController(phnoErrorAlert(context: self.context, error: PhnoError(code: "PRICE_CHANGED")), nil)
            }
        }, error: { [weak self] error in
            self?.state.update { $0.error = error }
        }))
    }
    
    deinit {
        self.disposables.dispose()
        self.sendDisposable.dispose()
    }
    
    private var isOwn: Bool {
        return self.sellerId == self.context.account.peerId
    }
    
    /// True if a price in the cart changed or a product left it.
    private func apply(catalog: PhnoCatalog) -> Bool {
        var isChanged = false
        self.updateCart { cart in
            isChanged = cart.refresh(products: catalog.products)
        }
        self.state.update { state in
            state.catalog = catalog
            state.error = nil
        }
        return isChanged
    }
    
    private func updateCart(_ change: (inout PhnoCart) -> Void) {
        // A card in a chat may have added something since this screen opened.
        var cart = PhnoCart.load(context: self.context, sellerId: self.sellerId)
        change(&cart)
        cart.save(context: self.context, sellerId: self.sellerId)
        self.state.update { $0.cart = cart }
    }
    
    private func setQuantity(_ quantity: Int32, productId: Int64) {
        guard let product = self.state.current.catalog?.products.first(where: { $0.id == productId }) else {
            return
        }
        self.updateCart { $0.setQuantity(quantity, product: product) }
    }
    
    private func push(_ controller: ViewController) {
        self.pushController?(controller)
    }
    
    private var pushController: ((ViewController) -> Void)?
    
    // MARK: Storefront
    
    func shopController(productId: Int64?) -> ViewController {
        let controller = phnoFormController(context: self.context, state: self.state.signal, disposable: EmptyDisposable, form: { presentationData, state in
            return self.shopForm(presentationData: presentationData, state: state, productId: productId)
        })
        self.pushController = { [weak controller] next in
            controller?.push(next)
        }
        return controller
    }
    
    private func shopForm(presentationData: PresentationData, state: PhnoShopState, productId: Int64?) -> PhnoForm {
        let strings = presentationData.strings
        let name = state.seller?.displayTitle(strings: strings, displayOrder: presentationData.nameDisplayOrder) ?? ""
        var form = PhnoForm(title: name.isEmpty ? strings.PhnoShop_Open : strings.PhnoShop_Title(name).string)
        guard let catalog = state.catalog else {
            form.isLoading = state.error == nil
            form.emptyText = state.error.flatMap { phnoErrorText($0, strings: strings) }
            return form
        }
        if !state.cart.lines.isEmpty {
            let summary = state.cart.totalText.flatMap { strings.PhnoCart_Summary("\(state.cart.itemCount)", $0).string } ?? strings.PhnoCart_MixedCurrencies
            form.sections.append([PhnoRow("cart", .disclosure(title: strings.PhnoCart_Title, label: summary, isDetail: false, icon: nil), action: { [weak self] in
                self?.openCart()
            })])
        }
        if catalog.products.isEmpty {
            form.sections.append([PhnoRow("empty", .note(strings.PhnoShop_Empty))])
        } else if self.isOwn {
            form.sections.append([PhnoRow("own", .note(strings.PhnoShop_OwnHint))])
        }
        if let product = catalog.products.first(where: { $0.id == productId }) {
            form.sections.append([self.productRow(product, state: state, strings: strings, prefix: "top")])
        }
        for (collection, products) in phnoProductsByCollection(catalog.products) {
            form.sections.append([PhnoRow("collection-\(collection)", .header((collection.isEmpty ? strings.PhnoShop_Other : collection).uppercased()))] + products.map { product in
                return self.productRow(product, state: state, strings: strings, prefix: "product")
            })
        }
        if !catalog.paymentMethods.isEmpty {
            form.sections.append([PhnoRow("payWith", .header(strings.PhnoShop_PayWith.uppercased())), PhnoRow("methods", .text(catalog.paymentMethods.joined(separator: "\n")))])
        }
        if !self.isOwn {
            form.sections.append([PhnoRow("report", .button(title: strings.PhnoShop_Report, kind: .destructive), action: { [weak self] in
                self?.report()
            })])
        }
        return form
    }
    
    private func productRow(_ product: PhnoProduct, state: PhnoShopState, strings: PresentationStrings, prefix: String) -> PhnoRow {
        var label = product.priceText
        if let quantity = state.cart.lines[product.id]?.quantity {
            label = "\(quantity) × " + label
        }
        if product.isHidden {
            label += " · " + strings.PhnoProduct_Hidden
        }
        let id = product.id
        return PhnoRow("\(prefix)-\(id)", .disclosure(title: product.title, label: label, isDetail: true, icon: product.photo.flatMap { state.thumbnails[$0.imageId] }), action: { [weak self] in
            self?.openProduct(id: id)
        }, appeared: { [weak self] in
            self?.thumbnails.load(product.photo)
        })
    }
    
    private func report() {
        let context = self.context
        context.sharedContext.makeContentReportScreen(context: context, subject: .shop(self.sellerId), forceDark: false, present: { [weak self] controller in
            self?.push(controller)
        }, completion: {}, requestSelectMessages: nil)
    }
    
    // MARK: Product
    
    private func openProduct(id: Int64) {
        guard let product = self.state.current.catalog?.products.first(where: { $0.id == id }) else {
            return
        }
        let photo = PhnoFormState<UIImage?>(nil)
        let photoDisposable = MetaDisposable()
        if let image = product.photo {
            photoDisposable.set((phnoPhotoImage(context: self.context, photo: image)
            |> deliverOnMainQueue).start(next: { image in
                photo.update { $0 = image }
            }))
        }
        // An empty field is not a decision to remove the product yet.
        let quantityText = PhnoFormState<String?>(nil)
        self.push(phnoFormController(context: self.context, state: combineLatest(self.state.signal, photo.signal, quantityText.signal), disposable: photoDisposable, form: { presentationData, state in
            let (shop, image, quantity) = state
            return self.productForm(id: id, strings: presentationData.strings, state: shop, photo: image, quantityText: quantity, updateQuantityText: { text in
                quantityText.update { $0 = text }
            })
        }))
    }
    
    private func productForm(id: Int64, strings: PresentationStrings, state: PhnoShopState, photo: UIImage?, quantityText: String?, updateQuantityText: @escaping (String?) -> Void) -> PhnoForm {
        guard let product = state.catalog?.products.first(where: { $0.id == id }) else {
            return PhnoForm(title: strings.PhnoProduct_Send, emptyText: strings.PhnoProduct_Unavailable)
        }
        var form = PhnoForm(title: product.title)
        if let photo {
            form.sections.append([PhnoRow("photo", .photo(photo))])
        }
        var about = [PhnoRow("title", .text(product.title)), PhnoRow("price", .value(title: strings.PhnoProduct_Price, label: product.priceText))]
        if !product.description.isEmpty {
            about.append(PhnoRow("description", .text(product.description)))
        }
        if let url = product.url, !url.isEmpty {
            about.append(PhnoRow("link", .button(title: strings.PhnoProduct_Link, kind: .generic), action: { [weak self] in
                guard let self else {
                    return
                }
                phnoOpenLink(context: self.context, url: url)
            }))
        }
        form.sections.append(about)
        guard !self.isOwn else {
            return form
        }
        if let quantity = state.cart.lines[id]?.quantity {
            form.sections.append([
                PhnoRow("quantity", .input(title: strings.PhnoCart_Quantity, text: quantityText ?? "\(quantity)", placeholder: "\(quantity)", type: .number, maxLength: 3), textUpdated: { [weak self] text in
                    updateQuantityText(text)
                    if let quantity = Int32(text), quantity > 0 {
                        self?.setQuantity(quantity, productId: id)
                    }
                }),
                PhnoRow("remove", .button(title: strings.PhnoCart_Remove, kind: .destructive), action: { [weak self] in
                    updateQuantityText(nil)
                    self?.setQuantity(0, productId: id)
                })
            ])
        } else {
            form.sections.append([PhnoRow("add", .button(title: strings.PhnoCart_Add, kind: .generic), action: { [weak self] in
                self?.setQuantity(1, productId: id)
            })])
        }
        return form
    }
    
    // MARK: Cart
    
    private func openCart() {
        self.push(phnoFormController(context: self.context, state: self.state.signal, disposable: EmptyDisposable, form: { presentationData, state in
            return self.cartForm(strings: presentationData.strings, state: state)
        }))
    }
    
    private func cartForm(strings: PresentationStrings, state: PhnoShopState) -> PhnoForm {
        var form = PhnoForm(title: strings.PhnoCart_Title)
        guard let catalog = state.catalog, !state.cart.lines.isEmpty else {
            form.emptyText = strings.PhnoCart_Empty
            return form
        }
        var rows: [PhnoRow] = []
        for product in catalog.products {
            guard let line = state.cart.lines[product.id] else {
                continue
            }
            let id = product.id
            rows.append(PhnoRow("line-\(id)", .disclosure(title: "\(line.quantity) × \(product.title)", label: PhnoMoney.text(line.price * Int64(line.quantity), currency: line.currency), isDetail: false, icon: nil), action: { [weak self] in
                self?.openProduct(id: id)
            }))
        }
        if let total = state.cart.totalText {
            rows.append(PhnoRow("total", .value(title: strings.PhnoCart_Total, label: total)))
        } else {
            rows.append(PhnoRow("mixed", .note(strings.PhnoCart_MixedCurrencies)))
        }
        form.sections.append(rows)
        form.sections.append([PhnoRow("note", .multilineInput(text: state.note, placeholder: strings.PhnoOrder_Note, maxLength: 512), textUpdated: { [weak self] text in
            self?.state.update { $0.note = text }
        })])
        let canSend = state.cart.totalText != nil && !state.isSending
        form.sections.append([PhnoRow("send", .button(title: strings.PhnoOrder_Send, kind: canSend ? .generic : .disabled), action: { [weak self] in
            self?.sendOrder()
        })])
        return form
    }
    
    /// An order has no prices of its own, so the shop is read once more: nobody orders at a price they have not seen.
    private func sendOrder() {
        let state = self.state.current
        guard !state.isSending, state.cart.totalText != nil else {
            return
        }
        let context = self.context
        guard state.cart.lines.count <= PhnoCart.maxProducts else {
            context.sharedContext.presentGlobalController(phnoErrorAlert(context: context, error: PhnoError(code: "ORDER_INVALID")), nil)
            return
        }
        self.state.update { $0.isSending = true }
        let sellerId = self.sellerId
        let isUnchanged = context.engine.phno.catalog(sellerId: sellerId)
        |> deliverOnMainQueue
        |> mapToSignal { [weak self] catalog -> Signal<PhnoCart, PhnoError> in
            guard let self, !self.apply(catalog: catalog) else {
                return .fail(PhnoError(code: "PRICE_CHANGED"))
            }
            return .single(self.state.current.cart)
        }
        self.sendDisposable.set((isUnchanged
        |> mapToSignal { cart -> Signal<Never, PhnoError> in
            let items = cart.lines.map { (productId: $0.key, quantity: $0.value.quantity) }
            return context.engine.phno.sendOrder(sellerId: sellerId, items: items, note: state.note.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        |> deliverOnMainQueue).start(error: { [weak self] error in
            self?.state.update { $0.isSending = false }
            context.sharedContext.presentGlobalController(phnoErrorAlert(context: context, error: error), nil)
        }, completed: { [weak self] in
            self?.didSendOrder()
        }))
    }
    
    private func didSendOrder() {
        self.updateCart { $0 = PhnoCart() }
        self.state.update { state in
            state.isSending = false
            state.note = ""
        }
        // The order is a message in the chat with the seller.
        if let seller = self.state.current.seller, let navigationController = self.context.sharedContext.mainWindow?.viewController as? NavigationController {
            self.context.sharedContext.navigateToChatController(NavigateToChatControllerParams(navigationController: navigationController, context: self.context, chatLocation: .peer(seller)))
        }
    }
}

/// In the order of the shop; products without a collection keep their place under an empty name.
func phnoProductsByCollection(_ products: [PhnoProduct]) -> [(collection: String, products: [PhnoProduct])] {
    var result: [(collection: String, products: [PhnoProduct])] = []
    for product in products {
        let collection = product.collection ?? ""
        if let index = result.firstIndex(where: { $0.collection == collection }) {
            result[index].products.append(product)
        } else {
            result.append((collection, [product]))
        }
    }
    return result
}

/// Loads the small photo of a product once, when its row comes into view. For the main queue only.
final class PhnoThumbnails {
    private let context: AccountContext
    private let loaded: (EngineMedia.Id, UIImage) -> Void
    private var requests: [EngineMedia.Id: Disposable] = [:]
    
    init(context: AccountContext, loaded: @escaping (EngineMedia.Id, UIImage) -> Void) {
        self.context = context
        self.loaded = loaded
    }
    
    deinit {
        for request in self.requests.values {
            request.dispose()
        }
    }
    
    func load(_ photo: PhnogramMediaImage?) {
        guard let photo, self.requests[photo.imageId] == nil else {
            return
        }
        let request = MetaDisposable()
        self.requests[photo.imageId] = request
        request.set((phnoThumbnailImage(context: self.context, photo: photo)
        |> deliverOnMainQueue).start(next: { [weak self] image in
            if let image {
                self?.loaded(photo.imageId, image)
            }
        }))
    }
    
    /// After the shop was read again: the rows in view may show new photos without coming into view again.
    func loadNew(in products: [PhnoProduct], before: [PhnoProduct]) {
        let known = Set(before.compactMap { $0.photo?.imageId })
        for photo in products.compactMap({ $0.photo }) where !known.contains(photo.imageId) {
            self.load(photo)
        }
    }
}
