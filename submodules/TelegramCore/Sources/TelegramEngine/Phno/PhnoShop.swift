import Foundation
import Postbox
import SwiftSignalKit
import MtProtoKit
internal import TelegramApi

/// `phno_api_layer` of the app configuration from which the server has a feature.
public enum PhnoApiLayer {
    public static let pinDuration: Double = 2
    public static let keptMessages: Double = 4
    /// The first server that lets a new device prove its owner by email.
    public static let chatLock: Double = 6
    public static let shop: Double = 4
    public static let events: Double = 5
    public static let autoLabels: Double = 7
    public static let splitPayments: Double = 9
    public static let loginCode: Double = 11
    public static let stickers: Double = 11
    public static let messageRequests: Double = 12
    /// The waiting room of group calls and call links.
    public static let callWaitingRoom: Double = 13
    /// Offer campaigns and the quick buttons of a business.
    public static let business: Double = 15
    public static let adminHiding: Double = 16
}

public struct PhnoProduct: Equatable {
    public let id: Int64
    public let sellerId: EnginePeer.Id
    public let title: String
    public let description: String
    public let price: Int64
    public let currency: String
    public let url: String?
    public let collection: String?
    public let isHidden: Bool
    public let photo: PhnogramMediaImage?
    
    init(apiProduct: Api.phno.Product) {
        switch apiProduct {
        case let .product(data):
            self.id = data.id
            self.sellerId = phnoUserId(data.seller)
            self.title = data.title
            self.description = data.description
            self.price = data.price
            self.currency = data.currency
            self.url = data.url
            self.collection = data.collection
            self.isHidden = (data.flags & (1 << 2)) != 0
            self.photo = data.photo.flatMap { phnogramMediaImageFromApiPhoto($0) }
        }
    }
    
    public var priceText: String {
        return PhnoMoney.text(self.price, currency: self.currency)
    }
}

public struct PhnoCatalog: Equatable {
    public let products: [PhnoProduct]
    public let paymentMethods: [String]
}

/// What the seller fills in; `id` is nil for a new product.
public struct PhnoProductDraft {
    public let id: Int64?
    public let title: String
    public let description: String
    public let price: Int64
    public let currency: String
    public let url: String?
    public let collection: String?
    public let isHidden: Bool
    public let photo: PhnogramMediaImage?
    
    public init(id: Int64?, title: String, description: String, price: Int64, currency: String, url: String?, collection: String?, isHidden: Bool, photo: PhnogramMediaImage?) {
        self.id = id
        self.title = title
        self.description = description
        self.price = price
        self.currency = currency
        self.url = url
        self.collection = collection
        self.isHidden = isHidden
        self.photo = photo
    }
}

public struct PhnoOrder: Equatable {
    public struct Item: Equatable {
        public let productId: Int64
        public let title: String
        public let quantity: Int32
        public let price: Int64
    }
    
    public enum Status: Int32 {
        case placed = 0
        case accepted = 1
        case shipped = 2
        case done = 3
        case cancelled = 4
        
        /// The seller moves an order one step at a time.
        public var next: Status? {
            switch self {
            case .placed:
                return .accepted
            case .accepted:
                return .shipped
            case .shipped:
                return .done
            case .done, .cancelled:
                return nil
            }
        }
    }
    
    public let id: Int64
    public let buyerId: EnginePeer.Id
    public let sellerId: EnginePeer.Id
    public let items: [Item]
    public let total: Int64
    public let currency: String
    public let status: Status
    public let note: String
    
    init(apiOrder: Api.phno.Order) {
        switch apiOrder {
        case let .order(data):
            self.id = data.id
            self.buyerId = phnoUserId(data.buyer)
            self.sellerId = phnoUserId(data.seller)
            self.items = data.items.map { item in
                switch item {
                case let .orderItem(data):
                    return Item(productId: data.productId, title: data.title, quantity: data.quantity, price: data.price)
                }
            }
            self.total = data.total
            self.currency = data.currency
            self.status = Status(rawValue: data.status) ?? .done
            self.note = data.note
        }
    }
    
    /// The short number the server prints on the card.
    public var number: String {
        return "\(self.id % 1_000_000)"
    }
}

public struct PhnoPaymentRequest: Equatable {
    public enum Status: Int32 {
        case open = 0
        case declined = 1
        case cancelled = 2
        case paid = 3
    }
    
    public enum Action: Int32 {
        case decline = 1
        case cancel = 2
        case remind = 3
        case markPaid = 4
    }
    
    public let id: Int64
    public let fromId: EnginePeer.Id
    public let toId: EnginePeer.Id
    public let amount: Int64
    public let currency: String
    public let link: String
    public let note: String
    public let status: Status
    
    init(apiRequest: Api.phno.PaymentRequest) {
        switch apiRequest {
        case let .paymentRequest(data):
            self.id = data.id
            self.fromId = phnoUserId(data.fromId)
            self.toId = phnoUserId(data.toId)
            self.amount = data.amount
            self.currency = data.currency
            self.link = data.link
            self.note = data.note
            self.status = Status(rawValue: data.status) ?? .cancelled
        }
    }
}

public struct PhnoSplitPayment: Equatable {
    public struct Share: Equatable {
        public let userId: EnginePeer.Id
        public let amount: Int64
        public let isPaid: Bool
    }
    
    public let id: Int64
    /// Nil when a hidden admin asked.
    public let fromId: EnginePeer.Id?
    public let currency: String
    public let link: String
    public let note: String
    public let shares: [Share]
    public let isCancelled: Bool
    
    init(apiSplit: Api.phno.SplitPayment) {
        switch apiSplit {
        case let .splitPayment(data):
            self.id = data.id
            self.fromId = data.fromId == 0 ? nil : phnoUserId(data.fromId)
            self.currency = data.currency
            self.link = data.link
            self.note = data.note
            self.shares = data.shares.map { share in
                switch share {
                case let .splitShare(data):
                    return Share(userId: phnoUserId(data.userId), amount: data.amount, isPaid: (data.flags & (1 << 0)) != 0)
                }
            }
            self.isCancelled = (data.flags & (1 << 0)) != 0
        }
    }
    
    public var total: Int64 {
        return self.shares.reduce(0, { $0 + $1.amount })
    }
    
    public var paidCount: Int {
        return self.shares.filter({ $0.isPaid }).count
    }
}

public extension PhnogramEngine.Phno {
    func catalog(sellerId: EnginePeer.Id) -> Signal<PhnoCatalog, PhnoError> {
        let account = self.account
        return self.inputUser(sellerId)
        |> mapToSignal { inputUser -> Signal<PhnoCatalog, PhnoError> in
            return self.storeCatalog(self.request(Api.functions.phno.getCatalog(seller: inputUser)))
        }
        |> beforeNext { catalog in
            for product in catalog.products {
                phnoCardAnswers.set(account: account, card: PhnoCard(kind: .product, id: product.id), state: .product(product))
            }
        }
    }
    
    /// One product with its seller, whom a card in a channel does not name. Hidden and deleted products are PRODUCT_ID_INVALID.
    func product(id: Int64) -> Signal<PhnoProduct, PhnoError> {
        return self.storeCatalog(self.request(Api.functions.phno.getProduct(id: id)))
        |> mapToSignal { catalog -> Signal<PhnoProduct, PhnoError> in
            guard let product = catalog.products.first else {
                return .fail(PhnoError(code: "PRODUCT_ID_INVALID"))
            }
            return .single(product)
        }
    }
    
    private func storeCatalog(_ request: Signal<Api.phno.Catalog, PhnoError>) -> Signal<PhnoCatalog, PhnoError> {
        let account = self.account
        return request
        |> mapToSignal { result -> Signal<PhnoCatalog, PhnoError> in
            switch result {
            case let .catalog(data):
                let catalog = PhnoCatalog(products: data.products.map(PhnoProduct.init(apiProduct:)), paymentMethods: data.paymentMethods)
                return account.postbox.transaction { transaction -> PhnoCatalog in
                    updatePeers(transaction: transaction, accountPeerId: account.peerId, peers: AccumulatedPeers(users: data.users))
                    return catalog
                }
                |> castError(PhnoError.self)
            }
        }
    }
    
    /// The photo of the draft must be one the server knows: a product's own, or one from `uploadPhoto`.
    func saveProduct(_ draft: PhnoProductDraft) -> Signal<PhnoProduct, PhnoError> {
        var flags: Int32 = 0
        if draft.id != nil {
            flags |= 1 << 0
        }
        if draft.url != nil {
            flags |= 1 << 1
        }
        if draft.collection != nil {
            flags |= 1 << 2
        }
        if draft.isHidden {
            flags |= 1 << 3
        }
        let inputPhoto = draft.photo.flatMap(phnoInputPhoto)
        if inputPhoto != nil {
            flags |= 1 << 4
        }
        return self.request(Api.functions.phno.saveProduct(flags: flags, id: draft.id, title: draft.title, description: draft.description, price: draft.price, currency: draft.currency, url: draft.url, collection: draft.collection, photo: inputPhoto))
        |> map { result -> PhnoProduct in
            return PhnoProduct(apiProduct: result)
        }
    }
    
    func uploadPhoto(jpegData: Data, dimensions: PixelDimensions) -> Signal<PhnogramMediaImage, PhnoError> {
        return standaloneUploadedImage(postbox: self.account.postbox, network: self.account.network, peerId: self.account.peerId, text: "", source: .data(jpegData), dimensions: dimensions)
        |> mapError { _ -> PhnoError in
            return .generic
        }
        |> mapToSignal { event -> Signal<PhnogramMediaImage, PhnoError> in
            guard case let .result(.media(reference)) = event else {
                return .complete()
            }
            guard let image = reference.media as? PhnogramMediaImage else {
                return .fail(.generic)
            }
            return .single(image)
        }
    }
    
    func deleteProduct(id: Int64) -> Signal<Never, PhnoError> {
        let account = self.account
        return self.request(Api.functions.phno.deleteProduct(id: id))
        |> ignoreValues
        |> afterCompleted {
            phnoCardAnswers.set(account: account, card: PhnoCard(kind: .product, id: id), state: .unavailable)
        }
    }
    
    func setPaymentMethods(_ methods: [String]) -> Signal<Never, PhnoError> {
        return self.request(Api.functions.phno.setPaymentMethods(methods: methods))
        |> ignoreValues
    }
    
    /// Whether customers' chats get labels by themselves. Off when the server does not say.
    func businessAutoLabels() -> Signal<Bool, NoError> {
        return self.request(Api.functions.phno.getBusinessAutoLabels())
        |> map { result -> Bool in
            if case .boolTrue = result {
                return true
            }
            return false
        }
        |> `catch` { _ -> Signal<Bool, NoError> in
            return .single(false)
        }
    }
    
    func setBusinessAutoLabels(_ isOn: Bool) -> Signal<Never, PhnoError> {
        return self.request(Api.functions.phno.setBusinessAutoLabels(enabled: isOn ? .boolTrue : .boolFalse))
        |> ignoreValues
    }
    
    func sendProduct(id: Int64, peerId: EnginePeer.Id) -> Signal<Never, PhnoError> {
        return self.inputPeer(peerId)
        |> mapToSignal { inputPeer -> Signal<Never, PhnoError> in
            return self.requestUpdates(Api.functions.phno.sendProduct(peer: inputPeer, productId: id, randomId: PhnogramEngine.Phno.newRandomId()))
        }
    }
    
    func sendOrder(sellerId: EnginePeer.Id, items: [(productId: Int64, quantity: Int32)], note: String) -> Signal<Never, PhnoError> {
        return self.inputUser(sellerId)
        |> mapToSignal { inputUser -> Signal<Never, PhnoError> in
            return self.requestUpdates(Api.functions.phno.sendOrder(seller: inputUser, productIds: items.map { $0.productId }, quantities: items.map { $0.quantity }, note: note, randomId: PhnogramEngine.Phno.newRandomId()))
        }
    }
    
    func order(id: Int64) -> Signal<PhnoOrder, PhnoError> {
        return self.request(Api.functions.phno.getOrder(id: id))
        |> map { result -> PhnoOrder in
            return PhnoOrder(apiOrder: result)
        }
    }
    
    func setOrderStatus(id: Int64, status: PhnoOrder.Status) -> Signal<Never, PhnoError> {
        return self.requestUpdates(Api.functions.phno.setOrderStatus(id: id, status: status.rawValue, randomId: PhnogramEngine.Phno.newRandomId()))
    }
    
    func paymentRequest(id: Int64) -> Signal<PhnoPaymentRequest, PhnoError> {
        return self.request(Api.functions.phno.getPaymentRequest(id: id))
        |> map { result -> PhnoPaymentRequest in
            return PhnoPaymentRequest(apiRequest: result)
        }
    }
    
    func updatePaymentRequest(id: Int64, action: PhnoPaymentRequest.Action) -> Signal<Never, PhnoError> {
        return self.requestUpdates(Api.functions.phno.updatePaymentRequest(id: id, action: action.rawValue, randomId: PhnogramEngine.Phno.newRandomId()))
    }
    
    /// Asks one person for money. `link` is a page of the asker's own payment provider.
    func sendPaymentRequest(peerId: EnginePeer.Id, amount: Int64, currency: String, link: String, note: String) -> Signal<Never, PhnoError> {
        return self.inputPeer(peerId)
        |> mapToSignal { inputPeer -> Signal<Never, PhnoError> in
            return self.requestUpdates(Api.functions.phno.sendPaymentRequest(peer: inputPeer, amount: amount, currency: currency, link: link, note: note, randomId: PhnogramEngine.Phno.newRandomId()))
        }
    }
    
    /// Asks members of a group for a share each. `link` may be empty.
    func sendSplitPayment(peerId: EnginePeer.Id, currency: String, link: String, note: String, shares: [(userId: EnginePeer.Id, amount: Int64)]) -> Signal<Never, PhnoError> {
        return combineLatest(self.inputPeer(peerId), combineLatest(shares.map { self.inputUser($0.userId) }))
        |> take(1)
        |> mapToSignal { inputPeer, inputUsers -> Signal<Never, PhnoError> in
            return self.requestUpdates(Api.functions.phno.sendSplitPayment(peer: inputPeer, currency: currency, link: link, note: note, users: inputUsers, amounts: shares.map { $0.amount }, randomId: PhnogramEngine.Phno.newRandomId()))
        }
    }
    
    func splitPayment(id: Int64) -> Signal<PhnoSplitPayment, PhnoError> {
        return self.request(Api.functions.phno.getSplitPayment(id: id))
        |> map { result -> PhnoSplitPayment in
            return PhnoSplitPayment(apiSplit: result)
        }
    }
    
    func setSplitPaid(id: Int64, userId: EnginePeer.Id, isPaid: Bool) -> Signal<PhnoSplitPayment, PhnoError> {
        return self.inputUser(userId)
        |> mapToSignal { inputUser -> Signal<PhnoSplitPayment, PhnoError> in
            return self.changeSplit(Api.functions.phno.setSplitPaid(id: id, userId: inputUser, paid: isPaid ? .boolTrue : .boolFalse))
        }
    }
    
    func cancelSplitPayment(id: Int64) -> Signal<PhnoSplitPayment, PhnoError> {
        return self.changeSplit(Api.functions.phno.cancelSplitPayment(id: id))
    }
}

private extension PhnogramEngine.Phno {
    /// The card is edited by an update of its own; the answer only lets its buttons follow at once.
    func changeSplit(_ data: (FunctionDescription, Buffer, DeserializeFunctionResponse<Api.phno.SplitPayment>)) -> Signal<PhnoSplitPayment, PhnoError> {
        let account = self.account
        return self.request(data)
        |> map { result -> PhnoSplitPayment in
            let split = PhnoSplitPayment(apiSplit: result)
            phnoCardAnswers.set(account: account, card: PhnoCard(kind: .split, id: split.id), state: .splitPayment(split))
            return split
        }
    }
}

func phnoInputPhoto(_ image: PhnogramMediaImage) -> Api.InputPhoto? {
    guard let reference = image.reference, case let .cloud(imageId, accessHash, fileReference) = reference else {
        return nil
    }
    return .inputPhoto(.init(id: imageId, accessHash: accessHash, fileReference: Buffer(data: fileReference ?? Data())))
}
