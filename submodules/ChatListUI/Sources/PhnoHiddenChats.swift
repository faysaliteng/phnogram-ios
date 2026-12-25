import Foundation
import TelegramCore
import AccountContext

/// Locked chats that are not shown at the moment are taken out of the entries of the chat list and of its search.
extension ChatListNodeEntry {
    func phnoWithoutChats(_ peerIds: Set<EnginePeer.Id>) -> ChatListNodeEntry? {
        switch self {
        case let .PeerEntry(data):
            return peerIds.contains(data.peer.peerId) ? nil : self
        case let .ContactEntry(data):
            return peerIds.contains(data.peer.id) ? nil : self
        case var .GroupReferenceEntry(data):
            data.peers = data.peers.filter { !peerIds.contains($0.peer.peerId) }
            if let message = data.message, peerIds.contains(message.id.peerId) {
                data.message = nil
            }
            return .GroupReferenceEntry(data)
        default:
            return self
        }
    }
}

extension ChatListSearchEntry {
    func phnoIsInChats(_ peerIds: Set<EnginePeer.Id>) -> Bool {
        switch self {
        case let .topic(peer, _, _, _, _, _):
            return peerIds.contains(peer.id)
        case let .recentlySearchedPeer(peer, _, _, _, _, _, _, _, _, _):
            return peerIds.contains(peer.id)
        case let .localPeer(peer, _, _, _, _, _, _, _, _, _, _, _):
            return peerIds.contains(peer.id)
        case let .globalPeer(foundPeer, _, _, _, _, _, _, _, _, _, _):
            return peerIds.contains(foundPeer.peer.id)
        case let .message(message, renderedPeer, _, _, _, _, _, _, _, _, _, _, _, _, _):
            return peerIds.contains(message.id.peerId) || peerIds.contains(renderedPeer.peerId)
        case .adPeer, .messagePlaceholder, .emptyMessagesFooter, .addContact:
            return false
        }
    }
}
