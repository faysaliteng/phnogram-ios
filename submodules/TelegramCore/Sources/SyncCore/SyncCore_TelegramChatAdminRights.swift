import Postbox
import FlatBuffers
import FlatSerialization

public struct PhnogramChatAdminRightsFlags: OptionSet, Hashable {
    public var rawValue: Int32
    
    public init(rawValue: Int32) {
        self.rawValue = rawValue
    }
    
    public init() {
        self.rawValue = 0
    }
    
    public static let canChangeInfo = PhnogramChatAdminRightsFlags(rawValue: 1 << 0)
    public static let canPostMessages = PhnogramChatAdminRightsFlags(rawValue: 1 << 1)
    public static let canEditMessages = PhnogramChatAdminRightsFlags(rawValue: 1 << 2)
    public static let canDeleteMessages = PhnogramChatAdminRightsFlags(rawValue: 1 << 3)
    public static let canBanUsers = PhnogramChatAdminRightsFlags(rawValue: 1 << 4)
    public static let canInviteUsers = PhnogramChatAdminRightsFlags(rawValue: 1 << 5)
    public static let canPinMessages = PhnogramChatAdminRightsFlags(rawValue: 1 << 7)
    public static let canAddAdmins = PhnogramChatAdminRightsFlags(rawValue: 1 << 9)
    public static let canBeAnonymous = PhnogramChatAdminRightsFlags(rawValue: 1 << 10)
    public static let canManageCalls = PhnogramChatAdminRightsFlags(rawValue: 1 << 11)
    public static let canManageTopics = PhnogramChatAdminRightsFlags(rawValue: 1 << 13)
    public static let canPostStories = PhnogramChatAdminRightsFlags(rawValue: 1 << 14)
    public static let canEditStories = PhnogramChatAdminRightsFlags(rawValue: 1 << 15)
    public static let canDeleteStories = PhnogramChatAdminRightsFlags(rawValue: 1 << 16)
    public static let canManageDirect = PhnogramChatAdminRightsFlags(rawValue: 1 << 17)
    public static let canManageRanks = PhnogramChatAdminRightsFlags(rawValue: 1 << 18)
    public static let canManageLinkedPeers = PhnogramChatAdminRightsFlags(rawValue: 1 << 19)
    public static let canManageWelcomeMessages = PhnogramChatAdminRightsFlags(rawValue: 1 << 20)
    
    public static var all: PhnogramChatAdminRightsFlags {
        return [.canChangeInfo, .canPostMessages, .canEditMessages, .canDeleteMessages, .canBanUsers, .canInviteUsers, .canPinMessages, .canAddAdmins, .canBeAnonymous, .canManageCalls, .canManageTopics, .canPostStories, .canEditStories, .canDeleteStories, .canManageRanks, .canManageLinkedPeers, .canManageWelcomeMessages]
    }
    
    public static var allChannel: PhnogramChatAdminRightsFlags {
        return [.canChangeInfo, .canPostMessages, .canEditMessages, .canDeleteMessages, .canBanUsers, .canInviteUsers, .canPinMessages, .canAddAdmins, .canManageCalls, .canManageTopics, .canPostStories, .canEditStories, .canDeleteStories, .canManageDirect, .canManageWelcomeMessages]
    }
    
    public static var allCommunity: PhnogramChatAdminRightsFlags {
        return [.canChangeInfo, .canBanUsers, .canManageLinkedPeers, .canAddAdmins]
    }
    
    public static let internal_groupSpecific: PhnogramChatAdminRightsFlags = [
        .canChangeInfo,
        .canDeleteMessages,
        .canBanUsers,
        .canInviteUsers,
        .canPinMessages,
        .canManageCalls,
        .canBeAnonymous,
        .canAddAdmins,
        .canPostStories,
        .canEditStories,
        .canDeleteStories,
        .canManageRanks,
        .canManageWelcomeMessages
    ]
    
    public static let internal_broadcastSpecific: PhnogramChatAdminRightsFlags = [
        .canChangeInfo,
        .canPostMessages,
        .canEditMessages,
        .canDeleteMessages,
        .canManageCalls,
        .canInviteUsers,
        .canAddAdmins,
        .canPostStories,
        .canEditStories,
        .canDeleteStories,
        .canManageDirect,
        .canBanUsers,
        .canManageWelcomeMessages
    ]
    
    public static func peerSpecific(peer: EnginePeer) -> PhnogramChatAdminRightsFlags {
        if case let .channel(channel) = peer {
            if channel.flags.contains(.isForum) {
                return internal_groupSpecific.union(.canManageTopics)
            } else if case .broadcast = channel.info {
                return internal_broadcastSpecific
            } else {
                return internal_groupSpecific
            }
        } else if case .community = peer {
            return allCommunity
        } else {
            return internal_groupSpecific
        }
    }
    
    public var count: Int {
        var result = 0
        var index = 0
        while index < 31 {
            let currentValue = self.rawValue >> Int32(index)
            index += 1
            if currentValue == 0 {
                break
            }
            
            if (currentValue & 1) != 0 {
                result += 1
            }
        }
        return result
    }
}

public struct PhnogramChatAdminRights: PostboxCoding, Codable, Equatable {
    public let rights: PhnogramChatAdminRightsFlags
    
    public init(rights: PhnogramChatAdminRightsFlags) {
        self.rights = rights
    }
    
    public init(decoder: PostboxDecoder) {
        self.rights = PhnogramChatAdminRightsFlags(rawValue: decoder.decodeInt32ForKey("f", orElse: 0))
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: StringCodingKey.self)
        
        self.rights = PhnogramChatAdminRightsFlags(rawValue: try container.decode(Int32.self, forKey: "f"))
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeInt32(self.rights.rawValue, forKey: "f")
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: StringCodingKey.self)
        
        try container.encode(self.rights.rawValue, forKey: "f")
    }
    
    public static func ==(lhs: PhnogramChatAdminRights, rhs: PhnogramChatAdminRights) -> Bool {
        return lhs.rights == rhs.rights
    }
    
    public init(flatBuffersObject: TelegramCore_PhnogramChatAdminRights) throws {
        self.rights = PhnogramChatAdminRightsFlags(rawValue: flatBuffersObject.rights)
    }
    
    public func encodeToFlatBuffers(builder: inout FlatBufferBuilder) -> Offset {
        let start = TelegramCore_PhnogramChatAdminRights.startPhnogramChatAdminRights(&builder)
        TelegramCore_PhnogramChatAdminRights.add(rights: self.rights.rawValue, &builder)
        return TelegramCore_PhnogramChatAdminRights.endPhnogramChatAdminRights(&builder, start: start)
    }
}
