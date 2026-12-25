import Foundation
import Postbox
import SwiftSignalKit
import MtProtoKit
internal import TelegramApi

public extension PhnogramEngine.Phno {
    /// Whether people who join the community, or a chat of it, wait for an admin's approval.
    func communityJoinApproval(id: EnginePeer.Id) -> Signal<Bool, PhnoError> {
        return self.inputChannel(id)
        |> mapToSignal { channel -> Signal<Bool, PhnoError> in
            return self.request(Api.functions.phno.getCommunitySettings(community: channel))
            |> map { result -> Bool in
                switch result {
                case let .communitySettings(data):
                    return (data.flags & (1 << 0)) != 0
                }
            }
        }
    }
    
    func setCommunityJoinApproval(id: EnginePeer.Id, isOn: Bool) -> Signal<Never, PhnoError> {
        return self.inputChannel(id)
        |> mapToSignal { channel -> Signal<Never, PhnoError> in
            return self.request(Api.functions.phno.setCommunitySettings(flags: isOn ? (1 << 0) : 0, community: channel))
            |> ignoreValues
        }
    }
}

public extension PhnogramCommunity {
    var isPhnoAdmin: Bool {
        return self.flags.contains(.isCreator) || !(self.adminRights?.rights.isEmpty ?? true)
    }
    
    /// Whether a chat of the current user waits for the admins. Everybody may suggest one, whatever the default rights say.
    var phnoAsksAdminsAboutChats: Bool {
        return !self.isPhnoAdmin && self.defaultBannedRights?.flags.contains(.banManageLinkedPeers) == true
    }
}

/// The current user's own basic groups. The server lists only channels and supergroups as chats for a community.
func phnoOwnBasicGroups(transaction: Transaction) -> [PhnogramGroup] {
    var groups: [PhnogramGroup] = []
    for groupId in [PeerGroupId.root, Namespaces.PeerGroup.archive] {
        for peer in transaction.getChatListPeers(groupId: groupId, filterPredicate: nil, additionalFilter: { $0 is PhnogramGroup }) {
            guard let group = peer as? PhnogramGroup, case .creator = group.role, case .Member = group.membership, group.migrationReference == nil, !group.flags.contains(.deactivated) else {
                continue
            }
            groups.append(group)
        }
    }
    return groups
}

/// The chat to put into a community: a basic group is turned into a supergroup first, as communities take no others.
func phnoCommunityChat(account: Account, peerId: PeerId) -> Signal<PeerId, ConvertGroupToSupergroupError> {
    guard peerId.namespace == Namespaces.Peer.CloudGroup else {
        return .single(peerId)
    }
    return account.postbox.transaction { transaction -> PeerId? in
        return (transaction.getPeer(peerId) as? PhnogramGroup)?.migrationReference?.peerId
    }
    |> castError(ConvertGroupToSupergroupError.self)
    |> mapToSignal { convertedId -> Signal<PeerId, ConvertGroupToSupergroupError> in
        if let convertedId {
            return .single(convertedId)
        }
        return _internal_convertGroupToSupergroup(account: account, peerId: peerId, additionalProcessing: nil)
    }
}
