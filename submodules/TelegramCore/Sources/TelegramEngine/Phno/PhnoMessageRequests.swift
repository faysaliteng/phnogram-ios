import Foundation
import Postbox
import SwiftSignalKit
import MtProtoKit
internal import TelegramApi

/// The server takes this many people in one call.
private let maxRequestsAtOnce = 100

public extension PhnogramEngine.Phno {
    /// People who are no contacts and wrote while new chats go to the archive, newest first.
    /// shortcut: who is not in the database yet is left out, like in the other apps; ask with users.getUsers if that shows up.
    func messageRequests() -> Signal<[EnginePeer], PhnoError> {
        let postbox = self.account.postbox
        return self.request(Api.functions.phno.getMessageRequests())
        |> mapToSignal { result -> Signal<[EnginePeer], PhnoError> in
            return postbox.transaction { transaction -> [EnginePeer] in
                let hiddenChats = phnoHiddenChats(transaction: transaction)
                return result.compactMap { item -> EnginePeer? in
                    let peerId = item.peerId
                    guard !hiddenChats.contains(peerId) else {
                        return nil
                    }
                    return transaction.getPeer(peerId).flatMap(EnginePeer.init)
                }
            }
            |> castError(PhnoError.self)
        }
    }
    
    func acceptMessageRequest(peerId: EnginePeer.Id) -> Signal<Never, PhnoError> {
        return self.inputPeer(peerId)
        |> mapToSignal { inputPeer -> Signal<Never, PhnoError> in
            return self.requestUpdates(Api.functions.phno.acceptMessageRequest(peer: inputPeer))
        }
    }
    
    /// Deletes the chats, without a word to the senders. Takes the first hundred; the rest stays in the list.
    func declineMessageRequests(peerIds: [EnginePeer.Id], block: Bool) -> Signal<Never, PhnoError> {
        let postbox = self.account.postbox
        let account = self.account
        let peerIds = Array(peerIds.prefix(maxRequestsAtOnce))
        return postbox.transaction { transaction -> [Api.InputPeer] in
            return peerIds.compactMap { transaction.getPeer($0).flatMap(apiInputPeer) }
        }
        |> castError(PhnoError.self)
        |> mapToSignal { inputPeers -> Signal<Api.Bool, PhnoError> in
            return self.request(Api.functions.phno.declineMessageRequests(peers: inputPeers, block: block ? .boolTrue : .boolFalse))
        }
        |> mapToSignal { result -> Signal<Never, PhnoError> in
            guard case .boolTrue = result else {
                return .fail(.generic)
            }
            let blocked = postbox.transaction { transaction -> Void in
                guard block else {
                    return
                }
                transaction.updatePeerCachedData(peerIds: Set(peerIds), update: { peerId, current in
                    guard peerId.namespace == Namespaces.Peer.CloudUser else {
                        return current
                    }
                    return (current as? CachedUserData ?? CachedUserData()).withUpdatedIsBlocked(true)
                })
            }
            |> ignoreValues
            return blocked
            |> then(PhnogramEngine(account: account).peers.removePeerChats(peerIds: peerIds))
            |> castError(PhnoError.self)
        }
    }
    
    /// Signs in the device that shows this code, as if its QR code had been scanned.
    func acceptLoginCode(_ code: String, activeSessionsContext: ActiveSessionsContext) -> Signal<Never, PhnoError> {
        return self.request(Api.functions.phno.acceptLoginCode(code: code))
        |> mapToSignal { authorization -> Signal<Never, PhnoError> in
            activeSessionsContext.addSession(RecentAccountSession(apiAuthorization: authorization))
            return .complete()
        }
    }
}
