import Postbox
import FlatBuffers
import FlatSerialization

public enum PhnogramGroupRole: Equatable, PostboxCoding {
    case creator(rank: String?)
    case admin(PhnogramChatAdminRights, rank: String?)
    case member
    
    public init(decoder: PostboxDecoder) {
        switch decoder.decodeInt32ForKey("_v", orElse: 0) {
            case 0:
                self = .creator(rank: decoder.decodeOptionalStringForKey("rank"))
            case 1:
                self = .admin(decoder.decodeObjectForKey("r", decoder: { PhnogramChatAdminRights(decoder: $0) }) as! PhnogramChatAdminRights, rank: decoder.decodeOptionalStringForKey("rank"))
            case 2:
                self = .member
            default:
                assertionFailure()
                self = .member
        }
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        switch self {
            case let .creator(rank):
                encoder.encodeInt32(0, forKey: "_v")
                if let rank = rank {
                    encoder.encodeString(rank, forKey: "rank")
                } else {
                    encoder.encodeNil(forKey: "rank")
                }
            case let .admin(rights, rank):
                encoder.encodeInt32(1, forKey: "_v")
                encoder.encodeObject(rights, forKey: "r")
                if let rank = rank {
                    encoder.encodeString(rank, forKey: "rank")
                } else {
                    encoder.encodeNil(forKey: "rank")
                }
            case .member:
                encoder.encodeInt32(2, forKey: "_v")
        }
    }
    
    public init(flatBuffersObject: TelegramCore_PhnogramGroupRole) throws {
        switch flatBuffersObject.valueType {
        case .phnogramgrouproleCreator:
            guard let creator = flatBuffersObject.value(type: TelegramCore_PhnogramGroupRole_Creator.self) else {
                throw FlatBuffersError.missingRequiredField()
            }
            self = .creator(rank: creator.rank)
        case .phnogramgrouproleAdmin:
            guard let admin = flatBuffersObject.value(type: TelegramCore_PhnogramGroupRole_Admin.self) else {
                throw FlatBuffersError.missingRequiredField()
            }
            self = .admin(try PhnogramChatAdminRights(flatBuffersObject: admin.rights), rank: admin.rank)
        case .phnogramgrouproleMember:
            self = .member
        case .none_:
            throw FlatBuffersError.missingRequiredField()
        }
    }
    
    public func encodeToFlatBuffers(builder: inout FlatBufferBuilder) -> Offset {
        let valueOffset: Offset
        let valueType: TelegramCore_PhnogramGroupRole_Value
        
        switch self {
        case let .creator(rank):
            let rankOffset = rank.map { builder.create(string: $0) }
            let start = TelegramCore_PhnogramGroupRole_Creator.startPhnogramGroupRole_Creator(&builder)
            if let rankOffset {
                TelegramCore_PhnogramGroupRole_Creator.add(rank: rankOffset, &builder)
            }
            valueOffset = TelegramCore_PhnogramGroupRole_Creator.endPhnogramGroupRole_Creator(&builder, start: start)
            valueType = .phnogramgrouproleCreator
        case let .admin(rights, rank):
            let rankOffset = rank.map { builder.create(string: $0) }
            let rightsOffset = rights.encodeToFlatBuffers(builder: &builder)
            
            let start = TelegramCore_PhnogramGroupRole_Admin.startPhnogramGroupRole_Admin(&builder)
            TelegramCore_PhnogramGroupRole_Admin.add(rights: rightsOffset, &builder)
            if let rankOffset {
                TelegramCore_PhnogramGroupRole_Admin.add(rank: rankOffset, &builder)
            }
            valueOffset = TelegramCore_PhnogramGroupRole_Admin.endPhnogramGroupRole_Admin(&builder, start: start)
            valueType = .phnogramgrouproleAdmin
        case .member:
            let start = TelegramCore_PhnogramGroupRole_Member.startPhnogramGroupRole_Member(&builder)
            valueOffset = TelegramCore_PhnogramGroupRole_Member.endPhnogramGroupRole_Member(&builder, start: start)
            valueType = .phnogramgrouproleMember
        }
        
        let start = TelegramCore_PhnogramGroupRole.startPhnogramGroupRole(&builder)
        TelegramCore_PhnogramGroupRole.add(value: valueOffset, &builder)
        TelegramCore_PhnogramGroupRole.add(valueType: valueType, &builder)
        return TelegramCore_PhnogramGroupRole.endPhnogramGroupRole(&builder, start: start)
    }
}

public enum PhnogramGroupMembership: Int32 {
    case Member
    case Left
    case Removed
}

public struct PhnogramGroupFlags: OptionSet {
    public var rawValue: Int32
    
    public init() {
        self.rawValue = 0
    }
    
    public init(rawValue: Int32) {
        self.rawValue = rawValue
    }
    
    public static let deactivated = PhnogramGroupFlags(rawValue: 1 << 1)
    public static let hasVoiceChat = PhnogramGroupFlags(rawValue: 1 << 2)
    public static let hasActiveVoiceChat = PhnogramGroupFlags(rawValue: 1 << 3)
    public static let copyProtectionEnabled = PhnogramGroupFlags(rawValue: 1 << 4)
    public static let customRanksEnabled = PhnogramGroupFlags(rawValue: 1 << 5)
}

public struct PhnogramGroupToChannelMigrationReference: Equatable {
    public let peerId: PeerId
    public let accessHash: Int64
    
    public init(peerId: PeerId, accessHash: Int64) {
        self.peerId = peerId
        self.accessHash = accessHash
    }
    
    public init(flatBuffersObject: TelegramCore_PhnogramGroupToChannelMigrationReference) throws {
        self.peerId = PeerId(flatBuffersObject.peerId)
        self.accessHash = flatBuffersObject.accessHash
    }
    
    public func encodeToFlatBuffers(builder: inout FlatBufferBuilder) -> Offset {
        let start = TelegramCore_PhnogramGroupToChannelMigrationReference.startPhnogramGroupToChannelMigrationReference(&builder)
        TelegramCore_PhnogramGroupToChannelMigrationReference.add(peerId: self.peerId.toInt64(), &builder)
        TelegramCore_PhnogramGroupToChannelMigrationReference.add(accessHash: self.accessHash, &builder)
        return TelegramCore_PhnogramGroupToChannelMigrationReference.endPhnogramGroupToChannelMigrationReference(&builder, start: start)
    }
}

public final class PhnogramGroup: Peer, Equatable {
    public let id: PeerId
    public let title: String
    public let photo: [PhnogramMediaImageRepresentation]
    public let participantCount: Int
    public let role: PhnogramGroupRole
    public let membership: PhnogramGroupMembership
    public let flags: PhnogramGroupFlags
    public let defaultBannedRights: PhnogramChatBannedRights?
    public let migrationReference: PhnogramGroupToChannelMigrationReference?
    public let creationDate: Int32
    public let version: Int
    
    public var indexName: PeerIndexNameRepresentation {
        return .title(title: self.title, addressNames: [])
    }
    
    public var associatedMediaIds: [MediaId]? { return nil }
    
    public let associatedPeerId: PeerId? = nil
    public let notificationSettingsPeerId: PeerId? = nil
    
    public var timeoutAttribute: UInt32? { return nil }
    
    public init(id: PeerId, title: String, photo: [PhnogramMediaImageRepresentation], participantCount: Int, role: PhnogramGroupRole, membership: PhnogramGroupMembership, flags: PhnogramGroupFlags, defaultBannedRights: PhnogramChatBannedRights?, migrationReference: PhnogramGroupToChannelMigrationReference?, creationDate: Int32, version: Int) {
        self.id = id
        self.title = title
        self.photo = photo
        self.participantCount = participantCount
        self.role = role
        self.membership = membership
        self.flags = flags
        self.defaultBannedRights = defaultBannedRights
        self.migrationReference = migrationReference
        self.creationDate = creationDate
        self.version = version
    }
    
    public init(decoder: PostboxDecoder) {
        self.id = PeerId(decoder.decodeInt64ForKey("i", orElse: 0))
        self.title = decoder.decodeStringForKey("t", orElse: "")
        self.photo = decoder.decodeObjectArrayForKey("ph")
        self.participantCount = Int(decoder.decodeInt32ForKey("pc", orElse: 0))
        if let role = decoder.decodeObjectForKey("rv", decoder: { PhnogramGroupRole(decoder: $0) }) as? PhnogramGroupRole {
            self.role = role
        } else if let roleValue = decoder.decodeOptionalInt32ForKey("r"), roleValue == 0 {
            self.role = .creator(rank: nil)
        } else {
            self.role = .member
        }
        self.membership = PhnogramGroupMembership(rawValue: decoder.decodeInt32ForKey("m", orElse: 0))!
        self.flags = PhnogramGroupFlags(rawValue: decoder.decodeInt32ForKey("f", orElse: 0))
        self.defaultBannedRights = decoder.decodeObjectForKey("dbr", decoder: { PhnogramChatBannedRights(decoder: $0) }) as? PhnogramChatBannedRights
        let migrationPeerId: Int64? = decoder.decodeOptionalInt64ForKey("mr.i")
        let migrationAccessHash: Int64? = decoder.decodeOptionalInt64ForKey("mr.a")
        if let migrationPeerId = migrationPeerId, let migrationAccessHash = migrationAccessHash {
            self.migrationReference = PhnogramGroupToChannelMigrationReference(peerId: PeerId(migrationPeerId), accessHash: migrationAccessHash)
        } else {
            self.migrationReference = nil
        }
        self.creationDate = decoder.decodeInt32ForKey("d", orElse: 0)
        self.version = Int(decoder.decodeInt32ForKey("v", orElse: 0))
        
        #if DEBUG && false
        var builder = FlatBufferBuilder(initialSize: 1024)
        let offset = self.encodeToFlatBuffers(builder: &builder)
        builder.finish(offset: offset)
        let serializedData = builder.data
        var byteBuffer = ByteBuffer(data: serializedData)
        let deserializedValue = FlatBuffers_getRoot(byteBuffer: &byteBuffer) as TelegramCore_PhnogramGroup
        let parsedValue = try! PhnogramGroup(flatBuffersObject: deserializedValue)
        assert(self == parsedValue)
        #endif
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeInt64(self.id.toInt64(), forKey: "i")
        encoder.encodeString(self.title, forKey: "t")
        encoder.encodeObjectArray(self.photo, forKey: "ph")
        encoder.encodeInt32(Int32(self.participantCount), forKey: "pc")
        encoder.encodeObject(self.role, forKey: "rv")
        encoder.encodeInt32(self.membership.rawValue, forKey: "m")
        encoder.encodeInt32(self.flags.rawValue, forKey: "f")
        if let defaultBannedRights = self.defaultBannedRights {
            encoder.encodeObject(defaultBannedRights, forKey: "dbr")
        } else {
            encoder.encodeNil(forKey: "dbr")
        }
        if let migrationReference = self.migrationReference {
            encoder.encodeInt64(migrationReference.peerId.toInt64(), forKey: "mr.i")
            encoder.encodeInt64(migrationReference.accessHash, forKey: "mr.a")
        } else {
            encoder.encodeNil(forKey: "mr.i")
            encoder.encodeNil(forKey: "mr.a")
        }
        encoder.encodeInt32(self.creationDate, forKey: "d")
        encoder.encodeInt32(Int32(self.version), forKey: "v")
    }

    public init(flatBuffersObject: TelegramCore_PhnogramGroup) throws {
        self.id = PeerId(flatBuffersObject.id)
        self.title = flatBuffersObject.title
        self.photo = try (0 ..< flatBuffersObject.photoCount).map { try PhnogramMediaImageRepresentation(flatBuffersObject: flatBuffersObject.photo(at: $0)!) }
        self.participantCount = Int(flatBuffersObject.participantCount)
        
        guard let role = flatBuffersObject.role else {
            throw FlatBuffersError.missingRequiredField()
        }
        self.role = try PhnogramGroupRole(flatBuffersObject: role)
        
        self.membership = PhnogramGroupMembership(rawValue: flatBuffersObject.membership)!
        self.flags = PhnogramGroupFlags(rawValue: flatBuffersObject.flags)
        self.defaultBannedRights = try flatBuffersObject.defaultBannedRights.flatMap { try PhnogramChatBannedRights(flatBuffersObject: $0) }
        
        if let migrationReference = flatBuffersObject.migrationReference {
            self.migrationReference = try PhnogramGroupToChannelMigrationReference(flatBuffersObject: migrationReference)
        } else {
            self.migrationReference = nil
        }
        
        self.creationDate = flatBuffersObject.creationDate
        self.version = Int(flatBuffersObject.version)
    }
    
    public func encodeToFlatBuffers(builder: inout FlatBufferBuilder) -> Offset {
        let titleOffset = builder.create(string: self.title)
        
        let photoOffsets = self.photo.map { $0.encodeToFlatBuffers(builder: &builder) }
        let photoOffset = builder.createVector(ofOffsets: photoOffsets, len: photoOffsets.count)
        
        let roleOffset = self.role.encodeToFlatBuffers(builder: &builder)
        let defaultBannedRightsOffset = self.defaultBannedRights?.encodeToFlatBuffers(builder: &builder)
        
        let migrationReferenceOffset = self.migrationReference?.encodeToFlatBuffers(builder: &builder)
        
        let start = TelegramCore_PhnogramGroup.startPhnogramGroup(&builder)
        
        TelegramCore_PhnogramGroup.add(id: self.id.asFlatBuffersObject(), &builder)
        TelegramCore_PhnogramGroup.add(title: titleOffset, &builder)
        TelegramCore_PhnogramGroup.addVectorOf(photo: photoOffset, &builder)
        TelegramCore_PhnogramGroup.add(participantCount: Int32(self.participantCount), &builder)
        TelegramCore_PhnogramGroup.add(role: roleOffset, &builder)
        TelegramCore_PhnogramGroup.add(membership: self.membership.rawValue, &builder)
        TelegramCore_PhnogramGroup.add(flags: self.flags.rawValue, &builder)
        
        if let defaultBannedRightsOffset {
            TelegramCore_PhnogramGroup.add(defaultBannedRights: defaultBannedRightsOffset, &builder)
        }
        if let migrationReferenceOffset {
            TelegramCore_PhnogramGroup.add(migrationReference: migrationReferenceOffset, &builder)
        }
        
        TelegramCore_PhnogramGroup.add(creationDate: self.creationDate, &builder)
        TelegramCore_PhnogramGroup.add(version: Int32(self.version), &builder)
        
        return TelegramCore_PhnogramGroup.endPhnogramGroup(&builder, start: start)
    }
    
    public func isEqual(_ other: Peer) -> Bool {
        if let other = other as? PhnogramGroup {
            return self == other
        } else {
            return false
        }
    }

    public static func ==(lhs: PhnogramGroup, rhs: PhnogramGroup) -> Bool {
        if lhs.id != rhs.id {
            return false
        }
        if lhs.title != rhs.title {
            return false
        }
        if lhs.photo != rhs.photo {
            return false
        }
        if lhs.membership != rhs.membership {
            return false
        }
        if lhs.version != rhs.version {
            return false
        }
        if lhs.participantCount != rhs.participantCount {
            return false
        }
        if lhs.role != rhs.role {
            return false
        }
        if lhs.defaultBannedRights != rhs.defaultBannedRights {
            return false
        }
        if lhs.migrationReference != rhs.migrationReference {
            return false
        }
        if lhs.creationDate != rhs.creationDate {
            return false
        }
        if lhs.flags != rhs.flags {
            return false
        }
        return true
    }

    public func updateFlags(flags: PhnogramGroupFlags, version: Int) -> PhnogramGroup {
        return PhnogramGroup(id: self.id, title: self.title, photo: self.photo, participantCount: self.participantCount, role: self.role, membership: self.membership, flags: flags, defaultBannedRights: self.defaultBannedRights, migrationReference: self.migrationReference, creationDate: self.creationDate, version: version)
    }
    
    public func updateDefaultBannedRights(_ defaultBannedRights: PhnogramChatBannedRights?, version: Int) -> PhnogramGroup {
        return PhnogramGroup(id: self.id, title: self.title, photo: self.photo, participantCount: self.participantCount, role: self.role, membership: self.membership, flags: self.flags, defaultBannedRights: defaultBannedRights, migrationReference: self.migrationReference, creationDate: self.creationDate, version: version)
    }
    
    public func updateParticipantCount(_ participantCount: Int) -> PhnogramGroup {
        return PhnogramGroup(id: self.id, title: self.title, photo: self.photo, participantCount: participantCount, role: self.role, membership: self.membership, flags: self.flags, defaultBannedRights: self.defaultBannedRights, migrationReference: self.migrationReference, creationDate: self.creationDate, version: version)
    }
}
