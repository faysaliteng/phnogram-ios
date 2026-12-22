import Postbox
import FlatBuffers
import FlatSerialization

public struct PhnogramChatBannedRightsFlags: OptionSet, Hashable {
    public var rawValue: Int32
    
    public init(rawValue: Int32) {
        self.rawValue = rawValue
    }
    
    public init() {
        self.rawValue = 0
    }
    
    public static let banReadMessages = PhnogramChatBannedRightsFlags(rawValue: 1 << 0)
    public static let banSendMedia = PhnogramChatBannedRightsFlags(rawValue: 1 << 2)
    public static let banSendStickers = PhnogramChatBannedRightsFlags(rawValue: 1 << 3)
    public static let banSendGifs = PhnogramChatBannedRightsFlags(rawValue: 1 << 4)
    public static let banSendGames = PhnogramChatBannedRightsFlags(rawValue: 1 << 5)
    public static let banSendInline = PhnogramChatBannedRightsFlags(rawValue: 1 << 6)
    public static let banEmbedLinks = PhnogramChatBannedRightsFlags(rawValue: 1 << 7)
    public static let banSendPolls = PhnogramChatBannedRightsFlags(rawValue: 1 << 8)
    public static let banChangeInfo = PhnogramChatBannedRightsFlags(rawValue: 1 << 10)
    public static let banAddMembers = PhnogramChatBannedRightsFlags(rawValue: 1 << 15)
    public static let banPinMessages = PhnogramChatBannedRightsFlags(rawValue: 1 << 17)
    public static let banManageTopics = PhnogramChatBannedRightsFlags(rawValue: 1 << 18)
    public static let banSendPhotos = PhnogramChatBannedRightsFlags(rawValue: 1 << 19)
    public static let banSendVideos = PhnogramChatBannedRightsFlags(rawValue: 1 << 20)
    public static let banSendInstantVideos = PhnogramChatBannedRightsFlags(rawValue: 1 << 21)
    public static let banSendMusic = PhnogramChatBannedRightsFlags(rawValue: 1 << 22)
    public static let banSendVoice = PhnogramChatBannedRightsFlags(rawValue: 1 << 23)
    public static let banSendFiles = PhnogramChatBannedRightsFlags(rawValue: 1 << 24)
    public static let banSendText = PhnogramChatBannedRightsFlags(rawValue: 1 << 25)
    public static let banSendReactions = PhnogramChatBannedRightsFlags(rawValue: 1 << 27)
    public static let banEditRank = PhnogramChatBannedRightsFlags(rawValue: 1 << 26)
    public static let banManageLinkedPeers = PhnogramChatBannedRightsFlags(rawValue: 1 << 28)
}

public struct PhnogramChatBannedRights: PostboxCoding, Equatable {
    public let flags: PhnogramChatBannedRightsFlags
    public let untilDate: Int32
    
    public init(flags: PhnogramChatBannedRightsFlags, untilDate: Int32) {
        self.flags = flags
        self.untilDate = untilDate
    }
    
    public init(decoder: PostboxDecoder) {
        self.flags = PhnogramChatBannedRightsFlags(rawValue: decoder.decodeInt32ForKey("f", orElse: 0))
        self.untilDate = decoder.decodeInt32ForKey("d", orElse: 0)
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeInt32(self.flags.rawValue, forKey: "f")
        encoder.encodeInt32(self.untilDate, forKey: "d")
    }
    
    public static func ==(lhs: PhnogramChatBannedRights, rhs: PhnogramChatBannedRights) -> Bool {
        return lhs.flags == rhs.flags && lhs.untilDate == rhs.untilDate
    }
    
    public init(flatBuffersObject: TelegramCore_PhnogramChatBannedRights) throws {
        self.flags = PhnogramChatBannedRightsFlags(rawValue: flatBuffersObject.flags)
        self.untilDate = flatBuffersObject.untilDate
    }
    
    public func encodeToFlatBuffers(builder: inout FlatBufferBuilder) -> Offset {
        let start = TelegramCore_PhnogramChatBannedRights.startPhnogramChatBannedRights(&builder)
        TelegramCore_PhnogramChatBannedRights.add(flags: self.flags.rawValue, &builder)
        TelegramCore_PhnogramChatBannedRights.add(untilDate: self.untilDate, &builder)
        return TelegramCore_PhnogramChatBannedRights.endPhnogramChatBannedRights(&builder, start: start)
    }
}
