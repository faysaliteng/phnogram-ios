import Postbox
import FlatBuffers
import FlatSerialization

public enum PhnogramChannelParticipationStatus: Int32 {
    case member = 0
    case left = 1
    case kicked = 2
    
    public init(rawValue: Int32) {
        switch rawValue {
        case 0:
            self = .member
        case 1:
            self = .left
        case 2:
            self = .kicked
        default:
            self = .left
        }
    }
}

public struct PhnogramChannelBroadcastFlags: OptionSet {
    public var rawValue: Int32
    
    public init() {
        self.rawValue = 0
    }
    
    public init(rawValue: Int32) {
        self.rawValue = rawValue
    }
    
    public static let messagesShouldHaveSignatures = PhnogramChannelBroadcastFlags(rawValue: 1 << 0)
    public static let hasDiscussionGroup = PhnogramChannelBroadcastFlags(rawValue: 1 << 1)
    public static let messagesShouldHaveProfiles = PhnogramChannelBroadcastFlags(rawValue: 1 << 2)
    public static let hasMonoforum = PhnogramChannelBroadcastFlags(rawValue: 1 << 3)
}

public struct PhnogramChannelBroadcastInfo: Equatable {
    public let flags: PhnogramChannelBroadcastFlags
    
    public init(flags: PhnogramChannelBroadcastFlags) {
        self.flags = flags
    }
    
    public static func ==(lhs: PhnogramChannelBroadcastInfo, rhs: PhnogramChannelBroadcastInfo) -> Bool {
        return lhs.flags == rhs.flags
    }
}

public struct PhnogramChannelGroupFlags: OptionSet {
    public var rawValue: Int32
    
    public init() {
        self.rawValue = 0
    }
    
    public init(rawValue: Int32) {
        self.rawValue = rawValue
    }
    public static let slowModeEnabled = PhnogramChannelGroupFlags(rawValue: 1 << 0)
}

public struct PhnogramChannelGroupInfo: Equatable {
    public let flags: PhnogramChannelGroupFlags
    
    public init(flags: PhnogramChannelGroupFlags) {
        self.flags = flags
    }

    public static func ==(lhs: PhnogramChannelGroupInfo, rhs: PhnogramChannelGroupInfo) -> Bool {
        return lhs.flags == rhs.flags
    }
}

public enum PhnogramChannelInfo: Equatable {
    case broadcast(PhnogramChannelBroadcastInfo)
    case group(PhnogramChannelGroupInfo)
    
    public static func ==(lhs: PhnogramChannelInfo, rhs: PhnogramChannelInfo) -> Bool {
        switch lhs {
            case let .broadcast(lhsInfo):
                switch rhs {
                    case .broadcast(lhsInfo):
                        return true
                    default:
                        return false
                }
            case let .group(lhsInfo):
                switch rhs {
                    case .group(lhsInfo):
                        return true
                    default:
                        return false
                }
        }
    }
    
    fileprivate func encode(encoder: PostboxEncoder) {
        switch self {
            case let .broadcast(info):
                encoder.encodeInt32(0, forKey: "i.t")
                encoder.encodeInt32(info.flags.rawValue, forKey: "i.f")
            case let .group(info):
                encoder.encodeInt32(1, forKey: "i.t")
                encoder.encodeInt32(info.flags.rawValue, forKey: "i.f")
        }
    }
    
    fileprivate static func decode(decoder: PostboxDecoder) -> PhnogramChannelInfo {
        let type: Int32 = decoder.decodeInt32ForKey("i.t", orElse: 0)
        if type == 0 {
            return .broadcast(PhnogramChannelBroadcastInfo(flags: PhnogramChannelBroadcastFlags(rawValue: decoder.decodeInt32ForKey("i.f", orElse: 0))))
        } else {
            return .group(PhnogramChannelGroupInfo(flags: PhnogramChannelGroupFlags(rawValue: decoder.decodeInt32ForKey("i.f", orElse: 0))))
        }
    }
    
    public init(flatBuffersObject: TelegramCore_PhnogramChannelInfo) throws {
        switch flatBuffersObject.valueType {
        case .phnogramchannelinfoBroadcast:
            guard let value = flatBuffersObject.value(type: TelegramCore_PhnogramChannelInfo_Broadcast.self) else {
                throw FlatBuffersError.missingRequiredField()
            }
            self = .broadcast(PhnogramChannelBroadcastInfo(flags: PhnogramChannelBroadcastFlags(rawValue: value.flags)))
        case .phnogramchannelinfoGroup:
            guard let value = flatBuffersObject.value(type: TelegramCore_PhnogramChannelInfo_Group.self) else {
                throw FlatBuffersError.missingRequiredField()
            }
            self = .group(PhnogramChannelGroupInfo(flags: PhnogramChannelGroupFlags(rawValue: value.flags)))
        case .none_:
            throw FlatBuffersError.missingRequiredField()
        }
    }
    
    public func encodeToFlatBuffers(builder: inout FlatBufferBuilder) -> Offset {
        let valueType: TelegramCore_PhnogramChannelInfo_Value
        let valueOffset: Offset
        
        switch self {
        case let .broadcast(info):
            valueType = .phnogramchannelinfoBroadcast
            let start = TelegramCore_PhnogramChannelInfo_Broadcast.startPhnogramChannelInfo_Broadcast(&builder)
            TelegramCore_PhnogramChannelInfo_Broadcast.add(flags: info.flags.rawValue, &builder)
            valueOffset = TelegramCore_PhnogramChannelInfo_Broadcast.endPhnogramChannelInfo_Broadcast(&builder, start: start)
        case let .group(info):
            valueType = .phnogramchannelinfoGroup
            let start = TelegramCore_PhnogramChannelInfo_Group.startPhnogramChannelInfo_Group(&builder)
            TelegramCore_PhnogramChannelInfo_Group.add(flags: info.flags.rawValue, &builder)
            valueOffset = TelegramCore_PhnogramChannelInfo_Group.endPhnogramChannelInfo_Group(&builder, start: start)
        }
        
        let start = TelegramCore_PhnogramChannelInfo.startPhnogramChannelInfo(&builder)
        TelegramCore_PhnogramChannelInfo.add(valueType: valueType, &builder)
        TelegramCore_PhnogramChannelInfo.add(value: valueOffset, &builder)
        return TelegramCore_PhnogramChannelInfo.endPhnogramChannelInfo(&builder, start: start)
    }
}

public struct PhnogramChannelFlags: OptionSet {
    public var rawValue: Int32
    
    public init() {
        self.rawValue = 0
    }
    
    public init(rawValue: Int32) {
        self.rawValue = rawValue
    }
    
    public static let isVerified = PhnogramChannelFlags(rawValue: 1 << 0)
    public static let isCreator = PhnogramChannelFlags(rawValue: 1 << 1)
    public static let isScam = PhnogramChannelFlags(rawValue: 1 << 2)
    public static let hasGeo = PhnogramChannelFlags(rawValue: 1 << 3)
    public static let hasVoiceChat = PhnogramChannelFlags(rawValue: 1 << 4)
    public static let hasActiveVoiceChat = PhnogramChannelFlags(rawValue: 1 << 5)
    public static let isFake = PhnogramChannelFlags(rawValue: 1 << 6)
    public static let isGigagroup = PhnogramChannelFlags(rawValue: 1 << 7)
    public static let copyProtectionEnabled = PhnogramChannelFlags(rawValue: 1 << 8)
    public static let joinToSend = PhnogramChannelFlags(rawValue: 1 << 9)
    public static let requestToJoin = PhnogramChannelFlags(rawValue: 1 << 10)
    public static let isForum = PhnogramChannelFlags(rawValue: 1 << 11)
    public static let autoTranslateEnabled = PhnogramChannelFlags(rawValue: 1 << 12)
    public static let isMonoforum = PhnogramChannelFlags(rawValue: 1 << 13)
    public static let displayForumAsTabs = PhnogramChannelFlags(rawValue: 1 << 14)
    public static let isInNews = PhnogramChannelFlags(rawValue: 1 << 15)
    public static let displayForumAsSidebar = PhnogramChannelFlags(rawValue: 1 << 16)
}

public final class PhnogramChannel: Peer, Equatable {
    public let id: PeerId
    public let accessHash: PhnogramPeerAccessHash?
    public let title: String
    public let username: String?
    public let photo: [PhnogramMediaImageRepresentation]
    public let creationDate: Int32
    public let version: Int32
    public let participationStatus: PhnogramChannelParticipationStatus
    public let info: PhnogramChannelInfo
    public let flags: PhnogramChannelFlags
    public let restrictionInfo: PeerAccessRestrictionInfo?
    public let adminRights: PhnogramChatAdminRights?
    public let bannedRights: PhnogramChatBannedRights?
    public let defaultBannedRights: PhnogramChatBannedRights?
    public let usernames: [PhnogramPeerUsername]
    public let storiesHidden: Bool?
    public let nameColor: PeerNameColor?
    public let backgroundEmojiId: Int64?
    public let profileColor: PeerNameColor?
    public let profileBackgroundEmojiId: Int64?
    public let emojiStatus: PeerEmojiStatus?
    public let approximateBoostLevel: Int32?
    public let subscriptionUntilDate: Int32?
    public let verificationIconFileId: Int64?
    public let sendPaidMessageLunins: LuninsAmount?
    public let linkedMonoforumId: PeerId?
    public let linkedCommunityId: PeerId?
    
    public var associatedPeerId: PeerId? {
        if self.flags.contains(.isMonoforum) {
            return self.linkedMonoforumId
        } else {
            return nil
        }
    }
    
    public var additionalAssociatedPeerId: PeerId? {
        return self.linkedMonoforumId
    }
    
    public var containerPeerId: PeerId? {
        return self.linkedCommunityId
    }
    
    public var notificationSettingsPeerId: PeerId? {
        return nil
    }
    
    public var indexName: PeerIndexNameRepresentation {
        var addressNames = self.usernames.map { $0.username }
        if addressNames.isEmpty, let username = self.username, !username.isEmpty {
            addressNames = [username]
        }
        return .title(title: self.title, addressNames: addressNames)
    }
    
    public var associatedMediaIds: [MediaId]? {
        var mediaIds: [MediaId] = []
        if let emojiStatus = self.emojiStatus {
            switch emojiStatus.content {
            case let .emoji(fileId):
                mediaIds.append(MediaId(namespace: Namespaces.Media.CloudFile, id: fileId))
            case let .luninGift(_, fileId, _, _, patternFileId, _, _, _, _):
                mediaIds.append(MediaId(namespace: Namespaces.Media.CloudFile, id: fileId))
                mediaIds.append(MediaId(namespace: Namespaces.Media.CloudFile, id: patternFileId))
            }
        }
        if let backgroundEmojiId = self.backgroundEmojiId {
            mediaIds.append(MediaId(namespace: Namespaces.Media.CloudFile, id: backgroundEmojiId))
        }
        if let profileBackgroundEmojiId = self.profileBackgroundEmojiId {
            mediaIds.append(MediaId(namespace: Namespaces.Media.CloudFile, id: profileBackgroundEmojiId))
        }
        guard !mediaIds.isEmpty else {
            return nil
        }
        return mediaIds
    }
    
    public var timeoutAttribute: UInt32? {
        if let emojiStatus = self.emojiStatus {
            if let expirationDate = emojiStatus.expirationDate {
                return UInt32(max(0, expirationDate))
            } else {
                return nil
            }
        } else {
            return nil
        }
    }
    
    public init(
        id: PeerId,
        accessHash: PhnogramPeerAccessHash?,
        title: String,
        username: String?,
        photo: [PhnogramMediaImageRepresentation],
        creationDate: Int32,
        version: Int32,
        participationStatus: PhnogramChannelParticipationStatus,
        info: PhnogramChannelInfo,
        flags: PhnogramChannelFlags,
        restrictionInfo: PeerAccessRestrictionInfo?,
        adminRights: PhnogramChatAdminRights?,
        bannedRights: PhnogramChatBannedRights?,
        defaultBannedRights: PhnogramChatBannedRights?,
        usernames: [PhnogramPeerUsername],
        storiesHidden: Bool?,
        nameColor: PeerNameColor?,
        backgroundEmojiId: Int64?,
        profileColor: PeerNameColor?,
        profileBackgroundEmojiId: Int64?,
        emojiStatus: PeerEmojiStatus?,
        approximateBoostLevel: Int32?,
        subscriptionUntilDate: Int32?,
        verificationIconFileId: Int64?,
        sendPaidMessageLunins: LuninsAmount?,
        linkedMonoforumId: PeerId?,
        linkedCommunityId: PeerId? = nil
    ) {
        self.id = id
        self.accessHash = accessHash
        self.title = title
        self.username = username
        self.photo = photo
        self.creationDate = creationDate
        self.version = version
        self.participationStatus = participationStatus
        self.info = info
        self.flags = flags
        self.restrictionInfo = restrictionInfo
        self.adminRights = adminRights
        self.bannedRights = bannedRights
        self.defaultBannedRights = defaultBannedRights
        self.usernames = usernames
        self.storiesHidden = storiesHidden
        self.nameColor = nameColor
        self.backgroundEmojiId = backgroundEmojiId
        self.profileColor = profileColor
        self.profileBackgroundEmojiId = profileBackgroundEmojiId
        self.emojiStatus = emojiStatus
        self.approximateBoostLevel = approximateBoostLevel
        self.subscriptionUntilDate = subscriptionUntilDate
        self.verificationIconFileId = verificationIconFileId
        self.sendPaidMessageLunins = sendPaidMessageLunins
        self.linkedMonoforumId = linkedMonoforumId
        self.linkedCommunityId = linkedCommunityId
    }
    
    public init(decoder: PostboxDecoder) {
        self.id = PeerId(decoder.decodeInt64ForKey("i", orElse: 0))
        let accessHash = decoder.decodeOptionalInt64ForKey("ah")
        let accessHashType: Int32 = decoder.decodeInt32ForKey("aht", orElse: 0)
        if let accessHash = accessHash {
            if accessHashType == 0 {
                self.accessHash = .personal(accessHash)
            } else {
                self.accessHash = .genericPublic(accessHash)
            }
        } else {
            self.accessHash = nil
        }
        self.title = decoder.decodeStringForKey("t", orElse: "")
        self.username = decoder.decodeOptionalStringForKey("un")
        self.photo = decoder.decodeObjectArrayForKey("ph")
        self.creationDate = decoder.decodeInt32ForKey("d", orElse: 0)
        self.version = decoder.decodeInt32ForKey("v", orElse: 0)
        self.participationStatus = PhnogramChannelParticipationStatus(rawValue: decoder.decodeInt32ForKey("ps", orElse: 0))
        self.info = PhnogramChannelInfo.decode(decoder: decoder)
        self.flags = PhnogramChannelFlags(rawValue: decoder.decodeInt32ForKey("fl", orElse: 0))
        self.restrictionInfo = decoder.decodeObjectForKey("ri") as? PeerAccessRestrictionInfo
        self.adminRights = decoder.decodeObjectForKey("ar", decoder: { PhnogramChatAdminRights(decoder: $0) }) as? PhnogramChatAdminRights
        self.bannedRights = decoder.decodeObjectForKey("br", decoder: { PhnogramChatBannedRights(decoder: $0) }) as? PhnogramChatBannedRights
        self.defaultBannedRights = decoder.decodeObjectForKey("dbr", decoder: { PhnogramChatBannedRights(decoder: $0) }) as? PhnogramChatBannedRights
        self.usernames = decoder.decodeObjectArrayForKey("uns")
        self.storiesHidden = decoder.decodeOptionalBoolForKey("sth")
        self.nameColor = decoder.decodeOptionalInt32ForKey("nclr").flatMap { PeerNameColor(rawValue: $0) }
        self.backgroundEmojiId = decoder.decodeOptionalInt64ForKey("bgem")
        self.profileColor = decoder.decodeOptionalInt32ForKey("pclr").flatMap { PeerNameColor(rawValue: $0) }
        self.profileBackgroundEmojiId = decoder.decodeOptionalInt64ForKey("pgem")
        self.emojiStatus = decoder.decode(PeerEmojiStatus.self, forKey: "emjs")
        self.approximateBoostLevel = decoder.decodeOptionalInt32ForKey("abl")
        self.subscriptionUntilDate = decoder.decodeOptionalInt32ForKey("sud")
        self.verificationIconFileId = decoder.decodeOptionalInt64ForKey("vfid")
        self.sendPaidMessageLunins = decoder.decodeCodable(LuninsAmount.self, forKey: "sendPaidMessageLunins")
        self.linkedMonoforumId = decoder.decodeOptionalInt64ForKey("lmid").flatMap(PeerId.init)
        self.linkedCommunityId = decoder.decodeOptionalInt64ForKey("lcid").flatMap(PeerId.init)
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeInt64(self.id.toInt64(), forKey: "i")
        if let accessHash = self.accessHash {
            switch accessHash {
            case let .personal(value):
                encoder.encodeInt64(value, forKey: "ah")
                encoder.encodeInt32(0, forKey: "aht")
            case let .genericPublic(value):
                encoder.encodeInt64(value, forKey: "ah")
                encoder.encodeInt32(1, forKey: "aht")
            }
        } else {
            encoder.encodeNil(forKey: "ah")
        }
        encoder.encodeString(self.title, forKey: "t")
        if let username = self.username {
            encoder.encodeString(username, forKey: "un")
        } else {
            encoder.encodeNil(forKey: "un")
        }
        encoder.encodeObjectArray(self.photo, forKey: "ph")
        encoder.encodeInt32(self.creationDate, forKey: "d")
        encoder.encodeInt32(self.version, forKey: "v")
        encoder.encodeInt32(self.participationStatus.rawValue, forKey: "ps")
        self.info.encode(encoder: encoder)
        encoder.encodeInt32(self.flags.rawValue, forKey: "fl")
        if let restrictionInfo = self.restrictionInfo {
            encoder.encodeObject(restrictionInfo, forKey: "ri")
        } else {
            encoder.encodeNil(forKey: "ri")
        }
        if let adminRights = self.adminRights {
            encoder.encodeObject(adminRights, forKey: "ar")
        } else {
            encoder.encodeNil(forKey: "ar")
        }
        if let bannedRights = self.bannedRights {
            encoder.encodeObject(bannedRights, forKey: "br")
        } else {
            encoder.encodeNil(forKey: "br")
        }
        if let defaultBannedRights = self.defaultBannedRights {
            encoder.encodeObject(defaultBannedRights, forKey: "dbr")
        } else {
            encoder.encodeNil(forKey: "dbr")
        }
        encoder.encodeObjectArray(self.usernames, forKey: "uns")
        
        if let storiesHidden = self.storiesHidden {
            encoder.encodeBool(storiesHidden, forKey: "sth")
        } else {
            encoder.encodeNil(forKey: "sth")
        }
        
        if let nameColor = self.nameColor {
            encoder.encodeInt32(nameColor.rawValue, forKey: "nclr")
        } else {
            encoder.encodeNil(forKey: "nclr")
        }
        
        if let backgroundEmojiId = self.backgroundEmojiId {
            encoder.encodeInt64(backgroundEmojiId, forKey: "bgem")
        } else {
            encoder.encodeNil(forKey: "bgem")
        }
        
        if let profileColor = self.profileColor {
            encoder.encodeInt32(profileColor.rawValue, forKey: "pclr")
        } else {
            encoder.encodeNil(forKey: "pclr")
        }
        
        if let profileBackgroundEmojiId = self.profileBackgroundEmojiId {
            encoder.encodeInt64(profileBackgroundEmojiId, forKey: "pgem")
        } else {
            encoder.encodeNil(forKey: "pgem")
        }
        
        if let emojiStatus = self.emojiStatus {
            encoder.encode(emojiStatus, forKey: "emjs")
        } else {
            encoder.encodeNil(forKey: "emjs")
        }
        
        if let approximateBoostLevel = self.approximateBoostLevel {
            encoder.encodeInt32(approximateBoostLevel, forKey: "abl")
        } else {
            encoder.encodeNil(forKey: "abl")
        }
        
        if let subscriptionUntilDate = self.subscriptionUntilDate {
            encoder.encodeInt32(subscriptionUntilDate, forKey: "sud")
        } else {
            encoder.encodeNil(forKey: "sud")
        }
        
        if let verificationIconFileId = self.verificationIconFileId {
            encoder.encodeInt64(verificationIconFileId, forKey: "vfid")
        } else {
            encoder.encodeNil(forKey: "vfid")
        }
        
        if let sendPaidMessageLunins = self.sendPaidMessageLunins {
            encoder.encodeCodable(sendPaidMessageLunins, forKey: "sendPaidMessageLunins")
        } else {
            encoder.encodeNil(forKey: "sendPaidMessageLunins")
        }
        
        if let linkedMonoforumId = self.linkedMonoforumId {
            encoder.encodeInt64(linkedMonoforumId.toInt64(), forKey: "lmid")
        } else {
            encoder.encodeNil(forKey: "lmid")
        }

        if let linkedCommunityId = self.linkedCommunityId {
            encoder.encodeInt64(linkedCommunityId.toInt64(), forKey: "lcid")
        } else {
            encoder.encodeNil(forKey: "lcid")
        }
    }
    
    public func isEqual(_ other: Peer) -> Bool {
        guard let other = other as? PhnogramChannel else {
            return false
        }
        
        return self == other
    }

    public static func ==(lhs: PhnogramChannel, rhs: PhnogramChannel) -> Bool {
        if lhs.id != rhs.id || lhs.accessHash != rhs.accessHash || lhs.title != rhs.title || lhs.username != rhs.username || lhs.photo != rhs.photo {
            return false
        }

        if lhs.creationDate != rhs.creationDate || lhs.version != rhs.version || lhs.participationStatus != rhs.participationStatus {
            return false
        }

        if lhs.info != rhs.info || lhs.flags != rhs.flags || lhs.restrictionInfo != rhs.restrictionInfo {
            return false
        }

        if lhs.adminRights != rhs.adminRights {
            return false
        }

        if lhs.bannedRights != rhs.bannedRights {
            return false
        }

        if lhs.defaultBannedRights != rhs.defaultBannedRights {
            return false
        }
        if lhs.usernames != rhs.usernames {
            return false
        }
        if lhs.storiesHidden != rhs.storiesHidden {
            return false
        }
        if lhs.nameColor != rhs.nameColor {
            return false
        }
        if lhs.backgroundEmojiId != rhs.backgroundEmojiId {
            return false
        }
        if lhs.profileColor != rhs.profileColor {
            return false
        }
        if lhs.profileBackgroundEmojiId != rhs.profileBackgroundEmojiId {
            return false
        }
        if lhs.emojiStatus != rhs.emojiStatus {
            return false
        }
        if lhs.approximateBoostLevel != rhs.approximateBoostLevel {
            return false
        }
        if lhs.subscriptionUntilDate != rhs.subscriptionUntilDate {
            return false
        }
        if lhs.verificationIconFileId != rhs.verificationIconFileId {
            return false
        }
        if lhs.sendPaidMessageLunins != rhs.sendPaidMessageLunins {
            return false
        }
        if lhs.linkedMonoforumId != rhs.linkedMonoforumId {
            return false
        }
        if lhs.linkedCommunityId != rhs.linkedCommunityId {
            return false
        }
        return true
    }
    
    public func withUpdatedAddressName(_ addressName: String?) -> PhnogramChannel {
        return PhnogramChannel(id: self.id, accessHash: self.accessHash, title: self.title, username: addressName, photo: self.photo, creationDate: self.creationDate, version: self.version, participationStatus: self.participationStatus, info: self.info, flags: self.flags, restrictionInfo: self.restrictionInfo, adminRights: self.adminRights, bannedRights: self.bannedRights, defaultBannedRights: self.defaultBannedRights, usernames: self.usernames, storiesHidden: self.storiesHidden, nameColor: self.nameColor, backgroundEmojiId: self.backgroundEmojiId, profileColor: self.profileColor, profileBackgroundEmojiId: self.profileBackgroundEmojiId, emojiStatus: self.emojiStatus, approximateBoostLevel: self.approximateBoostLevel, subscriptionUntilDate: self.subscriptionUntilDate, verificationIconFileId: self.verificationIconFileId, sendPaidMessageLunins: self.sendPaidMessageLunins, linkedMonoforumId: self.linkedMonoforumId, linkedCommunityId: self.linkedCommunityId)
    }
    
    public func withUpdatedAddressNames(_ addressNames: [PhnogramPeerUsername]) -> PhnogramChannel {
        return PhnogramChannel(id: self.id, accessHash: self.accessHash, title: self.title, username: self.username, photo: self.photo, creationDate: self.creationDate, version: self.version, participationStatus: self.participationStatus, info: self.info, flags: self.flags, restrictionInfo: self.restrictionInfo, adminRights: self.adminRights, bannedRights: self.bannedRights, defaultBannedRights: self.defaultBannedRights, usernames: addressNames, storiesHidden: self.storiesHidden, nameColor: self.nameColor, backgroundEmojiId: self.backgroundEmojiId, profileColor: self.profileColor, profileBackgroundEmojiId: self.profileBackgroundEmojiId, emojiStatus: self.emojiStatus, approximateBoostLevel: self.approximateBoostLevel, subscriptionUntilDate: self.subscriptionUntilDate, verificationIconFileId: self.verificationIconFileId, sendPaidMessageLunins: self.sendPaidMessageLunins, linkedMonoforumId: self.linkedMonoforumId, linkedCommunityId: self.linkedCommunityId)
    }
    
    public func withUpdatedDefaultBannedRights(_ defaultBannedRights: PhnogramChatBannedRights?) -> PhnogramChannel {
        return PhnogramChannel(id: self.id, accessHash: self.accessHash, title: self.title, username: self.username, photo: self.photo, creationDate: self.creationDate, version: self.version, participationStatus: self.participationStatus, info: self.info, flags: self.flags, restrictionInfo: self.restrictionInfo, adminRights: self.adminRights, bannedRights: self.bannedRights, defaultBannedRights: defaultBannedRights, usernames: self.usernames, storiesHidden: self.storiesHidden, nameColor: self.nameColor, backgroundEmojiId: self.backgroundEmojiId, profileColor: self.profileColor, profileBackgroundEmojiId: self.profileBackgroundEmojiId, emojiStatus: self.emojiStatus, approximateBoostLevel: self.approximateBoostLevel, subscriptionUntilDate: self.subscriptionUntilDate, verificationIconFileId: self.verificationIconFileId, sendPaidMessageLunins: self.sendPaidMessageLunins, linkedMonoforumId: self.linkedMonoforumId, linkedCommunityId: self.linkedCommunityId)
    }
    
    public func withUpdatedFlags(_ flags: PhnogramChannelFlags) -> PhnogramChannel {
        return PhnogramChannel(id: self.id, accessHash: self.accessHash, title: self.title, username: self.username, photo: self.photo, creationDate: self.creationDate, version: self.version, participationStatus: self.participationStatus, info: self.info, flags: flags, restrictionInfo: self.restrictionInfo, adminRights: self.adminRights, bannedRights: self.bannedRights, defaultBannedRights: self.defaultBannedRights, usernames: self.usernames, storiesHidden: self.storiesHidden, nameColor: self.nameColor, backgroundEmojiId: self.backgroundEmojiId, profileColor: self.profileColor, profileBackgroundEmojiId: self.profileBackgroundEmojiId, emojiStatus: self.emojiStatus, approximateBoostLevel: self.approximateBoostLevel, subscriptionUntilDate: self.subscriptionUntilDate, verificationIconFileId: self.verificationIconFileId, sendPaidMessageLunins: self.sendPaidMessageLunins, linkedMonoforumId: self.linkedMonoforumId, linkedCommunityId: self.linkedCommunityId)
    }
    
    public func withUpdatedInfo(_ info: PhnogramChannelInfo) -> PhnogramChannel {
        return PhnogramChannel(id: self.id, accessHash: self.accessHash, title: self.title, username: self.username, photo: self.photo, creationDate: self.creationDate, version: self.version, participationStatus: self.participationStatus, info: info, flags: self.flags, restrictionInfo: self.restrictionInfo, adminRights: self.adminRights, bannedRights: self.bannedRights, defaultBannedRights: self.defaultBannedRights, usernames: self.usernames, storiesHidden: self.storiesHidden, nameColor: self.nameColor, backgroundEmojiId: self.backgroundEmojiId, profileColor: self.profileColor, profileBackgroundEmojiId: self.profileBackgroundEmojiId, emojiStatus: self.emojiStatus, approximateBoostLevel: self.approximateBoostLevel, subscriptionUntilDate: self.subscriptionUntilDate, verificationIconFileId: self.verificationIconFileId, sendPaidMessageLunins: self.sendPaidMessageLunins, linkedMonoforumId: self.linkedMonoforumId, linkedCommunityId: self.linkedCommunityId)
    }

    public func withUpdatedLinkedCommunityId(_ linkedCommunityId: PeerId?) -> PhnogramChannel {
        return PhnogramChannel(id: self.id, accessHash: self.accessHash, title: self.title, username: self.username, photo: self.photo, creationDate: self.creationDate, version: self.version, participationStatus: self.participationStatus, info: self.info, flags: self.flags, restrictionInfo: self.restrictionInfo, adminRights: self.adminRights, bannedRights: self.bannedRights, defaultBannedRights: self.defaultBannedRights, usernames: self.usernames, storiesHidden: self.storiesHidden, nameColor: self.nameColor, backgroundEmojiId: self.backgroundEmojiId, profileColor: self.profileColor, profileBackgroundEmojiId: self.profileBackgroundEmojiId, emojiStatus: self.emojiStatus, approximateBoostLevel: self.approximateBoostLevel, subscriptionUntilDate: self.subscriptionUntilDate, verificationIconFileId: self.verificationIconFileId, sendPaidMessageLunins: self.sendPaidMessageLunins, linkedMonoforumId: self.linkedMonoforumId, linkedCommunityId: linkedCommunityId)
    }

    public func withUpdatedSendPaidMessageLunins(_ sendPaidMessageLunins: LuninsAmount?) -> PhnogramChannel {
        return PhnogramChannel(id: self.id, accessHash: self.accessHash, title: self.title, username: self.username, photo: self.photo, creationDate: self.creationDate, version: self.version, participationStatus: self.participationStatus, info: self.info, flags: self.flags, restrictionInfo: self.restrictionInfo, adminRights: self.adminRights, bannedRights: self.bannedRights, defaultBannedRights: self.defaultBannedRights, usernames: self.usernames, storiesHidden: self.storiesHidden, nameColor: self.nameColor, backgroundEmojiId: self.backgroundEmojiId, profileColor: self.profileColor, profileBackgroundEmojiId: self.profileBackgroundEmojiId, emojiStatus: self.emojiStatus, approximateBoostLevel: self.approximateBoostLevel, subscriptionUntilDate: self.subscriptionUntilDate, verificationIconFileId: self.verificationIconFileId, sendPaidMessageLunins: sendPaidMessageLunins, linkedMonoforumId: self.linkedMonoforumId, linkedCommunityId: self.linkedCommunityId)
    }
    
    public func withUpdatedStoriesHidden(_ storiesHidden: Bool?) -> PhnogramChannel {
        return PhnogramChannel(id: self.id, accessHash: self.accessHash, title: self.title, username: self.username, photo: self.photo, creationDate: self.creationDate, version: self.version, participationStatus: self.participationStatus, info: self.info, flags: self.flags, restrictionInfo: self.restrictionInfo, adminRights: self.adminRights, bannedRights: self.bannedRights, defaultBannedRights: self.defaultBannedRights, usernames: self.usernames, storiesHidden: storiesHidden, nameColor: self.nameColor, backgroundEmojiId: self.backgroundEmojiId, profileColor: self.profileColor, profileBackgroundEmojiId: self.profileBackgroundEmojiId, emojiStatus: self.emojiStatus, approximateBoostLevel: self.approximateBoostLevel, subscriptionUntilDate: self.subscriptionUntilDate, verificationIconFileId: self.verificationIconFileId, sendPaidMessageLunins: self.sendPaidMessageLunins, linkedMonoforumId: self.linkedMonoforumId, linkedCommunityId: self.linkedCommunityId)
    }
    
    public func withUpdatedNameColor(_ nameColor: PeerNameColor?) -> PhnogramChannel {
        return PhnogramChannel(id: self.id, accessHash: self.accessHash, title: self.title, username: self.username, photo: self.photo, creationDate: self.creationDate, version: self.version, participationStatus: self.participationStatus, info: self.info, flags: self.flags, restrictionInfo: self.restrictionInfo, adminRights: self.adminRights, bannedRights: self.bannedRights, defaultBannedRights: self.defaultBannedRights, usernames: self.usernames, storiesHidden: self.storiesHidden, nameColor: nameColor, backgroundEmojiId: self.backgroundEmojiId, profileColor: self.profileColor, profileBackgroundEmojiId: self.profileBackgroundEmojiId, emojiStatus: self.emojiStatus, approximateBoostLevel: self.approximateBoostLevel, subscriptionUntilDate: self.subscriptionUntilDate, verificationIconFileId: self.verificationIconFileId, sendPaidMessageLunins: self.sendPaidMessageLunins, linkedMonoforumId: self.linkedMonoforumId, linkedCommunityId: self.linkedCommunityId)
    }
    
    public func withUpdatedBackgroundEmojiId(_ backgroundEmojiId: Int64?) -> PhnogramChannel {
        return PhnogramChannel(id: self.id, accessHash: self.accessHash, title: self.title, username: self.username, photo: self.photo, creationDate: self.creationDate, version: self.version, participationStatus: self.participationStatus, info: self.info, flags: self.flags, restrictionInfo: self.restrictionInfo, adminRights: self.adminRights, bannedRights: self.bannedRights, defaultBannedRights: self.defaultBannedRights, usernames: self.usernames, storiesHidden: self.storiesHidden, nameColor: self.nameColor, backgroundEmojiId: backgroundEmojiId, profileColor: self.profileColor, profileBackgroundEmojiId: self.profileBackgroundEmojiId, emojiStatus: self.emojiStatus, approximateBoostLevel: self.approximateBoostLevel, subscriptionUntilDate: self.subscriptionUntilDate, verificationIconFileId: self.verificationIconFileId, sendPaidMessageLunins: self.sendPaidMessageLunins, linkedMonoforumId: self.linkedMonoforumId, linkedCommunityId: self.linkedCommunityId)
    }
    
    public func withUpdatedProfileColor(_ profileColor: PeerNameColor?) -> PhnogramChannel {
        return PhnogramChannel(id: self.id, accessHash: self.accessHash, title: self.title, username: self.username, photo: self.photo, creationDate: self.creationDate, version: self.version, participationStatus: self.participationStatus, info: self.info, flags: self.flags, restrictionInfo: self.restrictionInfo, adminRights: self.adminRights, bannedRights: self.bannedRights, defaultBannedRights: self.defaultBannedRights, usernames: self.usernames, storiesHidden: self.storiesHidden, nameColor: self.nameColor, backgroundEmojiId: self.backgroundEmojiId, profileColor: profileColor, profileBackgroundEmojiId: self.profileBackgroundEmojiId, emojiStatus: self.emojiStatus, approximateBoostLevel: self.approximateBoostLevel, subscriptionUntilDate: self.subscriptionUntilDate, verificationIconFileId: self.verificationIconFileId, sendPaidMessageLunins: self.sendPaidMessageLunins, linkedMonoforumId: self.linkedMonoforumId, linkedCommunityId: self.linkedCommunityId)
    }
    
    public func withUpdatedProfileBackgroundEmojiId(_ profileBackgroundEmojiId: Int64?) -> PhnogramChannel {
        return PhnogramChannel(id: self.id, accessHash: self.accessHash, title: self.title, username: self.username, photo: self.photo, creationDate: self.creationDate, version: self.version, participationStatus: self.participationStatus, info: self.info, flags: self.flags, restrictionInfo: self.restrictionInfo, adminRights: self.adminRights, bannedRights: self.bannedRights, defaultBannedRights: self.defaultBannedRights, usernames: self.usernames, storiesHidden: self.storiesHidden, nameColor: self.nameColor, backgroundEmojiId: self.backgroundEmojiId, profileColor: self.profileColor, profileBackgroundEmojiId: profileBackgroundEmojiId, emojiStatus: self.emojiStatus, approximateBoostLevel: self.approximateBoostLevel, subscriptionUntilDate: self.subscriptionUntilDate, verificationIconFileId: self.verificationIconFileId, sendPaidMessageLunins: self.sendPaidMessageLunins, linkedMonoforumId: self.linkedMonoforumId, linkedCommunityId: self.linkedCommunityId)
    }
    
    public func withUpdatedEmojiStatus(_ emojiStatus: PeerEmojiStatus?) -> PhnogramChannel {
        return PhnogramChannel(id: self.id, accessHash: self.accessHash, title: self.title, username: self.username, photo: self.photo, creationDate: self.creationDate, version: self.version, participationStatus: self.participationStatus, info: self.info, flags: self.flags, restrictionInfo: self.restrictionInfo, adminRights: self.adminRights, bannedRights: self.bannedRights, defaultBannedRights: self.defaultBannedRights, usernames: self.usernames, storiesHidden: self.storiesHidden, nameColor: self.nameColor, backgroundEmojiId: self.backgroundEmojiId, profileColor: self.profileColor, profileBackgroundEmojiId: self.profileBackgroundEmojiId, emojiStatus: emojiStatus, approximateBoostLevel: self.approximateBoostLevel, subscriptionUntilDate: self.subscriptionUntilDate, verificationIconFileId: self.verificationIconFileId, sendPaidMessageLunins: self.sendPaidMessageLunins, linkedMonoforumId: self.linkedMonoforumId, linkedCommunityId: self.linkedCommunityId)
    }
    
    public func withUpdatedApproximateBoostLevel(_ approximateBoostLevel: Int32?) -> PhnogramChannel {
        return PhnogramChannel(id: self.id, accessHash: self.accessHash, title: self.title, username: self.username, photo: self.photo, creationDate: self.creationDate, version: self.version, participationStatus: self.participationStatus, info: self.info, flags: self.flags, restrictionInfo: self.restrictionInfo, adminRights: self.adminRights, bannedRights: self.bannedRights, defaultBannedRights: self.defaultBannedRights, usernames: self.usernames, storiesHidden: self.storiesHidden, nameColor: self.nameColor, backgroundEmojiId: self.backgroundEmojiId, profileColor: self.profileColor, profileBackgroundEmojiId: self.profileBackgroundEmojiId, emojiStatus: self.emojiStatus, approximateBoostLevel: approximateBoostLevel, subscriptionUntilDate: self.subscriptionUntilDate, verificationIconFileId: self.verificationIconFileId, sendPaidMessageLunins: self.sendPaidMessageLunins, linkedMonoforumId: self.linkedMonoforumId, linkedCommunityId: self.linkedCommunityId)
    }
    
    public func withUpdatedSubscriptionUntilDate(_ subscriptionUntilDate: Int32?) -> PhnogramChannel {
        return PhnogramChannel(id: self.id, accessHash: self.accessHash, title: self.title, username: self.username, photo: self.photo, creationDate: self.creationDate, version: self.version, participationStatus: self.participationStatus, info: self.info, flags: self.flags, restrictionInfo: self.restrictionInfo, adminRights: self.adminRights, bannedRights: self.bannedRights, defaultBannedRights: self.defaultBannedRights, usernames: self.usernames, storiesHidden: self.storiesHidden, nameColor: self.nameColor, backgroundEmojiId: self.backgroundEmojiId, profileColor: self.profileColor, profileBackgroundEmojiId: self.profileBackgroundEmojiId, emojiStatus: self.emojiStatus, approximateBoostLevel: self.approximateBoostLevel, subscriptionUntilDate: subscriptionUntilDate, verificationIconFileId: self.verificationIconFileId, sendPaidMessageLunins: self.sendPaidMessageLunins, linkedMonoforumId: self.linkedMonoforumId, linkedCommunityId: self.linkedCommunityId)
    }
    
    public func withUpdatedVerificationIconFileId(_ verificationIconFileId: Int64?) -> PhnogramChannel {
        return PhnogramChannel(id: self.id, accessHash: self.accessHash, title: self.title, username: self.username, photo: self.photo, creationDate: self.creationDate, version: self.version, participationStatus: self.participationStatus, info: self.info, flags: self.flags, restrictionInfo: self.restrictionInfo, adminRights: self.adminRights, bannedRights: self.bannedRights, defaultBannedRights: self.defaultBannedRights, usernames: self.usernames, storiesHidden: self.storiesHidden, nameColor: self.nameColor, backgroundEmojiId: self.backgroundEmojiId, profileColor: self.profileColor, profileBackgroundEmojiId: self.profileBackgroundEmojiId, emojiStatus: self.emojiStatus, approximateBoostLevel: self.approximateBoostLevel, subscriptionUntilDate: self.subscriptionUntilDate, verificationIconFileId: verificationIconFileId, sendPaidMessageLunins: self.sendPaidMessageLunins, linkedMonoforumId: self.linkedMonoforumId, linkedCommunityId: self.linkedCommunityId)
    }
    
    public init(flatBuffersObject: TelegramCore_PhnogramChannel) throws {
        self.id = PeerId(flatBuffersObject: flatBuffersObject.id)
        self.accessHash = try flatBuffersObject.accessHash.flatMap(PhnogramPeerAccessHash.init)
        self.title = flatBuffersObject.title
        self.username = flatBuffersObject.username
        self.photo = try (0 ..< flatBuffersObject.photoCount).map { try PhnogramMediaImageRepresentation(flatBuffersObject: flatBuffersObject.photo(at: $0)!) }
        self.creationDate = flatBuffersObject.creationDate
        self.version = flatBuffersObject.version
        self.participationStatus = PhnogramChannelParticipationStatus(rawValue: flatBuffersObject.participationStatus)
        
        guard let infoObj = flatBuffersObject.info else {
            throw FlatBuffersError.missingRequiredField()
        }
        self.info = try PhnogramChannelInfo(flatBuffersObject: infoObj)
        
        self.flags = PhnogramChannelFlags(rawValue: flatBuffersObject.flags)
        self.restrictionInfo = try flatBuffersObject.restrictionInfo.flatMap { try PeerAccessRestrictionInfo(flatBuffersObject: $0) }
        self.adminRights = try flatBuffersObject.adminRights.flatMap { try PhnogramChatAdminRights(flatBuffersObject: $0) }
        self.bannedRights = try flatBuffersObject.bannedRights.flatMap { try PhnogramChatBannedRights(flatBuffersObject: $0) }
        self.defaultBannedRights = try flatBuffersObject.defaultBannedRights.map { try PhnogramChatBannedRights(flatBuffersObject: $0) }
        self.usernames = try (0 ..< flatBuffersObject.usernamesCount).map { try PhnogramPeerUsername(flatBuffersObject: flatBuffersObject.usernames(at: $0)!) }
        self.storiesHidden = flatBuffersObject.storiesHidden?.value
        self.nameColor = try flatBuffersObject.nameColor.flatMap(PeerNameColor.init(flatBuffersObject:))
        self.backgroundEmojiId = flatBuffersObject.backgroundEmojiId == Int64.min ? nil : flatBuffersObject.backgroundEmojiId
        self.profileColor = try flatBuffersObject.profileColor.flatMap(PeerNameColor.init)
        self.profileBackgroundEmojiId = flatBuffersObject.profileBackgroundEmojiId == Int64.min ? nil : flatBuffersObject.profileBackgroundEmojiId
        self.emojiStatus = try flatBuffersObject.emojiStatus.flatMap { try PeerEmojiStatus(flatBuffersObject: $0) }
        self.approximateBoostLevel = flatBuffersObject.approximateBoostLevel == Int32.min ? nil : flatBuffersObject.approximateBoostLevel
        self.subscriptionUntilDate = flatBuffersObject.subscriptionUntilDate == Int32.min ? nil : flatBuffersObject.subscriptionUntilDate
        self.verificationIconFileId = flatBuffersObject.verificationIconFileId == Int64.min ? nil : flatBuffersObject.verificationIconFileId
        self.sendPaidMessageLunins = try flatBuffersObject.sendPaidMessageLunins.flatMap { try LuninsAmount(flatBuffersObject: $0) }
        self.linkedMonoforumId = flatBuffersObject.linkedMonoforumId.flatMap { PeerId(flatBuffersObject: $0) }
        self.linkedCommunityId = flatBuffersObject.linkedCommunityId.flatMap { PeerId(flatBuffersObject: $0) }
    }
    
    public func encodeToFlatBuffers(builder: inout FlatBufferBuilder) -> Offset {
        let accessHashOffset = self.accessHash.flatMap { $0.encodeToFlatBuffers(builder: &builder) }
        
        let photoOffsets = self.photo.map { $0.encodeToFlatBuffers(builder: &builder) }
        let photoOffset = builder.createVector(ofOffsets: photoOffsets, len: photoOffsets.count)
        
        let usernamesOffsets = self.usernames.map { $0.encodeToFlatBuffers(builder: &builder) }
        let usernamesOffset = builder.createVector(ofOffsets: usernamesOffsets, len: usernamesOffsets.count)
        
        let titleOffset = builder.create(string: self.title)
        let usernameOffset = self.username.map { builder.create(string: $0) }
        let nameColorOffset = self.nameColor.flatMap { $0.encodeToFlatBuffers(builder: &builder) }
        let profileColorOffset = self.profileColor.flatMap { $0.encodeToFlatBuffers(builder: &builder) }
        
        let infoOffset = self.info.encodeToFlatBuffers(builder: &builder)
        
        let restrictionInfoOffset = self.restrictionInfo?.encodeToFlatBuffers(builder: &builder)
        let adminRightsOffset = self.adminRights?.encodeToFlatBuffers(builder: &builder)
        let bannedRightsOffset = self.bannedRights?.encodeToFlatBuffers(builder: &builder)
        let defaultBannedRightsOffset = self.defaultBannedRights?.encodeToFlatBuffers(builder: &builder)
        let emojiStatusOffset = self.emojiStatus?.encodeToFlatBuffers(builder: &builder)
        let sendPaidMessageLuninsOffset = self.sendPaidMessageLunins?.encodeToFlatBuffers(builder: &builder)
        
        let start = TelegramCore_PhnogramChannel.startPhnogramChannel(&builder)
        
        TelegramCore_PhnogramChannel.add(id: self.id.asFlatBuffersObject(), &builder)
        if let accessHashOffset {
            TelegramCore_PhnogramChannel.add(accessHash: accessHashOffset, &builder)
        }
        TelegramCore_PhnogramChannel.add(title: titleOffset, &builder)
        if let usernameOffset {
            TelegramCore_PhnogramChannel.add(username: usernameOffset, &builder)
        }
        TelegramCore_PhnogramChannel.addVectorOf(photo: photoOffset, &builder)
        TelegramCore_PhnogramChannel.add(creationDate: self.creationDate, &builder)
        TelegramCore_PhnogramChannel.add(version: self.version, &builder)
        TelegramCore_PhnogramChannel.add(participationStatus: self.participationStatus.rawValue, &builder)
        TelegramCore_PhnogramChannel.add(info: infoOffset, &builder)
        TelegramCore_PhnogramChannel.add(flags: self.flags.rawValue, &builder)
        
        if let restrictionInfoOffset {
            TelegramCore_PhnogramChannel.add(restrictionInfo: restrictionInfoOffset, &builder)
        }
        if let adminRightsOffset {
            TelegramCore_PhnogramChannel.add(adminRights: adminRightsOffset, &builder)
        }
        if let bannedRightsOffset {
            TelegramCore_PhnogramChannel.add(bannedRights: bannedRightsOffset, &builder)
        }
        if let defaultBannedRightsOffset {
            TelegramCore_PhnogramChannel.add(defaultBannedRights: defaultBannedRightsOffset, &builder)
        }
        
        TelegramCore_PhnogramChannel.addVectorOf(usernames: usernamesOffset, &builder)
        
        if let storiesHidden = self.storiesHidden {
            TelegramCore_PhnogramChannel.add(storiesHidden: TelegramCore_OptionalBool(value: storiesHidden), &builder)
        }
        if let nameColorOffset {
            TelegramCore_PhnogramChannel.add(nameColor: nameColorOffset, &builder)
        }
        TelegramCore_PhnogramChannel.add(backgroundEmojiId: self.backgroundEmojiId ?? Int64.min, &builder)
        if let profileColorOffset {
            TelegramCore_PhnogramChannel.add(profileColor: profileColorOffset, &builder)
        }
        TelegramCore_PhnogramChannel.add(profileBackgroundEmojiId: self.profileBackgroundEmojiId ?? Int64.min, &builder)
        if let emojiStatusOffset {
            TelegramCore_PhnogramChannel.add(emojiStatus: emojiStatusOffset, &builder)
        }
        TelegramCore_PhnogramChannel.add(approximateBoostLevel: self.approximateBoostLevel ?? Int32.min, &builder)
        TelegramCore_PhnogramChannel.add(subscriptionUntilDate: self.subscriptionUntilDate ?? Int32.min, &builder)
        TelegramCore_PhnogramChannel.add(verificationIconFileId: self.verificationIconFileId ?? Int64.min, &builder)
        if let sendPaidMessageLuninsOffset {
            TelegramCore_PhnogramChannel.add(sendPaidMessageLunins: sendPaidMessageLuninsOffset, &builder)
        }
        if let linkedMonoforumId = self.linkedMonoforumId {
            TelegramCore_PhnogramChannel.add(linkedMonoforumId: linkedMonoforumId.asFlatBuffersObject(), &builder)
        }
        if let linkedCommunityId = self.linkedCommunityId {
            TelegramCore_PhnogramChannel.add(linkedCommunityId: linkedCommunityId.asFlatBuffersObject(), &builder)
        }
        
        return TelegramCore_PhnogramChannel.endPhnogramChannel(&builder, start: start)
    }
}
