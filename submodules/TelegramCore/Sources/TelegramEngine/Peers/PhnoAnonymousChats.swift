import Foundation
import Postbox
import SwiftSignalKit
import MtProtoKit
internal import TelegramApi

/// A chat one side opened without saying who they are. Both people see an alias user in place of each other, so it works like
/// any private chat.
public struct PhnoAnonymousChat: Equatable {
    /// The first Phnogram API layer with anonymous chats.
    public static let apiLayer: Double = 16
    
    public let peerId: EnginePeer.Id
    /// The current user started the chat and is the hidden side.
    public let isSender: Bool
    public let isEnded: Bool
    public let isRevealed: Bool
    
    init(apiChat: Api.phno.AnonymousChat) {
        switch apiChat {
        case let .anonymousChat(data):
            self.peerId = data.peer.peerId
            self.isSender = (data.flags & (1 << 0)) != 0
            self.isEnded = (data.flags & (1 << 2)) != 0
            self.isRevealed = (data.flags & (1 << 3)) != 0
        }
    }
}

public enum PhnoAnonymousChatError {
    case refused
    case accountTooNew
    case accountRestricted
    case invalidName
    case tooMany
    case notAccepted
    case ended
    case generic
    
    init(errorDescription: String) {
        switch errorDescription {
        case "ANONYMOUS_PRIVACY_RESTRICTED":
            self = .refused
        case "ANONYMOUS_ACCOUNT_TOO_NEW":
            self = .accountTooNew
        case "USER_RESTRICTED":
            self = .accountRestricted
        case "ANONYMOUS_NAME_INVALID":
            self = .invalidName
        case "ANONYMOUS_CHATS_TOO_MANY", "PEER_FLOOD":
            self = .tooMany
        case "ANONYMOUS_NOT_ACCEPTED":
            self = .notAccepted
        case "ANONYMOUS_CHAT_ENDED":
            self = .ended
        default:
            self = .generic
        }
    }
}

public extension EnginePeer.Id {
    /// Alias users of anonymous chats have ids from 2^39 up to 2^40; no real user has.
    var isPhnoAnonymousAlias: Bool {
        return self.namespace == Namespaces.Peer.CloudUser && (Int64(1) << 39 ..< Int64(1) << 40).contains(self.id._internalGetInt64Value())
    }
}

func _internal_phnoAnonymousChats(account: Account) -> Signal<[PhnoAnonymousChat], NoError> {
    return account.network.request(Api.functions.phno.getAnonymousChats())
    |> map { result -> [PhnoAnonymousChat] in
        switch result {
        case let .anonymousChats(data):
            return data.chats.map(PhnoAnonymousChat.init(apiChat:))
        }
    }
    |> `catch` { _ -> Signal<[PhnoAnonymousChat], NoError> in
        return .single([])
    }
}

/// Answers the new chat with that person, or the one still running. An empty name lets the server choose one.
func _internal_phnoStartAnonymousChat(account: Account, peerId: PeerId, name: String, emoji: String) -> Signal<PeerId, PhnoAnonymousChatError> {
    return account.postbox.transaction { transaction -> Api.InputUser? in
        return transaction.getPeer(peerId).flatMap(apiInputUser)
    }
    |> castError(PhnoAnonymousChatError.self)
    |> mapToSignal { inputUser -> Signal<PeerId, PhnoAnonymousChatError> in
        guard let inputUser else {
            return .fail(.generic)
        }
        return account.network.request(Api.functions.phno.startAnonymousChat(userId: inputUser, name: name, emoji: emoji), automaticFloodWait: false)
        |> mapError { error -> PhnoAnonymousChatError in
            return PhnoAnonymousChatError(errorDescription: error.errorDescription)
        }
        |> mapToSignal { result -> Signal<PeerId, PhnoAnonymousChatError> in
            switch result {
            case let .anonymousChats(data):
                guard let chat = data.chats.first.map(PhnoAnonymousChat.init(apiChat:)) else {
                    return .fail(.generic)
                }
                return account.postbox.transaction { transaction -> PeerId in
                    updatePeers(transaction: transaction, accountPeerId: account.peerId, peers: AccumulatedPeers(users: data.users))
                    return chat.peerId
                }
                |> castError(PhnoAnonymousChatError.self)
            }
        }
    }
}

func _internal_phnoEndAnonymousChat(account: Account, peerId: PeerId) -> Signal<Never, PhnoAnonymousChatError> {
    return phnoChangeAnonymousChat(account: account, peerId: peerId, request: { account.network.request(Api.functions.phno.endAnonymousChat(peer: $0), automaticFloodWait: false) })
}

func _internal_phnoRevealMyself(account: Account, peerId: PeerId) -> Signal<Never, PhnoAnonymousChatError> {
    return phnoChangeAnonymousChat(account: account, peerId: peerId, request: { account.network.request(Api.functions.phno.revealMyself(peer: $0), automaticFloodWait: false) })
}

private func phnoChangeAnonymousChat(account: Account, peerId: PeerId, request: @escaping (Api.InputPeer) -> Signal<Api.Updates, MTRpcError>) -> Signal<Never, PhnoAnonymousChatError> {
    return account.postbox.transaction { transaction -> Api.InputPeer? in
        return transaction.getPeer(peerId).flatMap(apiInputPeer)
    }
    |> castError(PhnoAnonymousChatError.self)
    |> mapToSignal { inputPeer -> Signal<Never, PhnoAnonymousChatError> in
        guard let inputPeer else {
            return .fail(.generic)
        }
        return request(inputPeer)
        |> mapError { error -> PhnoAnonymousChatError in
            return PhnoAnonymousChatError(errorDescription: error.errorDescription)
        }
        |> mapToSignal { updates -> Signal<Never, PhnoAnonymousChatError> in
            account.stateManager.addUpdates(updates)
            return .complete()
        }
    }
}

/// Whether anyone may start an anonymous chat with the current user; nil when the server does not say.
func _internal_phnoAnonymousPrivacy(account: Account) -> Signal<Bool?, NoError> {
    return account.network.request(Api.functions.phno.getAnonymousPrivacy())
    |> map { result -> Bool? in
        switch result {
        case .boolTrue:
            return true
        case .boolFalse:
            return false
        }
    }
    |> `catch` { _ -> Signal<Bool?, NoError> in
        return .single(nil)
    }
}

func _internal_phnoUpdateAnonymousPrivacy(account: Account, allow: Bool) -> Signal<Never, PhnoAnonymousChatError> {
    return account.network.request(Api.functions.phno.setAnonymousPrivacy(allow: allow ? .boolTrue : .boolFalse))
    |> mapError { error -> PhnoAnonymousChatError in
        return PhnoAnonymousChatError(errorDescription: error.errorDescription)
    }
    |> ignoreValues
}
