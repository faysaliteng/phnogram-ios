import Foundation
import Postbox
import SwiftSignalKit
import MtProtoKit
internal import TelegramApi

/// Shown chats are hidden again when the app starts anew, and other processes (sharing, Siri) never see them.
private let processToken = Int64.random(in: 1 ... Int64.max)

/// The chats that are locked for the account, on all its devices, and the secret code that shows them on this one.
public struct PhnoChatLockState: Codable, Equatable {
    public static let `default` = PhnoChatLockState(ids: nil, codeHash: nil, revealedBy: nil, wantedLoad: 1, doneLoad: 0)
    
    /// `PeerId.toInt64`; nil until the server has answered once.
    private var ids: [Int64]?
    fileprivate(set) var codeHash: String?
    fileprivate(set) var revealedBy: Int64?
    /// The list is read again when these differ.
    fileprivate(set) var wantedLoad: Int32
    fileprivate(set) var doneLoad: Int32
    
    fileprivate var peerIds: [PeerId]? {
        get {
            return self.ids?.map(PeerId.init)
        } set {
            self.ids = newValue?.map { $0.toInt64() }
        }
    }
    
    public var isListKnown: Bool {
        return self.ids != nil
    }
    
    public var hasCode: Bool {
        return self.codeHash != nil
    }
    
    public var isRevealed: Bool {
        return self.revealedBy == processToken
    }
    
    /// Locked chats, whether shown at the moment or not.
    public var lockedPeerIds: Set<EnginePeer.Id> {
        return Set(self.peerIds ?? [])
    }
    
    /// Chats that must not be seen now: in no list, search or picker.
    public var hiddenPeerIds: Set<EnginePeer.Id> {
        return self.isRevealed ? Set() : self.lockedPeerIds
    }
}

func phnoChatLockState(transaction: Transaction) -> PhnoChatLockState {
    return transaction.getPreferencesEntry(key: PreferencesKeys.phnoChatLock)?.get(PhnoChatLockState.self) ?? .default
}

/// For widgets and Siri, which run outside the app: there no locked chat is ever shown.
public func phnoHiddenChats(transaction: Transaction) -> Set<EnginePeer.Id> {
    return phnoChatLockState(transaction: transaction).hiddenPeerIds
}

private func updateState(transaction: Transaction, _ change: (inout PhnoChatLockState) -> Void) {
    var state = phnoChatLockState(transaction: transaction)
    change(&state)
    transaction.updatePreferencesEntry(key: PreferencesKeys.phnoChatLock, { _ in PreferencesEntry(state) })
}

public func phnoChatLockState(postbox: Postbox) -> Signal<PhnoChatLockState, NoError> {
    return postbox.preferencesView(keys: [PreferencesKeys.phnoChatLock])
    |> map { view -> PhnoChatLockState in
        return view.values[PreferencesKeys.phnoChatLock]?.get(PhnoChatLockState.self) ?? .default
    }
    |> distinctUntilChanged
}

/// Every list of chats leaves these out.
public func phnoHiddenChats(postbox: Postbox) -> Signal<Set<EnginePeer.Id>, NoError> {
    return phnoChatLockState(postbox: postbox)
    |> map { $0.hiddenPeerIds }
    |> distinctUntilChanged
}

public extension EngineChatList {
    /// Also from the names below "Archived Chats".
    func phnoWithoutChats(_ peerIds: Set<EnginePeer.Id>) -> EngineChatList {
        guard !peerIds.isEmpty else {
            return self
        }
        return EngineChatList(
            items: self.items.filter { !peerIds.contains($0.renderedPeer.peerId) },
            groupItems: self.phnoGroupItemsWithoutChats(peerIds),
            additionalItems: self.additionalItems.filter { !peerIds.contains($0.item.renderedPeer.peerId) },
            hasEarlier: self.hasEarlier,
            hasLater: self.hasLater,
            isLoading: self.isLoading
        )
    }
    
    func phnoGroupItemsWithoutChats(_ peerIds: Set<EnginePeer.Id>) -> [GroupItem] {
        return self.groupItems.map { group in
            let topMessage = group.topMessage.flatMap { peerIds.contains($0.id.peerId) ? nil : $0 }
            return GroupItem(id: group.id, topMessage: topMessage, items: group.items.filter { !peerIds.contains($0.peer.peerId) }, unreadCount: group.unreadCount)
        }
    }
}

public extension CachedCommunityData {
    func phnoWithoutChats(_ peerIds: Set<EnginePeer.Id>) -> CachedCommunityData {
        guard self.linkedPeers.contains(where: { peerIds.contains($0.peerId) }) else {
            return self
        }
        return self.withUpdatedLinkedPeers(self.linkedPeers.filter { !peerIds.contains($0.peerId) })
    }
}

public extension EngineContactList {
    func phnoWithoutChats(_ peerIds: Set<EnginePeer.Id>) -> EngineContactList {
        return peerIds.isEmpty ? self : EngineContactList(peers: self.peers.filter { !peerIds.contains($0.id) }, presences: self.presences)
    }
}

public extension SearchMessagesResult {
    func phnoWithoutChats(_ peerIds: Set<EnginePeer.Id>) -> SearchMessagesResult {
        let visible = self.messages.filter { !peerIds.contains($0.id.peerId) }
        let totalCount = max(Int32(visible.count), self.totalCount - Int32(self.messages.count - visible.count))
        return SearchMessagesResult(messages: visible, readStates: self.readStates, threadInfo: self.threadInfo, totalCount: totalCount, completed: self.completed)
    }
}

public func phnoRecentlySearchedPeers(postbox: Postbox) -> Signal<[RecentlySearchedPeer], NoError> {
    return combineLatest(_internal_recentlySearchedPeers(postbox: postbox), phnoHiddenChats(postbox: postbox))
    |> map { peers, hiddenChats in
        return hiddenChats.isEmpty ? peers : peers.filter { !hiddenChats.contains($0.peer.peerId) }
    }
}

/// Completes, like the search it wraps.
public func phnoSearchPeers(postbox: Postbox, query: String, predicate: ChatListFilterPredicate? = nil) -> Signal<[RenderedPeer], NoError> {
    return combineLatest(postbox.searchPeers(query: query, predicate: predicate), phnoHiddenChats(postbox: postbox) |> take(1))
    |> map { peers, hiddenChats in
        return hiddenChats.isEmpty ? peers : peers.filter { !hiddenChats.contains($0.peerId) }
    }
}

/// A locked group became a supergroup, and no app is told that the new chat is locked too. Called with the peers that arrive, in
/// the same transaction, so that no list ever draws the new chat.
func phnoFollowUpgrades(transaction: Transaction, peers: [Peer]) {
    for peer in peers {
        guard let group = peer as? PhnogramGroup, let newId = group.migrationReference?.peerId else {
            continue
        }
        guard let peerIds = phnoChatLockState(transaction: transaction).peerIds, let updatedIds = PhnoChatLockRules.idsAfterUpgrade(peerIds, from: group.id, to: newId) else {
            continue
        }
        updateState(transaction: transaction, { state in
            state.peerIds = updatedIds
            state.wantedLoad &+= 1
        })
    }
}

/// Reads the list of locked chats when something asks for it.
func managedPhnoLockedChats(postbox: Postbox, network: Network) -> Signal<Never, NoError> {
    let isAvailable = postbox.preferencesView(keys: [PreferencesKeys.appConfiguration])
    |> map { view -> Bool in
        let configuration = view.values[PreferencesKeys.appConfiguration]?.get(AppConfiguration.self)
        return (configuration?.data?["phno_api_layer"] as? Double ?? 0) >= PhnoApiLayer.chatLock
    }
    |> distinctUntilChanged
    let wantedLoad = phnoChatLockState(postbox: postbox)
    |> map { state -> Int32? in
        return state.wantedLoad == state.doneLoad ? nil : state.wantedLoad
    }
    |> distinctUntilChanged
    
    return combineLatest(isAvailable, wantedLoad)
    |> mapToSignal { isAvailable, wantedLoad -> Signal<Never, NoError> in
        guard isAvailable, let wantedLoad else {
            return .complete()
        }
        return network.request(Api.functions.phno.getLockedChats())
        |> map(Optional.init)
        |> `catch` { _ -> Signal<[Api.Peer]?, NoError> in
            // The list from before stays. The next start or return to the app asks again.
            return .single(nil)
        }
        |> mapToSignal { peers -> Signal<Never, NoError> in
            guard let peers else {
                return .complete()
            }
            return postbox.transaction { transaction -> Void in
                updateState(transaction: transaction, { state in
                    guard state.wantedLoad == wantedLoad else {
                        return
                    }
                    state.peerIds = peers.map { $0.peerId }
                    state.doneLoad = wantedLoad
                })
            }
            |> ignoreValues
        }
    }
}

public extension PhnogramEngine.Phno {
    func chatLockState() -> Signal<PhnoChatLockState, NoError> {
        return phnoChatLockState(postbox: self.account.postbox)
    }
    
    /// Every list of chats leaves these out.
    func hiddenChats() -> Signal<Set<EnginePeer.Id>, NoError> {
        return phnoHiddenChats(postbox: self.account.postbox)
    }
    
    /// Contacts to pick from. The "Contacts" tab shows them all, like the other apps.
    func contacts(includePresences: Bool) -> Signal<EngineContactList, NoError> {
        return combineLatest(PhnogramEngine(account: self.account).data.subscribe(PhnogramEngine.EngineData.Item.Contacts.List(includePresences: includePresences)), self.hiddenChats())
        |> map { contacts, hiddenChats -> EngineContactList in
            return contacts.phnoWithoutChats(hiddenChats)
        }
    }
    
    /// A community with the chats that may be seen. For screens only: never write it back.
    func communityData(id: EnginePeer.Id) -> Signal<CachedCommunityData?, NoError> {
        return combineLatest(PhnogramEngine(account: self.account).data.subscribe(PhnogramEngine.EngineData.Item.Peer.CachedData(id: id)), self.hiddenChats())
        |> map { cachedData, hiddenChats -> CachedCommunityData? in
            return (cachedData as? CachedCommunityData)?.phnoWithoutChats(hiddenChats)
        }
    }
    
    /// The lock, and whether there is a locked chat to show. The group that a supergroup was before is in the list, but is no chat
    /// of its own.
    func chatLock() -> Signal<(state: PhnoChatLockState, hasLockedChats: Bool), NoError> {
        let postbox = self.account.postbox
        return self.chatLockState()
        |> mapToSignal { state -> Signal<(state: PhnoChatLockState, hasLockedChats: Bool), NoError> in
            return postbox.transaction { transaction -> (state: PhnoChatLockState, hasLockedChats: Bool) in
                let hasLockedChats = state.lockedPeerIds.contains(where: { (transaction.getPeer($0) as? PhnogramGroup)?.migrationReference == nil })
                return (state: state, hasLockedChats: hasLockedChats)
            }
        }
    }
    
    func setChatLocked(peerId: EnginePeer.Id, isLocked: Bool) -> Signal<Never, PhnoError> {
        return self.inputPeer(peerId)
        |> mapToSignal { inputPeer -> Signal<Api.Bool, PhnoError> in
            return self.request(Api.functions.phno.setChatLock(peer: inputPeer, locked: isLocked ? .boolTrue : .boolFalse))
        }
        |> mapToSignal { _ -> Signal<Never, PhnoError> in
            return self.updateChatLock { state in
                let others = (state.peerIds ?? []).filter { $0 != peerId }
                state.peerIds = isLocked ? others + [peerId] : others
                if isLocked {
                    // A new code shows all locked chats; the one just locked has to go away at once.
                    state.revealedBy = nil
                }
                // The server locks and unlocks the group that a supergroup was before with it.
                state.wantedLoad &+= 1
            }
            |> castError(PhnoError.self)
        }
    }
    
    /// Shows the locked chats if the code is right.
    func showLockedChats(code: String) -> Signal<Bool, NoError> {
        return self.account.postbox.transaction { transaction -> Bool in
            guard phnoChatLockState(transaction: transaction).codeHash == self.codeHash(code) else {
                return false
            }
            updateState(transaction: transaction, { $0.revealedBy = processToken })
            return true
        }
    }
    
    /// The first code of this device; shows the locked chats too.
    func setChatLockCode(_ code: String) -> Signal<Never, NoError> {
        let codeHash = self.codeHash(code)
        return self.updateChatLock { state in
            state.codeHash = codeHash
            state.revealedBy = processToken
        }
    }
    
    func hideLockedChats() -> Signal<Never, NoError> {
        return self.updateChatLock { $0.revealedBy = nil }
    }
    
    /// Asks what other devices locked meanwhile.
    func reloadLockedChats() -> Signal<Never, NoError> {
        return self.updateChatLock { $0.wantedLoad &+= 1 }
    }
    
    /// Sends a code to the login email and answers with the masked address.
    func sendChatLockEmailCode() -> Signal<String, PhnoError> {
        return self.request(Api.functions.phno.sendChatLockResetCode())
        |> map { result -> String in
            switch result {
            case let .sentEmailCode(data):
                return data.emailPattern
            }
        }
    }
    
    /// The code from the email proves the owner on a new device. No chat is unlocked.
    func proveChatLockOwner(emailCode: String) -> Signal<Never, PhnoError> {
        return self.request(Api.functions.phno.verifyChatLockCode(code: emailCode))
        |> ignoreValues
    }
    
    /// The secret code is forgotten: the code from the email unlocks every chat.
    func unlockAllChats(emailCode: String) -> Signal<Never, PhnoError> {
        return self.request(Api.functions.phno.resetChatLocks(code: emailCode))
        |> mapToSignal { _ -> Signal<Never, PhnoError> in
            return self.updateChatLock { state in
                state.peerIds = []
                state.codeHash = nil
                state.revealedBy = nil
                state.wantedLoad &+= 1
            }
            |> castError(PhnoError.self)
        }
    }
    
    private func updateChatLock(_ change: @escaping (inout PhnoChatLockState) -> Void) -> Signal<Never, NoError> {
        return self.account.postbox.transaction { transaction -> Void in
            updateState(transaction: transaction, change)
        }
        |> ignoreValues
    }
    
    /// Bound to the account, so that the same code looks different in another one.
    private func codeHash(_ code: String) -> String {
        let data = "\(self.account.peerId.toInt64()):\(code)".data(using: .utf8) ?? Data()
        return sha256Digest(data).map { String(format: "%02x", $0) }.joined()
    }
}
