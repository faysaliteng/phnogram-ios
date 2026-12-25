import Foundation
import Postbox
import MtProtoKit
import SwiftSignalKit
internal import TelegramApi

public struct LuninGiftCollection: Codable, Equatable {
    public let id: Int32
    public let title: String
    public let icon: PhnogramMediaFile?
    public let count: Int32
    public let hash: Int64
    
    public init(id: Int32, title: String, icon: PhnogramMediaFile?, count: Int32, hash: Int64) {
        self.id = id
        self.title = title
        self.icon = icon
        self.count = count
        self.hash = hash
    }
    
    public static func ==(lhs: LuninGiftCollection, rhs: LuninGiftCollection) -> Bool {
        if lhs.id != rhs.id {
            return false
        }
        if lhs.title != rhs.title {
            return false
        }
        if lhs.icon != rhs.icon {
            return false
        }
        if lhs.count != rhs.count {
            return false
        }
        if lhs.hash != rhs.hash {
            return false
        }
        return true
    }
}

extension LuninGiftCollection {
    init?(apiLuninGiftCollection: Api.LuninGiftCollection) {
        switch apiLuninGiftCollection {
        case let .luninGiftCollection(luninGiftCollectionData):
            let _ = luninGiftCollectionData.flags
            let collectionId = luninGiftCollectionData.collectionId
            let title = luninGiftCollectionData.title
            let icon = luninGiftCollectionData.icon
            let giftsCount = luninGiftCollectionData.giftsCount
            let hash = luninGiftCollectionData.hash
            self.id = collectionId
            self.title = title
            self.icon = icon.flatMap { phnogramMediaFileFromApiDocument($0, altDocuments: nil) }
            self.count = giftsCount
            self.hash = hash
        }
    }
}

private final class CachedProfileGiftsCollections: Codable {
    enum CodingKeys: String, CodingKey {
        case collections
    }
    
    let collections: [LuninGiftCollection]
    
    init(collections: [LuninGiftCollection]) {
        self.collections = collections
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        self.collections = try container.decode([LuninGiftCollection].self, forKey: .collections)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        try container.encode(self.collections, forKey: .collections)
    }
}

private func entryId(peerId: EnginePeer.Id) -> ItemCacheEntryId {
    let cacheKey = ValueBoxKey(length: 8)
    cacheKey.setInt64(0, value: peerId.toInt64())
    return ItemCacheEntryId(collectionId: Namespaces.CachedItemCollection.cachedProfileGiftsCollections, key: cacheKey)
}

private func intListSimpleHash(_ list: [Int64]) -> Int64 {
    var acc: Int64 = 0
    for value in list {
        acc = ((acc * 20261) + Int64(0x80000000) + Int64(value)) % Int64(0x80000000)
    }
    return Int64(Int32(truncatingIfNeeded: acc))
}

private func _internal_getLuninGiftCollections(postbox: Postbox, network: Network, peerId: EnginePeer.Id) -> Signal<[LuninGiftCollection]?, NoError> {
    return postbox.transaction { transaction -> (Api.InputPeer, [LuninGiftCollection]?)? in
        guard let inputPeer = transaction.getPeer(peerId).flatMap(apiInputPeer) else {
            return nil
        }
        let collections = transaction.retrieveItemCacheEntry(id: entryId(peerId: peerId))?.get(CachedProfileGiftsCollections.self)
        return (inputPeer, collections?.collections)
    }
    |> mapToSignal { inputPeerAndCollections -> Signal<[LuninGiftCollection]?, NoError> in
        guard let (inputPeer, cachedCollections) = inputPeerAndCollections else {
            return .single(nil)
        }
        
        var hash: Int64 = 0
        if let cachedCollections {
            hash = intListSimpleHash(cachedCollections.map { $0.hash })
        }
        
        return .single(cachedCollections)
        |> then(
            network.request(Api.functions.payments.getLuninGiftCollections(peer: inputPeer, hash: hash))
            |> map(Optional.init)
            |> `catch` { _ -> Signal<Api.payments.LuninGiftCollections?, NoError> in
                return .single(nil)
            }
            |> mapToSignal { result -> Signal<[LuninGiftCollection]?, NoError> in
                guard let result else {
                    return .single(nil)
                }
                return postbox.transaction { transaction -> [LuninGiftCollection]? in
                    switch result {
                    case let .luninGiftCollections(luninGiftCollectionsData):
                        let apiCollections = luninGiftCollectionsData.collections
                        let collections = apiCollections.compactMap { LuninGiftCollection(apiLuninGiftCollection: $0) }
                        return collections
                    case .luninGiftCollectionsNotModified:
                        return cachedCollections ?? []
                    }
                }
            }
        )
    }
}

private func _internal_createLuninGiftCollection(account: Account, peerId: EnginePeer.Id, title: String, luninGifts: [ProfileGiftsContext.State.LuninGift]) -> Signal<LuninGiftCollection?, NoError> {
    return account.postbox.transaction { transaction -> (Api.InputPeer, [Api.InputSavedLuninGift])? in
        guard let inputPeer = transaction.getPeer(peerId).flatMap(apiInputPeer) else {
            return nil
        }
        let inputLuninGifts = luninGifts.compactMap { $0.reference }.compactMap { $0.apiLuninGiftReference(transaction: transaction) }
        return (inputPeer, inputLuninGifts)
    }
    |> mapToSignal { inputPeerAndGifts -> Signal<LuninGiftCollection?, NoError> in
        guard let (inputPeer, inputLuninGifts) = inputPeerAndGifts else {
            return .single(nil)
        }
        
        return account.network.request(Api.functions.payments.createLuninGiftCollection(peer: inputPeer, title: title, luningift: inputLuninGifts))
        |> map(Optional.init)
        |> `catch` { _ -> Signal<Api.LuninGiftCollection?, NoError> in
            return .single(nil)
        }
        |> map { result -> LuninGiftCollection? in
            guard let result else {
                return nil
            }
            return LuninGiftCollection(apiLuninGiftCollection: result)
        }
        |> beforeNext { collection in
            let _ = account.postbox.transaction { transaction in
                if let collection, let entry = CodableEntry(CachedProfileGifts(gifts: luninGifts.map { $0.withPinnedToTop(false) }, count: Int32(luninGifts.count), notificationsEnabled: nil)) {
                    transaction.putItemCacheEntry(id: giftsEntryId(peerId: peerId, collectionId: collection.id), entry: entry)
                }
            }.start()
        }
    }
}

private func _internal_reorderLuninGiftCollections(account: Account, peerId: EnginePeer.Id, order: [Int32]) -> Signal<Bool, NoError> {
    return account.postbox.transaction { transaction -> Api.InputPeer? in
        return transaction.getPeer(peerId).flatMap(apiInputPeer)
    }
    |> mapToSignal { inputPeer -> Signal<Bool, NoError> in
        guard let inputPeer else {
            return .single(false)
        }
        
        return account.network.request(Api.functions.payments.reorderLuninGiftCollections(peer: inputPeer, order: order))
        |> map(Optional.init)
        |> `catch` { _ -> Signal<Api.Bool?, NoError> in
            return .single(nil)
        }
        |> map { result -> Bool in
            if let result, case .boolTrue = result {
                return true
            }
            return false
        }
    }
}

private func _internal_updateLuninGiftCollection(account: Account, peerId: EnginePeer.Id, collectionId: Int32, giftsContext: ProfileGiftsContext?, allGiftsContext: ProfileGiftsContext?, actions: [ProfileGiftsCollectionsContext.UpdateAction]) -> Signal<LuninGiftCollection?, NoError> {
    for action in actions {
        switch action {
        case let .addGifts(gifts):
            let gifts = gifts.map { gift in
                var collectionIds = gift.collectionIds ?? []
                collectionIds.append(collectionId)
                return gift.withCollectionIds(collectionIds)
            }
            giftsContext?.insertLuninGifts(gifts: gifts)
        case let .removeGifts(gifts):
            giftsContext?.removeLuninGifts(references: gifts)
        case let .reorderGifts(gifts):
            giftsContext?.reorderLuninGifts(references: gifts)
        default:
            break
        }
    }
    
    return account.postbox.transaction { transaction -> (Api.InputPeer, (FunctionDescription, Buffer, DeserializeFunctionResponse<Api.LuninGiftCollection>))? in
        guard let inputPeer = transaction.getPeer(peerId).flatMap(apiInputPeer) else {
            return nil
        }
        
        var flags: Int32 = 0
        var title: String?
        var deleteLuninGift: [Api.InputSavedLuninGift] = []
        var addLuninGift: [Api.InputSavedLuninGift] = []
        var order: [Api.InputSavedLuninGift] = []
        
        for action in actions {
            switch action {
            case let .updateTitle(newTitle):
                flags |= (1 << 0)
                title = newTitle
            case let .addGifts(gifts):
                flags |= (1 << 2)
                addLuninGift.append(contentsOf: gifts.compactMap { $0.reference }.compactMap { $0.apiLuninGiftReference(transaction: transaction) })
            case let .removeGifts(gifts):
                flags |= (1 << 1)
                deleteLuninGift.append(contentsOf: gifts.compactMap { $0.apiLuninGiftReference(transaction: transaction) })
            case let .reorderGifts(gifts):
                flags |= (1 << 3)
                order = gifts.compactMap { $0.apiLuninGiftReference(transaction: transaction) }
            }
        }
        
        let request = Api.functions.payments.updateLuninGiftCollection(flags: flags, peer: inputPeer, collectionId: collectionId, title: title, deleteLuningift: deleteLuninGift, addLuningift: addLuninGift, order: order)
        
        return (inputPeer, request)
    }
    |> mapToSignal { peerAndRequest -> Signal<LuninGiftCollection?, NoError> in
        guard let (_, request) = peerAndRequest else {
            return .single(nil)
        }
        
        return account.network.request(request)
        |> map(Optional.init)
        |> `catch` { _ -> Signal<Api.LuninGiftCollection?, NoError> in
            return .single(nil)
        }
        |> map { result -> LuninGiftCollection? in
            guard let result else {
                return nil
            }
            return LuninGiftCollection(apiLuninGiftCollection: result)
        }
    }
}

private func _internal_deleteLuninGiftCollection(account: Account, peerId: EnginePeer.Id, collectionId: Int32) -> Signal<Bool, NoError> {
    return account.postbox.transaction { transaction -> Api.InputPeer? in
        return transaction.getPeer(peerId).flatMap(apiInputPeer)
    }
    |> mapToSignal { inputPeer -> Signal<Bool, NoError> in
        guard let inputPeer else {
            return .single(false)
        }
        
        return account.network.request(Api.functions.payments.deleteLuninGiftCollection(peer: inputPeer, collectionId: collectionId))
        |> map(Optional.init)
        |> `catch` { _ -> Signal<Api.Bool?, NoError> in
            return .single(nil)
        }
        |> map { result -> Bool in
            if let result, case .boolTrue = result {
                return true
            }
            return false
        }
    }
}

public final class ProfileGiftsCollectionsContext {
    public struct State: Equatable {
        public var collections: [LuninGiftCollection]
        public var isLoading: Bool
    }
    
    public enum UpdateAction {
        case updateTitle(String)
        case addGifts([ProfileGiftsContext.State.LuninGift])
        case removeGifts([LuninGiftReference])
        case reorderGifts([LuninGiftReference])
    }
    
    private let queue: Queue = .mainQueue()
    private let account: Account
    private let peerId: EnginePeer.Id
    private weak var allGiftsContext: ProfileGiftsContext?
    
    private let disposable = MetaDisposable()
    
    private var collections: [LuninGiftCollection] = []
    private var giftsContexts: [Int32: ProfileGiftsContext] = [:]
    private var isLoading: Bool = false
    
    private let stateValue = Promise<State>()
    public var state: Signal<State, NoError> {
        return self.stateValue.get()
    }
    
    public init(account: Account, peerId: EnginePeer.Id, allGiftsContext: ProfileGiftsContext?) {
        self.account = account
        self.peerId = peerId
        self.allGiftsContext = allGiftsContext
                
        self.reload()
    }
    
    deinit {
        self.disposable.dispose()
    }
    
    public func giftsContextForCollection(id: Int32) -> ProfileGiftsContext {
        if let current = self.giftsContexts[id] {
            return current
        } else {
            let giftsContext = ProfileGiftsContext(account: self.account, peerId: self.peerId, collectionId: id)
            self.giftsContexts[id] = giftsContext
            return giftsContext
        }
    }
    
    public func reload() {
        guard !self.isLoading else { return }
        
        self.isLoading = true
        self.pushState()
        
        self.disposable.set((_internal_getLuninGiftCollections(postbox: self.account.postbox, network: self.account.network, peerId: self.peerId)
        |> deliverOn(self.queue)).start(next: { [weak self] collections in
            guard let self else {
                return
            }
            self.collections = collections ?? []
            self.isLoading = false
            self.pushState()
            self.updateCache()
        }))
    }
    
    public func createCollection(title: String, luninGifts: [ProfileGiftsContext.State.LuninGift]) -> Signal<LuninGiftCollection?, NoError> {
        return _internal_createLuninGiftCollection(account: self.account, peerId: self.peerId, title: title, luninGifts: luninGifts)
        |> deliverOn(self.queue)
        |> beforeNext { [weak self] collection in
            guard let self else {
                return
            }
            if let collection {
                self.collections.append(collection)
                self.pushState()
                self.updateCache()
            }
        }
    }
    
    public func updateCollection(id: Int32, actions: [UpdateAction]) -> Signal<LuninGiftCollection?, NoError> {
        let giftsContext = self.giftsContextForCollection(id: id)
        return _internal_updateLuninGiftCollection(account: self.account, peerId: self.peerId, collectionId: id, giftsContext: giftsContext, allGiftsContext: self.allGiftsContext, actions: actions)
        |> deliverOn(self.queue)
        |> afterNext { [weak self] collection in
            guard let self else {
                return
            }
            if let collection {
                if let index = self.collections.firstIndex(where: { $0.id == id }) {
                    self.collections[index] = collection
                    self.pushState()
                    self.updateCache()
                }
            }
        }
    }
    
    public func addGifts(id: Int32, gifts: [ProfileGiftsContext.State.LuninGift]) -> Signal<LuninGiftCollection?, NoError> {
        return self.updateCollection(id: id, actions: [.addGifts(gifts)])
    }
        
    public func removeGifts(id: Int32, gifts: [LuninGiftReference]) -> Signal<LuninGiftCollection?, NoError> {
        return self.updateCollection(id: id, actions: [.removeGifts(gifts)])
    }

    public func reorderGifts(id: Int32, gifts: [LuninGiftReference]) -> Signal<LuninGiftCollection?, NoError> {
        return self.updateCollection(id: id, actions: [.reorderGifts(gifts)])
    }
    
    public func renameCollection(id: Int32, title: String) -> Signal<LuninGiftCollection?, NoError> {
        return self.updateCollection(id: id, actions: [.updateTitle(title)])
    }
    
    public func reorderCollections(order: [Int32]) -> Signal<Bool, NoError> {
        let peerId = self.peerId
        return _internal_reorderLuninGiftCollections(account: self.account, peerId: peerId, order: order)
        |> deliverOn(self.queue)
        |> afterNext { [weak self] collection in
            guard let self else {
                return
            }
            var collectionMap: [Int32: LuninGiftCollection] = [:]
            for collection in self.collections {
                collectionMap[collection.id] = collection
            }
            var collections: [LuninGiftCollection] = []
            for id in order {
                if let collection = collectionMap[id] {
                    collections.append(collection)
                }
            }
            self.collections = collections
            self.pushState()
            self.updateCache()
        }
    }
    
    public func deleteCollection(id: Int32) -> Signal<Bool, NoError> {
        return _internal_deleteLuninGiftCollection(account: self.account, peerId: self.peerId, collectionId: id)
        |> deliverOn(self.queue)
        |> afterNext { [weak self] _ in
            guard let self else {
                return
            }
            self.giftsContexts.removeValue(forKey: id)
            self.collections.removeAll(where: { $0.id == id })
            self.pushState()
            self.updateCache()
        }
    }
    
    private func updateCache() {
        let peerId = self.peerId
        let collections = self.collections
        let _ = (self.account.postbox.transaction { transaction in
            if let entry = CodableEntry(CachedProfileGiftsCollections(collections: collections)) {
                transaction.putItemCacheEntry(id: entryId(peerId: peerId), entry: entry)
            }
        }).start()
    }
    
    private func pushState() {
        let state = State(
            collections: self.collections,
            isLoading: self.isLoading
        )
        self.stateValue.set(.single(state))
    }
}
