import Foundation
import Postbox
internal import TelegramApi
import SwiftSignalKit
import FlatBuffers
import FlatSerialization

public enum CachedPeerAutoremoveTimeout: Equatable, PostboxCoding {
    public struct Value: Equatable, PostboxCoding {
        public var peerValue: Int32
        
        public init(peerValue: Int32) {
            self.peerValue = peerValue
        }
        
        public init(decoder: PostboxDecoder) {
            self.peerValue = decoder.decodeInt32ForKey("peerValue", orElse: 0)
        }
        
        public func encode(_ encoder: PostboxEncoder) {
            encoder.encodeInt32(self.peerValue, forKey: "peerValue")
        }
        
        public var effectiveValue: Int32 {
            return self.peerValue
        }
    }
    
    case unknown
    case known(Value?)
    
    public init(decoder: PostboxDecoder) {
        switch decoder.decodeInt32ForKey("_v", orElse: 0) {
        case 1:
            self = .known(decoder.decodeObjectForKey("v", decoder: Value.init(decoder:)) as? Value)
        default:
            self = .unknown
        }
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        switch self {
        case .unknown:
            encoder.encodeInt32(0, forKey: "_v")
        case let .known(value):
            encoder.encodeInt32(1, forKey: "_v")
            if let value = value {
                encoder.encodeObject(value, forKey: "v")
            } else {
                encoder.encodeNil(forKey: "v")
            }
        }
    }
}

public enum CachedPeerProfilePhoto: Equatable, PostboxCoding {
    case unknown
    case known(PhnogramMediaImage?)
    
    public init(decoder: PostboxDecoder) {
        switch decoder.decodeInt32ForKey("_v", orElse: 0) {
        case 1:
            self = .known(decoder.decodeObjectForKey("v", decoder: { PhnogramMediaImage(decoder: $0) }) as? PhnogramMediaImage)
        default:
            self = .unknown
        }
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        switch self {
        case .unknown:
            encoder.encodeInt32(0, forKey: "_v")
        case let .known(value):
            encoder.encodeInt32(1, forKey: "_v")
            if let value = value {
                encoder.encodeObject(value, forKey: "v")
            } else {
                encoder.encodeNil(forKey: "v")
            }
        }
    }
}

public enum CachedPhnogramBusinessIntro: Equatable, PostboxCoding {
    case unknown
    case known(PhnogramBusinessIntro?)
    
    public init(decoder: PostboxDecoder) {
        switch decoder.decodeInt32ForKey("_v", orElse: 0) {
        case 1:
            self = .known(decoder.decodeCodable(PhnogramBusinessIntro.self, forKey: "v"))
        default:
            self = .unknown
        }
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        switch self {
        case .unknown:
            encoder.encodeInt32(0, forKey: "_v")
        case let .known(value):
            encoder.encodeInt32(1, forKey: "_v")
            if let value {
                encoder.encodeCodable(value, forKey: "v")
            } else {
                encoder.encodeNil(forKey: "v")
            }
        }
    }
}

public final class PhnogramPersonalChannel: Equatable, Codable {
    public let peerId: PeerId
    public let subscriberCount: Int32?
    public let topMessageId: Int32?
    
    public init(peerId: PeerId, subscriberCount: Int32?, topMessageId: Int32?) {
        self.peerId = peerId
        self.subscriberCount = subscriberCount
        self.topMessageId = topMessageId
    }
    
    public static func ==(lhs: PhnogramPersonalChannel, rhs: PhnogramPersonalChannel) -> Bool {
        if lhs === rhs {
            return true
        }
        if lhs.peerId != rhs.peerId {
            return false
        }
        if lhs.subscriberCount != rhs.subscriberCount {
            return false
        }
        if lhs.topMessageId != rhs.topMessageId {
            return false
        }
        return true
    }
}

public enum CachedPhnogramPersonalChannel: Codable, Equatable {
    private enum CodingKeys: String, CodingKey {
        case discriminator = "d"
        case value = "v"
    }
    
    case unknown
    case known(PhnogramPersonalChannel?)
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        switch try container.decode(Int32.self, forKey: .discriminator) {
        case 0:
            self = .unknown
        case 1:
            self = .known(try container.decodeIfPresent(PhnogramPersonalChannel.self, forKey: .value))
        default:
            self = .unknown
        }
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        switch self {
        case .unknown:
            try container.encode(0 as Int32, forKey: .discriminator)
        case let .known(value):
            try container.encode(1 as Int32, forKey: .discriminator)
            try container.encodeIfPresent(value, forKey: .value)
        }
    }
}

public struct CachedPremiumGiftOption: Equatable, PostboxCoding {
    public let months: Int32
    public let currency: String
    public let amount: Int64
    public let botUrl: String?
    public let storeProductId: String?
    
    public init(months: Int32, currency: String, amount: Int64, botUrl: String?, storeProductId: String?) {
        self.months = months
        self.currency = currency
        self.amount = amount
        self.botUrl = botUrl
        self.storeProductId = storeProductId
    }
    
    public init(decoder: PostboxDecoder) {
        self.months = decoder.decodeInt32ForKey("months", orElse: 0)
        self.currency = decoder.decodeStringForKey("currency", orElse: "")
        self.amount = decoder.decodeInt64ForKey("amount", orElse: 0)
        self.botUrl = decoder.decodeOptionalStringForKey("botUrl")
        self.storeProductId = decoder.decodeOptionalStringForKey("storeProductId")
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeInt32(self.months, forKey: "months")
        encoder.encodeString(self.currency, forKey: "currency")
        encoder.encodeInt64(self.amount, forKey: "amount")
        if let botUrl = self.botUrl {
            encoder.encodeString(botUrl, forKey: "botUrl")
        } else {
            encoder.encodeNil(forKey: "botUrl")
        }
        if let storeProductId = self.storeProductId {
            encoder.encodeString(storeProductId, forKey: "storeProductId")
        } else {
            encoder.encodeNil(forKey: "storeProductId")
        }
    }
}

public enum PeerNameColor: Hashable {
    case red
    case orange
    case violet
    case green
    case cyan
    case blue
    case pink
    case other(Int32)
    
    public init(rawValue: Int32) {
        switch rawValue {
        case 0:
            self = .red
        case 1:
            self = .orange
        case 2:
            self = .violet
        case 3:
            self = .green
        case 4:
            self = .cyan
        case 5:
            self = .blue
        case 6:
            self = .pink
        default:
            self = .other(rawValue)
        }
    }
    
    public var rawValue: Int32 {
        switch self {
        case .red:
            return 0
        case .orange:
            return 1
        case .violet:
            return 2
        case .green:
            return 3
        case .cyan:
            return 4
        case .blue:
            return 5
        case .pink:
            return 6
        case let .other(value):
            return value
        }
    }
    
    public init(flatBuffersObject: TelegramCore_PeerNameColor) throws {
        self.init(rawValue: flatBuffersObject.value)
    }
    
    public func encodeToFlatBuffers(builder: inout FlatBufferBuilder) -> Offset {
        let start = TelegramCore_PeerNameColor.startPeerNameColor(&builder)
        TelegramCore_PeerNameColor.add(value: self.rawValue, &builder)
        return TelegramCore_PeerNameColor.endPeerNameColor(&builder, start: start)
    }
}

public struct PeerCollectibleColor: Equatable, Codable {
    enum CodingKeys: String, CodingKey {
        case collectibleId
        case giftEmojiFileId
        case backgroundEmojiId
        case accentColor
        case colors
        case darkAccentColor
        case darkColors
    }
    
    public let collectibleId: Int64
    public let giftEmojiFileId: Int64
    public let backgroundEmojiId: Int64
    public let accentColor: UInt32
    public let colors: [UInt32]
    public let darkAccentColor: UInt32?
    public let darkColors: [UInt32]?
    
    public init(
        collectibleId: Int64,
        giftEmojiFileId: Int64,
        backgroundEmojiId: Int64,
        accentColor: UInt32,
        colors: [UInt32],
        darkAccentColor: UInt32?,
        darkColors: [UInt32]?
    ) {
        self.collectibleId = collectibleId
        self.giftEmojiFileId = giftEmojiFileId
        self.backgroundEmojiId = backgroundEmojiId
        self.accentColor = accentColor
        self.colors = colors
        self.darkAccentColor = darkAccentColor
        self.darkColors = darkColors
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        self.collectibleId = try container.decode(Int64.self, forKey: .collectibleId)
        self.giftEmojiFileId = try container.decode(Int64.self, forKey: .giftEmojiFileId)
        self.backgroundEmojiId = try container.decode(Int64.self, forKey: .backgroundEmojiId)
        self.accentColor = UInt32(bitPattern: try container.decode(Int32.self, forKey: .accentColor))
        self.colors = try container.decode([Int32].self, forKey: .colors).map { UInt32(bitPattern: $0) }
        self.darkAccentColor = try container.decodeIfPresent(Int32.self, forKey: .darkAccentColor).flatMap { UInt32(bitPattern: $0) }
        self.darkColors = try container.decodeIfPresent([Int32].self, forKey: .darkColors).flatMap { $0.map { UInt32(bitPattern: $0) }  }
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        try container.encode(self.collectibleId, forKey: .collectibleId)
        try container.encode(self.giftEmojiFileId, forKey: .giftEmojiFileId)
        try container.encode(self.backgroundEmojiId, forKey: .backgroundEmojiId)
        try container.encode(Int32(bitPattern: self.accentColor), forKey: .accentColor)
        try container.encode(self.colors.map { Int32(bitPattern: $0) }, forKey: .colors)
        try container.encodeIfPresent(self.darkAccentColor.flatMap { Int32(bitPattern: $0)}, forKey: .darkAccentColor)
        try container.encodeIfPresent(self.darkColors.flatMap { $0.map { Int32(bitPattern: $0) } }, forKey: .darkColors)
    }
    
    public init(flatBuffersObject: TelegramCore_PeerCollectibleColor) throws {
        self.collectibleId = flatBuffersObject.collectibleId
        self.giftEmojiFileId = flatBuffersObject.giftEmojiFileId
        self.backgroundEmojiId = flatBuffersObject.backgroundEmojiId
        self.accentColor = flatBuffersObject.accentColor
                
        let colorsCount = Int(flatBuffersObject.colorsCount)
        if colorsCount > 0 {
            var colors: [UInt32] = []
            colors.reserveCapacity(colorsCount)
            for i in 0..<colorsCount {
                colors.append(flatBuffersObject.colors(at: Int32(i)))
            }
            self.colors = colors
        } else {
            self.colors = []
        }
        
        self.darkAccentColor = flatBuffersObject.darkAccentColor == UInt32.min ? nil : flatBuffersObject.darkAccentColor
        
        let darkColorsCount = Int(flatBuffersObject.darkColorsCount)
        if darkColorsCount > 0 {
            var darkColors: [UInt32] = []
            darkColors.reserveCapacity(darkColorsCount)
            for i in 0..<darkColorsCount {
                darkColors.append(flatBuffersObject.darkColors(at: Int32(i)))
            }
            self.darkColors = darkColors
        } else {
            self.darkColors = nil
        }
    }
    
    public func encodeToFlatBuffers(builder: inout FlatBufferBuilder) -> Offset {
        let colorsOffset = builder.createVector(self.colors)
        let darkColorsOffset: Offset? = self.darkColors.map { builder.createVector($0) }
               
        let start = TelegramCore_PeerCollectibleColor.startPeerCollectibleColor(&builder)
        TelegramCore_PeerCollectibleColor.add(collectibleId: self.collectibleId, &builder)
        TelegramCore_PeerCollectibleColor.add(giftEmojiFileId: self.giftEmojiFileId, &builder)
        TelegramCore_PeerCollectibleColor.add(backgroundEmojiId: self.backgroundEmojiId, &builder)
        TelegramCore_PeerCollectibleColor.add(accentColor: self.accentColor, &builder)
        TelegramCore_PeerCollectibleColor.addVectorOf(colors: colorsOffset, &builder)
        TelegramCore_PeerCollectibleColor.add(darkAccentColor: self.darkAccentColor ?? UInt32.min, &builder)
        if let darkColorsOffset {
            TelegramCore_PeerCollectibleColor.addVectorOf(darkColors: darkColorsOffset, &builder)
        }
        
        return TelegramCore_PeerCollectibleColor.endPeerCollectibleColor(&builder, start: start)
    }
}

public enum PeerColor: Equatable {
    case preset(PeerNameColor)
    case collectible(PeerCollectibleColor)
}

public struct PeerEmojiStatus: Equatable, Codable {
    private enum CodingKeys: String, CodingKey {
        case fileId
        case content
        case expirationDate
    }
    
    public enum Content: Equatable, Codable {
        private enum CodingKeys: String, CodingKey {
            case discriminator
            case fileId
            case id
            case title
            case slug
            case patternFileId
            case innerColor
            case outerColor
            case patternColor
            case textColor
        }
        
        case emoji(fileId: Int64)
        case luninGift(id: Int64, fileId: Int64, title: String, slug: String, patternFileId: Int64, innerColor: Int32, outerColor: Int32, patternColor: Int32, textColor: Int32)
        
        public init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            
            switch try container.decode(Int32.self, forKey: .discriminator) {
            case 0:
                self = .emoji(fileId: try container.decode(Int64.self, forKey: .fileId))
            case 1:
                self = .luninGift(id: try container.decode(Int64.self, forKey: .id), fileId: try container.decode(Int64.self, forKey: .fileId), title: try container.decode(String.self, forKey: .title), slug: try container.decode(String.self, forKey: .slug), patternFileId: try container.decode(Int64.self, forKey: .patternFileId), innerColor: try container.decode(Int32.self, forKey: .innerColor), outerColor: try container.decode(Int32.self, forKey: .outerColor), patternColor: try container.decode(Int32.self, forKey: .patternColor), textColor: try container.decode(Int32.self, forKey: .textColor))
            default:
                throw DecodingError.dataCorrupted(DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "content"))
            }
        }
        
        public func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            
            switch self {
            case let .emoji(fileId):
                try container.encode(0 as Int32, forKey: .discriminator)
                try container.encode(fileId, forKey: .fileId)
            case let .luninGift(id, fileId, title, slug, patternFileId, innerColor, outerColor, patternColor, textColor):
                try container.encode(1 as Int32, forKey: .discriminator)
                try container.encode(id, forKey: .id)
                try container.encode(fileId, forKey: .fileId)
                try container.encode(title, forKey: .title)
                try container.encode(slug, forKey: .slug)
                try container.encode(patternFileId, forKey: .patternFileId)
                try container.encode(innerColor, forKey: .innerColor)
                try container.encode(outerColor, forKey: .outerColor)
                try container.encode(patternColor, forKey: .patternColor)
                try container.encode(textColor, forKey: .textColor)
            }
        }

        public init(flatBuffersObject: TelegramCore_PeerEmojiStatusContent) throws {
            switch flatBuffersObject.valueType {
            case .peeremojistatuscontentemoji:
                guard let emoji = flatBuffersObject.value(type: TelegramCore_PeerEmojiStatusContentEmoji.self) else {
                    throw FlatBuffersError.missingRequiredField()
                }
                self = .emoji(fileId: emoji.fileId)
                
            case .peeremojistatuscontentluningift:
                guard let luninGift = flatBuffersObject.value(type: TelegramCore_PeerEmojiStatusContentLuninGift.self) else {
                    throw FlatBuffersError.missingRequiredField()
                }
                self = .luninGift(
                    id: luninGift.id,
                    fileId: luninGift.fileId,
                    title: luninGift.title,
                    slug: luninGift.slug,
                    patternFileId: luninGift.patternFileId,
                    innerColor: luninGift.innerColor,
                    outerColor: luninGift.outerColor,
                    patternColor: luninGift.patternColor,
                    textColor: luninGift.textColor
                )
                
            case .none_:
                throw FlatBuffersError.missingRequiredField()
            }
        }

        public func encodeToFlatBuffers(builder: inout FlatBufferBuilder) -> Offset {
            let valueType: TelegramCore_PeerEmojiStatusContent_Value
            let valueOffset: Offset
            
            switch self {
            case let .emoji(fileId):
                valueType = .peeremojistatuscontentemoji
                let start = TelegramCore_PeerEmojiStatusContentEmoji.startPeerEmojiStatusContentEmoji(&builder)
                TelegramCore_PeerEmojiStatusContentEmoji.add(fileId: fileId, &builder)
                valueOffset = TelegramCore_PeerEmojiStatusContentEmoji.endPeerEmojiStatusContentEmoji(&builder, start: start)
            case let .luninGift(id, fileId, title, slug, patternFileId, innerColor, outerColor, patternColor, textColor):
                valueType = .peeremojistatuscontentluningift
                let titleOffset = builder.create(string: title)
                let slugOffset = builder.create(string: slug)
                let start = TelegramCore_PeerEmojiStatusContentLuninGift.startPeerEmojiStatusContentLuninGift(&builder)
                TelegramCore_PeerEmojiStatusContentLuninGift.add(id: id, &builder)
                TelegramCore_PeerEmojiStatusContentLuninGift.add(fileId: fileId, &builder)
                TelegramCore_PeerEmojiStatusContentLuninGift.add(title: titleOffset, &builder)
                TelegramCore_PeerEmojiStatusContentLuninGift.add(slug: slugOffset, &builder)
                TelegramCore_PeerEmojiStatusContentLuninGift.add(patternFileId: patternFileId, &builder)
                TelegramCore_PeerEmojiStatusContentLuninGift.add(innerColor: innerColor, &builder)
                TelegramCore_PeerEmojiStatusContentLuninGift.add(outerColor: outerColor, &builder)
                TelegramCore_PeerEmojiStatusContentLuninGift.add(patternColor: patternColor, &builder)
                TelegramCore_PeerEmojiStatusContentLuninGift.add(textColor: textColor, &builder)
                valueOffset = TelegramCore_PeerEmojiStatusContentLuninGift.endPeerEmojiStatusContentLuninGift(&builder, start: start)
            }
            
            let start = TelegramCore_PeerEmojiStatusContent.startPeerEmojiStatusContent(&builder)
            TelegramCore_PeerEmojiStatusContent.add(valueType: valueType, &builder)
            TelegramCore_PeerEmojiStatusContent.add(value: valueOffset, &builder)
            return TelegramCore_PeerEmojiStatusContent.endPeerEmojiStatusContent(&builder, start: start)
        }
    }
    public var content: Content
    public var expirationDate: Int32?
    
    public init(content: Content, expirationDate: Int32?) {
        self.content = content
        self.expirationDate = expirationDate
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        if let content = try container.decodeIfPresent(Content.self, forKey: .content) {
            self.content = content
        } else if let fileId = try container.decodeIfPresent(Int64.self, forKey: .fileId) {
            self.content = .emoji(fileId: fileId)
        } else {
            self.content = .emoji(fileId: 0)
        }
        self.expirationDate = try container.decodeIfPresent(Int32.self, forKey: .expirationDate)
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        try container.encode(self.content, forKey: .content)
        try container.encodeIfPresent(self.expirationDate, forKey: .expirationDate)
    }
    
    public init(flatBuffersObject: TelegramCore_PeerEmojiStatus) throws {
        self.content = try Content(flatBuffersObject: flatBuffersObject.content)
        self.expirationDate = flatBuffersObject.expirationDate == Int32.min ? nil : flatBuffersObject.expirationDate
    }
    
    public func encodeToFlatBuffers(builder: inout FlatBufferBuilder) -> Offset {
        let contentOffset = self.content.encodeToFlatBuffers(builder: &builder)
        
        let start = TelegramCore_PeerEmojiStatus.startPeerEmojiStatus(&builder)
        TelegramCore_PeerEmojiStatus.add(content: contentOffset, &builder)
        TelegramCore_PeerEmojiStatus.add(expirationDate: self.expirationDate ?? Int32.min, &builder)
        return TelegramCore_PeerEmojiStatus.endPeerEmojiStatus(&builder, start: start)
    }
}

extension PeerEmojiStatus {
    init?(apiStatus: Api.EmojiStatus) {
        switch apiStatus {
        case let .emojiStatus(emojiStatusData):
            let (documentId, until) = (emojiStatusData.documentId, emojiStatusData.until)
            self.init(content: .emoji(fileId: documentId), expirationDate: until)
        case let .emojiStatusCollectible(emojiStatusCollectibleData):
            let (collectibleId, documentId, title, slug, patternDocumentId, centerColor, edgeColor, patternColor, textColor, until) = (emojiStatusCollectibleData.collectibleId, emojiStatusCollectibleData.documentId, emojiStatusCollectibleData.title, emojiStatusCollectibleData.slug, emojiStatusCollectibleData.patternDocumentId, emojiStatusCollectibleData.centerColor, emojiStatusCollectibleData.edgeColor, emojiStatusCollectibleData.patternColor, emojiStatusCollectibleData.textColor, emojiStatusCollectibleData.until)
            self.init(content: .luninGift(id: collectibleId, fileId: documentId, title: title, slug: slug, patternFileId: patternDocumentId, innerColor: centerColor, outerColor: edgeColor, patternColor: patternColor, textColor: textColor), expirationDate: until)
        case .emojiStatusEmpty, .inputEmojiStatusCollectible:
            return nil
        }
    }
}
extension PeerEmojiStatus {
    var emojiFileId: Int64? {
        switch self.content {
        case let .emoji(fileId):
            return fileId
        default:
            return nil
        }
    }
    
    var associatedFileIds: [Int64] {
        switch self.content {
        case let .emoji(fileId):
            return [fileId]
        case let .luninGift(_, fileId, _, _, patternFileId, _, _, _, _):
            return [fileId, patternFileId]
        }
    }
    
    public var fileId: Int64 {
        switch self.content {
        case let .emoji(fileId):
            return fileId
        case let .luninGift(_, fileId, _, _, _, _, _, _, _):
            return fileId
        }
    }
    
    public var color: Int32? {
        switch self.content {
        case .emoji:
            return nil
        case let .luninGift(_, _, _, _, _, innerColor, _, _, _):
            return innerColor
        }
    }
}

public struct CachedUserFlags: OptionSet {
    public var rawValue: Int32
    
    public init() {
        self.rawValue = 0
    }
    
    public init(rawValue: Int32) {
        self.rawValue = rawValue
    }
    
    public static let translationHidden = CachedUserFlags(rawValue: 1 << 0)
    public static let isBlockedFromStories = CachedUserFlags(rawValue: 1 << 1)
    public static let readDatesPrivate = CachedUserFlags(rawValue: 1 << 2)
    public static let premiumRequired = CachedUserFlags(rawValue: 1 << 3)
    public static let adsEnabled = CachedUserFlags(rawValue: 1 << 4)
    public static let canViewRevenue = CachedUserFlags(rawValue: 1 << 5)
    public static let botCanManageEmojiStatus = CachedUserFlags(rawValue: 1 << 6)
    public static let displayGiftButton = CachedUserFlags(rawValue: 1 << 7)
    public static let myCopyProtectionEnabled = CachedUserFlags(rawValue: 1 << 8)
    public static let copyProtectionEnabled = CachedUserFlags(rawValue: 1 << 9)
    public static let unofficialSecurityRisk = CachedUserFlags(rawValue: 1 << 10)
}

public final class EditableBotInfo: PostboxCoding, Equatable {
    public let name: String
    public let about: String
    public let description: String
    
    public init(name: String, about: String, description: String) {
        self.name = name
        self.about = about
        self.description = description
    }
    
    public init(decoder: PostboxDecoder) {
        self.name = decoder.decodeStringForKey("n", orElse: "")
        self.about = decoder.decodeStringForKey("a", orElse: "")
        self.description = decoder.decodeStringForKey("d", orElse: "")
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeString(self.name, forKey: "n")
        encoder.encodeString(self.about, forKey: "a")
        encoder.encodeString(self.description, forKey: "d")
    }
    
    public static func ==(lhs: EditableBotInfo, rhs: EditableBotInfo) -> Bool {
        return lhs.name == rhs.name && lhs.about == rhs.about && lhs.description == rhs.description
    }
    
    public func withUpdatedName(_ name: String) -> EditableBotInfo {
        return EditableBotInfo(name: name, about: self.about, description: self.description)
    }
    
    public func withUpdatedAbout(_ about: String) -> EditableBotInfo {
        return EditableBotInfo(name: self.name, about: about, description: self.description)
    }
    
    public func withUpdatedDescription(_ description: String) -> EditableBotInfo {
        return EditableBotInfo(name: self.name, about: self.about, description: description)
    }
}

public final class PhnogramBusinessHours: Equatable, Codable {
    public struct WorkingTimeInterval: Equatable, Codable {
        private enum CodingKeys: String, CodingKey {
            case startMinute
            case endMinute
        }
        
        public let startMinute: Int
        public let endMinute: Int
        
        public init(startMinute: Int, endMinute: Int) {
            self.startMinute = startMinute
            self.endMinute = endMinute
        }
        
        public init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            
            self.startMinute = Int(try container.decode(Int32.self, forKey: .startMinute))
            self.endMinute = Int(try container.decode(Int32.self, forKey: .endMinute))
        }
        
        public func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            
            try container.encode(Int32(clamping: self.startMinute), forKey: .startMinute)
            try container.encode(Int32(clamping: self.endMinute), forKey: .endMinute)
        }
        
        public static func ==(lhs: WorkingTimeInterval, rhs: WorkingTimeInterval) -> Bool {
            if lhs.startMinute != rhs.startMinute {
                return false
            }
            if lhs.endMinute != rhs.endMinute {
                return false
            }
            return true
        }
    }
    
    public let timezoneId: String
    public let weeklyTimeIntervals: [WorkingTimeInterval]
    
    public init(timezoneId: String, weeklyTimeIntervals: [WorkingTimeInterval]) {
        self.timezoneId = timezoneId
        self.weeklyTimeIntervals = weeklyTimeIntervals
    }
    
    public static func ==(lhs: PhnogramBusinessHours, rhs: PhnogramBusinessHours) -> Bool {
        if lhs.timezoneId != rhs.timezoneId {
            return false
        }
        if lhs.weeklyTimeIntervals != rhs.weeklyTimeIntervals {
            return false
        }
        return true
    }
    
    public enum WeekDay {
        case closed
        case open
        case intervals([WorkingTimeInterval])
    }
    
    public func splitIntoWeekDays() -> [WeekDay] {
        var mappedDays: [[WorkingTimeInterval]] = Array(repeating: [], count: 7)
        
        var weekMinutes = IndexSet()
        for interval in self.weeklyTimeIntervals {
            weekMinutes.insert(integersIn: interval.startMinute ..< interval.endMinute)
        }
        
        for i in 0 ..< mappedDays.count {
            let dayRange = i * 24 * 60 ..< (i + 1) * 24 * 60
            var removeMinutes = IndexSet()
            inner: for range in weekMinutes.rangeView {
                if range.lowerBound >= dayRange.upperBound {
                    break inner
                } else {
                    let clippedRange: Range<Int>
                    if range.lowerBound == dayRange.lowerBound {
                        clippedRange = range.lowerBound ..< min(range.upperBound, dayRange.upperBound)
                    } else {
                        clippedRange = range.lowerBound ..< min(range.upperBound, dayRange.upperBound + 12 * 60)
                    }
                    
                    let startTimeInsideDay = clippedRange.lowerBound - i * (24 * 60)
                    let endTimeInsideDay = clippedRange.upperBound - i * (24 * 60)
                    
                    mappedDays[i].append(WorkingTimeInterval(
                        startMinute: startTimeInsideDay,
                        endMinute: endTimeInsideDay
                    ))
                    removeMinutes.insert(integersIn: clippedRange)
                }
            }
            
            weekMinutes.subtract(removeMinutes)
        }
        
        return mappedDays.map { day -> WeekDay in
            var minutes = IndexSet()
            for interval in day {
                minutes.insert(integersIn: interval.startMinute ..< interval.endMinute)
            }
            if minutes.isEmpty {
                return .closed
            } else if minutes == IndexSet(integersIn: 0 ..< 24 * 60) || minutes == IndexSet(integersIn: 0 ..< (24 * 60 - 1)) {
                return .open
            } else {
                return .intervals(day)
            }
        }
    }
    
    public func weekMinuteSet() -> IndexSet {
        var result = IndexSet()
        
        for interval in self.weeklyTimeIntervals {
            result.insert(integersIn: interval.startMinute ..< interval.endMinute)
        }
        
        return result
    }
}

public final class PhnogramBusinessLocation: Equatable, Codable {
    public struct Coordinates: Equatable, Codable {
        public let latitude: Double
        public let longitude: Double
        
        public init(latitude: Double, longitude: Double) {
            self.latitude = latitude
            self.longitude = longitude
        }
    }
    
    public let address: String
    public let coordinates: Coordinates?
    
    public init(address: String, coordinates: Coordinates?) {
        self.address = address
        self.coordinates = coordinates
    }
    
    public static func ==(lhs: PhnogramBusinessLocation, rhs: PhnogramBusinessLocation) -> Bool {
        if lhs.address != rhs.address {
            return false
        }
        if lhs.coordinates != rhs.coordinates {
            return false
        }
        return true
    }
}

extension PhnogramBusinessHours.WorkingTimeInterval {
    init(apiInterval: Api.BusinessWeeklyOpen) {
        switch apiInterval {
        case let .businessWeeklyOpen(businessWeeklyOpenData):
            let (startMinute, endMinute) = (businessWeeklyOpenData.startMinute, businessWeeklyOpenData.endMinute)
            self.init(startMinute: Int(startMinute), endMinute: Int(endMinute))
        }
    }
    
    var apiInterval: Api.BusinessWeeklyOpen {
        return .businessWeeklyOpen(Api.BusinessWeeklyOpen.Cons_businessWeeklyOpen(startMinute: Int32(clamping: self.startMinute), endMinute: Int32(clamping: self.endMinute)))
    }
}

extension PhnogramBusinessHours {
    convenience init(apiWorkingHours: Api.BusinessWorkHours) {
        switch apiWorkingHours {
        case let .businessWorkHours(businessWorkHoursData):
            let (_, timezoneId, weeklyOpen) = (businessWorkHoursData.flags, businessWorkHoursData.timezoneId, businessWorkHoursData.weeklyOpen)
            self.init(timezoneId: timezoneId, weeklyTimeIntervals: weeklyOpen.map(PhnogramBusinessHours.WorkingTimeInterval.init(apiInterval:)))
        }
    }
    
    var apiBusinessHours: Api.BusinessWorkHours {
        return .businessWorkHours(Api.BusinessWorkHours.Cons_businessWorkHours(flags: 0, timezoneId: self.timezoneId, weeklyOpen: self.weeklyTimeIntervals.map(\.apiInterval)))
    }
}

extension PhnogramBusinessLocation.Coordinates {
    init?(apiGeoPoint: Api.GeoPoint) {
        switch apiGeoPoint {
        case let .geoPoint(geoPointData):
            let (_, long, lat, _, _) = (geoPointData.flags, geoPointData.long, geoPointData.lat, geoPointData.accessHash, geoPointData.accuracyRadius)
            self.init(latitude: lat, longitude: long)
        case .geoPointEmpty:
            return nil
        }
    }
    
    var apiInputGeoPoint: Api.InputGeoPoint {
        return .inputGeoPoint(.init(flags: 0, lat: self.latitude, long: self.longitude, accuracyRadius: nil))
    }
}

extension PhnogramBusinessLocation {
    convenience init(apiLocation: Api.BusinessLocation) {
        switch apiLocation {
        case let .businessLocation(businessLocationData):
            let (_, geoPoint, address) = (businessLocationData.flags, businessLocationData.geoPoint, businessLocationData.address)
            self.init(address: address, coordinates: geoPoint.flatMap { Coordinates(apiGeoPoint: $0) })
        }
    }
}

public final class PhnogramBusinessChatLinks: Codable, Equatable {
    public final class Link: Codable, Equatable {
        public let url: String
        public let message: String
        public let entities: [MessageTextEntity]
        public let title: String?
        public let viewCount: Int32
        
        public init(url: String, message: String, entities: [MessageTextEntity], title: String?, viewCount: Int32) {
            self.url = url
            self.message = message
            self.entities = entities
            self.title = title
            self.viewCount = viewCount
        }
        
        public static func ==(lhs: Link, rhs: Link) -> Bool {
            if lhs === rhs {
                return true
            }
            if lhs.url != rhs.url {
                return false
            }
            if lhs.message != rhs.message {
                return false
            }
            if lhs.entities != rhs.entities {
                return false
            }
            if lhs.title != rhs.title {
                return false
            }
            if lhs.viewCount != rhs.viewCount {
                return false
            }
            return true
        }
    }
    
    public let links: [Link]
    
    public init(links: [Link]) {
        self.links = links
    }
    
    public static func ==(lhs: PhnogramBusinessChatLinks, rhs: PhnogramBusinessChatLinks) -> Bool {
        if lhs === rhs {
            return true
        }
        if lhs.links != rhs.links {
            return false
        }
        return true
    }
}

extension PhnogramBusinessChatLinks.Link {
    convenience init(apiLink: Api.BusinessChatLink) {
        switch apiLink {
        case let .businessChatLink(businessChatLinkData):
            let (_, link, message, entities, title, views) = (businessChatLinkData.flags, businessChatLinkData.link, businessChatLinkData.message, businessChatLinkData.entities, businessChatLinkData.title, businessChatLinkData.views)
            self.init(url: link, message: message, entities: messageTextEntitiesFromApiEntities(entities ?? []), title: title, viewCount: views)
        }
    }
}

extension PhnogramBusinessChatLinks {
    static func fromApiLinks(apiLinks: Api.account.BusinessChatLinks) -> (result: PhnogramBusinessChatLinks, users: [Api.User], chats: [Api.Chat]) {
        switch apiLinks {
        case let .businessChatLinks(businessChatLinksData):
            let (links, chats, users) = (businessChatLinksData.links, businessChatLinksData.chats, businessChatLinksData.users)
            return (
                PhnogramBusinessChatLinks(links: links.map(Link.init(apiLink:))),
                users,
                chats
            )
        }
    }
}

public final class PhnogramLuninRefProgram: Codable, Equatable {
    public let botId: PeerId
    public let commissionPermille: Int32
    public let durationMonths: Int32?
    public let endDate: Int32?
    public let dailyRevenuePerUser: LuninsAmount?
    
    public init(botId: PeerId, commissionPermille: Int32, durationMonths: Int32?, endDate: Int32?, dailyRevenuePerUser: LuninsAmount?) {
        self.botId = botId
        self.commissionPermille = commissionPermille
        self.durationMonths = durationMonths
        self.endDate = endDate
        self.dailyRevenuePerUser = dailyRevenuePerUser
    }
    
    public static func ==(lhs: PhnogramLuninRefProgram, rhs: PhnogramLuninRefProgram) -> Bool {
        if lhs.botId != rhs.botId {
            return false
        }
        if lhs.commissionPermille != rhs.commissionPermille {
            return false
        }
        if lhs.durationMonths != rhs.durationMonths {
            return false
        }
        if lhs.endDate != rhs.endDate {
            return false
        }
        if lhs.dailyRevenuePerUser != rhs.dailyRevenuePerUser {
            return false
        }
        return true
    }
}

extension PhnogramLuninRefProgram {
    convenience init(apiLuninRefProgram: Api.LuninRefProgram) {
        switch apiLuninRefProgram {
        case let .luninRefProgram(luninRefProgramData):
            let (botId, commissionPermille, durationMonths, endDate, dailyRevenuePerUser) = (luninRefProgramData.botId, luninRefProgramData.commissionPermille, luninRefProgramData.durationMonths, luninRefProgramData.endDate, luninRefProgramData.dailyRevenuePerUser)
            self.init(botId: PeerId(namespace: Namespaces.Peer.CloudUser, id: PeerId.Id._internalFromInt64Value(botId)), commissionPermille: commissionPermille, durationMonths: durationMonths, endDate: endDate, dailyRevenuePerUser: dailyRevenuePerUser.flatMap(LuninsAmount.init(apiAmount:)))
        }
    }
}

public final class PhnogramLuninRating: Codable, Equatable {
    public let level: Int32
    public let currentLevelLunins: Int64
    public let lunins: Int64
    public let nextLevelLunins: Int64?
    
    public init(level: Int32, currentLevelLunins: Int64, lunins: Int64, nextLevelLunins: Int64?) {
        self.level = level
        self.currentLevelLunins = currentLevelLunins
        self.lunins = lunins
        self.nextLevelLunins = nextLevelLunins
    }
    
    public static func ==(lhs: PhnogramLuninRating, rhs: PhnogramLuninRating) -> Bool {
        if lhs.level != rhs.level {
            return false
        }
        if lhs.currentLevelLunins != rhs.currentLevelLunins {
            return false
        }
        if lhs.lunins != rhs.lunins {
            return false
        }
        if lhs.nextLevelLunins != rhs.nextLevelLunins {
            return false
        }
        return true
    }
}

public final class PhnogramLuninPendingRating: Codable, Equatable {
    public let rating: PhnogramLuninRating
    public let timestamp: Int32
    
    public init(rating: PhnogramLuninRating, timestamp: Int32) {
        self.rating = rating
        self.timestamp = timestamp
    }
    
    public static func ==(lhs: PhnogramLuninPendingRating, rhs: PhnogramLuninPendingRating) -> Bool {
        if lhs.rating != rhs.rating {
            return false
        }
        if lhs.timestamp != rhs.timestamp {
            return false
        }
        return true
    }
}

public enum PhnogramProfileTab: Int32, Codable, Hashable {
    case files
    case gifs
    case gifts
    case links
    case media
    case music
    case posts
    case voice
}

extension PhnogramProfileTab {
    init(apiTab: Api.ProfileTab) {
        switch apiTab {
        case .profileTabFiles:
            self = .files
        case .profileTabGifs:
            self = .gifs
        case .profileTabGifts:
            self = .gifts
        case .profileTabLinks:
            self = .links
        case .profileTabMedia:
            self = .media
        case .profileTabMusic:
            self = .music
        case .profileTabPosts:
            self = .posts
        case .profileTabVoice:
            self = .voice
        }
    }
    
    var apiTab: Api.ProfileTab {
        switch self {
        case .files:
            return .profileTabFiles
        case .gifs:
            return .profileTabGifs
        case .gifts:
            return .profileTabGifts
        case .links:
            return .profileTabLinks
        case .media:
            return .profileTabMedia
        case .music:
            return .profileTabMusic
        case .posts:
            return .profileTabPosts
        case .voice:
            return .profileTabVoice
        }
    }
}

extension PhnogramLuninRating {
    convenience init(apiRating: Api.LuninsRating) {
        switch apiRating {
        case let .luninsRating(luninsRatingData):
            let (level, currentLevelLunins, lunins, nextLevelLunins) = (luninsRatingData.level, luninsRatingData.currentLevelLunins, luninsRatingData.lunins, luninsRatingData.nextLevelLunins)
            self.init(
                level: level,
                currentLevelLunins: currentLevelLunins,
                lunins: lunins,
                nextLevelLunins: nextLevelLunins
            )
        }
    }
}

public final class CachedUserData: CachedPeerData {
    public final class BotPreview: Codable, Equatable {
        private enum CodingKeys: String, CodingKey {
            case items
            case alternativeLanguageCodes
        }
        
        public final class Item: Codable, Equatable {
            private enum CodingKeys: String, CodingKey {
                case media = "m"
                case timestamp = "t"
            }
            
            public let media: Media
            public let timestamp: Int32
            
            public init(media: Media, timestamp: Int32) {
                self.media = media
                self.timestamp = timestamp
            }
            
            public init(from decoder: any Decoder) throws {
                let container = try decoder.container(keyedBy: CodingKeys.self)
                
                let mediaData = try container.decode(Data.self, forKey: .media)
                guard let media = PostboxDecoder(buffer: MemoryBuffer(data: mediaData)).decodeRootObject() as? Media else {
                    throw DecodingError.dataCorrupted(DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "media"))
                }
                self.media = media
                
                self.timestamp = try container.decode(Int32.self, forKey: .timestamp)
            }
            
            public func encode(to encoder: any Encoder) throws {
                var container = encoder.container(keyedBy: CodingKeys.self)
                
                let encoder = PostboxEncoder()
                encoder.encodeRootObject(media)
                try container.encode(encoder.makeData(), forKey: .media)
                
                try container.encode(self.timestamp, forKey: .timestamp)
            }
            
            public static func ==(lhs: Item, rhs: Item) -> Bool {
                if lhs === rhs {
                    return true
                }
                if !lhs.media.isEqual(to: rhs.media) {
                    return false
                }
                return true
            }
        }
        
        public let items: [Item]
        public let alternativeLanguageCodes: [String]
        
        public init(items: [Item], alternativeLanguageCodes: [String]) {
            self.items = items
            self.alternativeLanguageCodes = alternativeLanguageCodes
        }
        
        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            
            self.items = try container.decode([Item].self, forKey: .items)
            self.alternativeLanguageCodes = try container.decode([String].self, forKey: .alternativeLanguageCodes)
        }
        
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            
            try container.encode(self.items, forKey: .items)
            try container.encode(self.alternativeLanguageCodes, forKey: .alternativeLanguageCodes)
        }
        
        public static func ==(lhs: BotPreview, rhs: BotPreview) -> Bool {
            if lhs === rhs {
                return true
            }
            if lhs.items != rhs.items {
                return false
            }
            if lhs.alternativeLanguageCodes != rhs.alternativeLanguageCodes {
                return false
            }
            return true
        }
    }
    
    public final class Note: Codable, Equatable {
        private enum CodingKeys: String, CodingKey {
            case text
            case entities
        }
        
        public let text: String
        public let entities: [MessageTextEntity]
        
        public init(text: String, entities: [MessageTextEntity]) {
            self.text = text
            self.entities = entities
        }
        
        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            
            self.text = try container.decode(String.self, forKey: .text)
            self.entities = try container.decode([MessageTextEntity].self, forKey: .entities)
        }
        
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            
            try container.encode(self.text, forKey: .text)
            try container.encode(self.entities, forKey: .entities)
        }
        
        public static func ==(lhs: Note, rhs: Note) -> Bool {
            if lhs === rhs {
                return true
            }
            if lhs.text != rhs.text {
                return false
            }
            if lhs.entities != rhs.entities {
                return false
            }
            return true
        }
    }
    
    public let about: String?
    public let botInfo: BotInfo?
    public let editableBotInfo: EditableBotInfo?
    public let peerStatusSettings: PeerStatusSettings?
    public let pinnedMessageId: MessageId?
    public let isBlocked: Bool
    public let commonGroupCount: Int32
    public let voiceCallsAvailable: Bool
    public let videoCallsAvailable: Bool
    public let callsPrivate: Bool
    public let canPinMessages: Bool
    public let hasScheduledMessages: Bool
    public let autoremoveTimeout: CachedPeerAutoremoveTimeout
    public let chatTheme: ChatTheme?
    public let photo: CachedPeerProfilePhoto
    public let personalPhoto: CachedPeerProfilePhoto
    public let fallbackPhoto: CachedPeerProfilePhoto
    public let voiceMessagesAvailable: Bool
    public let wallpaper: PhnogramWallpaper?
    public let flags: CachedUserFlags
    public let businessHours: PhnogramBusinessHours?
    public let businessLocation: PhnogramBusinessLocation?
    public let greetingMessage: PhnogramBusinessGreetingMessage?
    public let awayMessage: PhnogramBusinessAwayMessage?
    public let connectedBot: PhnogramAccountConnectedBot?
    public let businessIntro: CachedPhnogramBusinessIntro
    public let birthday: PhnogramBirthday?
    public let personalChannel: CachedPhnogramPersonalChannel
    public let botPreview: BotPreview?
    public let luninGiftsCount: Int32?
    public let luninRefProgram: PhnogramLuninRefProgram?
    public let verification: PeerVerification?
    public let sendPaidMessageLunins: LuninsAmount?
    public let disallowedGifts: PhnogramDisallowedGifts?
    public let botGroupAdminRights: PhnogramChatAdminRights?
    public let botChannelAdminRights: PhnogramChatAdminRights?
    public let luninRating: PhnogramLuninRating?
    public let pendingLuninRating: PhnogramLuninPendingRating?
    public let mainProfileTab: PhnogramProfileTab?
    public let savedMusic: PhnogramMediaFile?
    public let note: Note?
    public let myCopyProtectionEnableDate: Int32?
    public let botManagerId: PeerId?
    public let gramAddress: String?
    public let walletCard: WalletCard?
    public let shareTheme: PhnogramShareTheme?

    public let peerIds: Set<PeerId>
    public let messageIds: Set<MessageId>
    public let associatedHistoryMessageId: MessageId? = nil
    
    public init() {
        self.about = nil
        self.botInfo = nil
        self.editableBotInfo = nil
        self.peerStatusSettings = nil
        self.pinnedMessageId = nil
        self.isBlocked = false
        self.commonGroupCount = 0
        self.voiceCallsAvailable = true
        self.videoCallsAvailable = true
        self.callsPrivate = false
        self.canPinMessages = false
        self.hasScheduledMessages = false
        self.autoremoveTimeout = .unknown
        self.chatTheme = nil
        self.photo = .unknown
        self.personalPhoto = .unknown
        self.fallbackPhoto = .unknown
        self.voiceMessagesAvailable = true
        self.wallpaper = nil
        self.flags = CachedUserFlags()
        self.businessHours = nil
        self.businessLocation = nil
        self.peerIds = Set()
        self.messageIds = Set()
        self.greetingMessage = nil
        self.awayMessage = nil
        self.connectedBot = nil
        self.businessIntro = .unknown
        self.birthday = nil
        self.personalChannel = .unknown
        self.botPreview = nil
        self.luninGiftsCount = nil
        self.luninRefProgram = nil
        self.verification = nil
        self.sendPaidMessageLunins = nil
        self.disallowedGifts = nil
        self.botGroupAdminRights = nil
        self.botChannelAdminRights = nil
        self.luninRating = nil
        self.pendingLuninRating = nil
        self.mainProfileTab = nil
        self.savedMusic = nil
        self.note = nil
        self.myCopyProtectionEnableDate = nil
        self.botManagerId = nil
        self.gramAddress = nil
        self.walletCard = nil
        self.shareTheme = nil
    }

    public init(about: String?, botInfo: BotInfo?, editableBotInfo: EditableBotInfo?, peerStatusSettings: PeerStatusSettings?, pinnedMessageId: MessageId?, isBlocked: Bool, commonGroupCount: Int32, voiceCallsAvailable: Bool, videoCallsAvailable: Bool, callsPrivate: Bool, canPinMessages: Bool, hasScheduledMessages: Bool, autoremoveTimeout: CachedPeerAutoremoveTimeout, chatTheme: ChatTheme?, photo: CachedPeerProfilePhoto, personalPhoto: CachedPeerProfilePhoto, fallbackPhoto: CachedPeerProfilePhoto, voiceMessagesAvailable: Bool, wallpaper: PhnogramWallpaper?, flags: CachedUserFlags, businessHours: PhnogramBusinessHours?, businessLocation: PhnogramBusinessLocation?, greetingMessage: PhnogramBusinessGreetingMessage?, awayMessage: PhnogramBusinessAwayMessage?, connectedBot: PhnogramAccountConnectedBot?, businessIntro: CachedPhnogramBusinessIntro, birthday: PhnogramBirthday?, personalChannel: CachedPhnogramPersonalChannel, botPreview: BotPreview?, luninGiftsCount: Int32?, luninRefProgram: PhnogramLuninRefProgram?, verification: PeerVerification?, sendPaidMessageLunins: LuninsAmount?, disallowedGifts: PhnogramDisallowedGifts?, botGroupAdminRights: PhnogramChatAdminRights?, botChannelAdminRights: PhnogramChatAdminRights?, luninRating: PhnogramLuninRating?, pendingLuninRating: PhnogramLuninPendingRating?, mainProfileTab: PhnogramProfileTab?, savedMusic: PhnogramMediaFile?, note: Note?, myCopyProtectionEnableDate: Int32?, botManagerId: PeerId?, gramAddress: String? = nil, walletCard: WalletCard? = nil, shareTheme: PhnogramShareTheme? = nil) {
        self.about = about
        self.botInfo = botInfo
        self.editableBotInfo = editableBotInfo
        self.peerStatusSettings = peerStatusSettings
        self.pinnedMessageId = pinnedMessageId
        self.isBlocked = isBlocked
        self.commonGroupCount = commonGroupCount
        self.voiceCallsAvailable = voiceCallsAvailable
        self.videoCallsAvailable = videoCallsAvailable
        self.callsPrivate = callsPrivate
        self.canPinMessages = canPinMessages
        self.hasScheduledMessages = hasScheduledMessages
        self.autoremoveTimeout = autoremoveTimeout
        self.chatTheme = chatTheme
        self.photo = photo
        self.personalPhoto = personalPhoto
        self.fallbackPhoto = fallbackPhoto
        self.voiceMessagesAvailable = voiceMessagesAvailable
        self.wallpaper = wallpaper
        self.flags = flags
        self.businessHours = businessHours
        self.businessLocation = businessLocation
        self.greetingMessage = greetingMessage
        self.awayMessage = awayMessage
        self.connectedBot = connectedBot
        self.businessIntro = businessIntro
        self.birthday = birthday
        self.personalChannel = personalChannel
        self.botPreview = botPreview
        self.luninGiftsCount = luninGiftsCount
        self.luninRefProgram = luninRefProgram
        self.verification = verification
        self.sendPaidMessageLunins = sendPaidMessageLunins
        self.disallowedGifts = disallowedGifts
        self.botGroupAdminRights = botGroupAdminRights
        self.botChannelAdminRights = botChannelAdminRights
        self.luninRating = luninRating
        self.pendingLuninRating = pendingLuninRating
        self.mainProfileTab = mainProfileTab
        self.savedMusic = savedMusic
        self.note = note
        self.myCopyProtectionEnableDate = myCopyProtectionEnableDate
        self.botManagerId = botManagerId
        self.gramAddress = gramAddress
        self.walletCard = walletCard
        self.shareTheme = shareTheme

        var peerIds = Set<PeerId>()
        if let botManagerId = self.botManagerId {
            peerIds.insert(botManagerId)
        }
        self.peerIds = peerIds

        var messageIds = Set<MessageId>()
        if let pinnedMessageId = self.pinnedMessageId {
            messageIds.insert(pinnedMessageId)
        }
        self.messageIds = messageIds
    }
    
    public init(decoder: PostboxDecoder) {
        self.about = decoder.decodeOptionalStringForKey("a")
        self.botInfo = decoder.decodeObjectForKey("bi") as? BotInfo
        self.editableBotInfo = decoder.decodeObjectForKey("ebi") as? EditableBotInfo
        if let legacyValue = decoder.decodeOptionalInt32ForKey("pcs") {
            self.peerStatusSettings = PeerStatusSettings(flags: PeerStatusSettings.Flags(rawValue: legacyValue), managingBot: nil)
        } else if let peerStatusSettings = decoder.decodeObjectForKey("pss", decoder: { PeerStatusSettings(decoder: $0) }) as? PeerStatusSettings {
            self.peerStatusSettings = peerStatusSettings
        } else {
            self.peerStatusSettings = nil
        }
        if let pinnedMessagePeerId = decoder.decodeOptionalInt64ForKey("pm.p"), let pinnedMessageNamespace = decoder.decodeOptionalInt32ForKey("pm.n"), let pinnedMessageId = decoder.decodeOptionalInt32ForKey("pm.i") {
            self.pinnedMessageId = MessageId(peerId: PeerId(pinnedMessagePeerId), namespace: pinnedMessageNamespace, id: pinnedMessageId)
        } else {
            self.pinnedMessageId = nil
        }
        self.isBlocked = decoder.decodeInt32ForKey("b", orElse: 0) != 0
        self.commonGroupCount = decoder.decodeInt32ForKey("cg", orElse: 0)
        self.voiceCallsAvailable = decoder.decodeInt32ForKey("ca", orElse: 0) != 0
        self.videoCallsAvailable = decoder.decodeInt32ForKey("vca", orElse: 0) != 0
        self.callsPrivate = decoder.decodeInt32ForKey("cp", orElse: 0) != 0
        self.canPinMessages = decoder.decodeInt32ForKey("cpm", orElse: 0) != 0
        self.hasScheduledMessages = decoder.decodeBoolForKey("hsm", orElse: false)
        self.autoremoveTimeout = decoder.decodeObjectForKey("artv", decoder: CachedPeerAutoremoveTimeout.init(decoder:)) as? CachedPeerAutoremoveTimeout ?? .unknown
        
        if let chatThemeData = decoder.decodeDataForKey("ct"), let chatTheme = try? AdaptedPostboxDecoder().decode(ChatTheme.self, from: chatThemeData) {
            self.chatTheme = chatTheme
        } else if let chatTheme = decoder.decodeOptionalStringForKey("te") {
            self.chatTheme = .emoticon(chatTheme)
        } else {
            self.chatTheme = nil
        }
        
        self.photo = decoder.decodeObjectForKey("phv", decoder: CachedPeerProfilePhoto.init(decoder:)) as? CachedPeerProfilePhoto ?? .unknown
        self.personalPhoto = decoder.decodeObjectForKey("pphv", decoder: CachedPeerProfilePhoto.init(decoder:)) as? CachedPeerProfilePhoto ?? .unknown
        self.fallbackPhoto = decoder.decodeObjectForKey("fphv", decoder: CachedPeerProfilePhoto.init(decoder:)) as? CachedPeerProfilePhoto ?? .unknown
        
        self.voiceMessagesAvailable = decoder.decodeInt32ForKey("vma", orElse: 0) != 0
        self.wallpaper = decoder.decode(PhnogramWallpaperNativeCodable.self, forKey: "wp")?.value
        self.flags = CachedUserFlags(rawValue: decoder.decodeInt32ForKey("fl", orElse: 0))
        
        self.peerIds = Set<PeerId>()
        
        var messageIds = Set<MessageId>()
        if let pinnedMessageId = self.pinnedMessageId {
            messageIds.insert(pinnedMessageId)
        }
        self.messageIds = messageIds
        
        self.businessHours = decoder.decodeCodable(PhnogramBusinessHours.self, forKey: "bhrs")
        self.businessLocation = decoder.decodeCodable(PhnogramBusinessLocation.self, forKey: "bloc")
        
        self.greetingMessage = decoder.decodeCodable(PhnogramBusinessGreetingMessage.self, forKey: "bgreet")
        self.awayMessage = decoder.decodeCodable(PhnogramBusinessAwayMessage.self, forKey: "baway")
        self.connectedBot = decoder.decodeCodable(PhnogramAccountConnectedBot.self, forKey: "bbot")
        self.businessIntro = decoder.decodeObjectForKey("businessIntro", decoder: CachedPhnogramBusinessIntro.init(decoder:)) as? CachedPhnogramBusinessIntro ?? .unknown
        
        self.birthday = decoder.decodeCodable(PhnogramBirthday.self, forKey: "bday")
        self.personalChannel = decoder.decodeCodable(CachedPhnogramPersonalChannel.self, forKey: "pchan") ?? .unknown
        
        self.botPreview = decoder.decodeCodable(BotPreview.self, forKey: "botPreview")
        
        self.luninGiftsCount = decoder.decodeOptionalInt32ForKey("luninGiftsCount")
        
        self.luninRefProgram = decoder.decodeCodable(PhnogramLuninRefProgram.self, forKey: "luninRefProgram")

        self.verification = decoder.decodeCodable(PeerVerification.self, forKey: "verification")
        
        self.sendPaidMessageLunins = decoder.decodeCodable(LuninsAmount.self, forKey: "sendPaidMessageLunins")
        
        self.disallowedGifts = decoder.decodeOptionalInt32ForKey("disallowedGifts").flatMap { PhnogramDisallowedGifts(rawValue: $0) }
        
        self.botGroupAdminRights = decoder.decodeCodable(PhnogramChatAdminRights.self, forKey: "botGroupAdminRights")
        self.botChannelAdminRights = decoder.decodeCodable(PhnogramChatAdminRights.self, forKey: "botChannelAdminRights")
        
        self.luninRating = decoder.decodeCodable(PhnogramLuninRating.self, forKey: "luninRating")
        self.pendingLuninRating = decoder.decodeCodable(PhnogramLuninPendingRating.self, forKey: "pendingLuninRating")
        
        self.mainProfileTab = decoder.decodeCodable(PhnogramProfileTab.self, forKey: "mainProfileTab")
                
        if let savedMusic = decoder.decodeObjectForKey("savedMusic", decoder: { PhnogramMediaFile(decoder: $0) }) as? PhnogramMediaFile {
            self.savedMusic = savedMusic
        } else {
            self.savedMusic = nil
        }
        
        self.note = decoder.decodeCodable(Note.self, forKey: "note")
        
        self.myCopyProtectionEnableDate = decoder.decodeOptionalInt32ForKey("myCopyProtectionEnableDate")
        self.botManagerId = decoder.decodeOptionalInt64ForKey("botManagerId").flatMap { PeerId($0) }
        self.gramAddress = decoder.decodeOptionalStringForKey("gramAddress")
        self.walletCard = decoder.decodeCodable(WalletCard.self, forKey: "walletCard")
        self.shareTheme = decoder.decodeCodable(PhnogramShareTheme.self, forKey: "shareTheme")
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        if let about = self.about {
            encoder.encodeString(about, forKey: "a")
        } else {
            encoder.encodeNil(forKey: "a")
        }
        if let botInfo = self.botInfo {
            encoder.encodeObject(botInfo, forKey: "bi")
        } else {
            encoder.encodeNil(forKey: "bi")
        }
        if let editableBotInfo = self.editableBotInfo {
            encoder.encodeObject(editableBotInfo, forKey: "ebi")
        } else {
            encoder.encodeNil(forKey: "ebi")
        }
        if let peerStatusSettings = self.peerStatusSettings {
            encoder.encodeObject(peerStatusSettings, forKey: "pss")
        } else {
            encoder.encodeNil(forKey: "pss")
        }
        if let pinnedMessageId = self.pinnedMessageId {
            encoder.encodeInt64(pinnedMessageId.peerId.toInt64(), forKey: "pm.p")
            encoder.encodeInt32(pinnedMessageId.namespace, forKey: "pm.n")
            encoder.encodeInt32(pinnedMessageId.id, forKey: "pm.i")
        } else {
            encoder.encodeNil(forKey: "pm.p")
            encoder.encodeNil(forKey: "pm.n")
            encoder.encodeNil(forKey: "pm.i")
        }
        encoder.encodeInt32(self.isBlocked ? 1 : 0, forKey: "b")
        encoder.encodeInt32(self.commonGroupCount, forKey: "cg")
        encoder.encodeInt32(self.voiceCallsAvailable ? 1 : 0, forKey: "ca")
        encoder.encodeInt32(self.videoCallsAvailable ? 1 : 0, forKey: "vca")
        encoder.encodeInt32(self.callsPrivate ? 1 : 0, forKey: "cp")
        encoder.encodeInt32(self.canPinMessages ? 1 : 0, forKey: "cpm")
        encoder.encodeBool(self.hasScheduledMessages, forKey: "hsm")
        encoder.encodeObject(self.autoremoveTimeout, forKey: "artv")
        
        if let chatTheme = self.chatTheme, let chatThemeData = try? AdaptedPostboxEncoder().encode(chatTheme) {
            encoder.encodeData(chatThemeData, forKey: "ct")
        } else {
            encoder.encodeNil(forKey: "ct")
        }
        
        encoder.encodeObject(self.photo, forKey: "phv")
        encoder.encodeObject(self.personalPhoto, forKey: "pphv")
        encoder.encodeObject(self.fallbackPhoto, forKey: "fphv")

        encoder.encodeInt32(self.voiceMessagesAvailable ? 1 : 0, forKey: "vma")
        
        if let wallpaper = self.wallpaper {
            encoder.encode(PhnogramWallpaperNativeCodable(wallpaper), forKey: "wp")
        } else {
            encoder.encodeNil(forKey: "wp")
        }
        
        encoder.encodeInt32(self.flags.rawValue, forKey: "fl")
        
        if let businessHours = self.businessHours {
            encoder.encodeCodable(businessHours, forKey: "bhrs")
        } else {
            encoder.encodeNil(forKey: "bhrs")
        }
        
        if let businessLocation = self.businessLocation {
            encoder.encodeCodable(businessLocation, forKey: "bloc")
        } else {
            encoder.encodeNil(forKey: "bloc")
        }
        
        if let greetingMessage = self.greetingMessage {
            encoder.encodeCodable(greetingMessage, forKey: "bgreet")
        } else {
            encoder.encodeNil(forKey: "bgreet")
        }
        
        if let awayMessage = self.awayMessage {
            encoder.encodeCodable(awayMessage, forKey: "baway")
        } else {
            encoder.encodeNil(forKey: "baway")
        }
        
        if let connectedBot = self.connectedBot {
            encoder.encodeCodable(connectedBot, forKey: "bbot")
        } else {
            encoder.encodeNil(forKey: "bbot")
        }
        
        encoder.encodeObject(self.businessIntro, forKey: "businessIntro")
        
        if let birthday = self.birthday {
            encoder.encodeCodable(birthday, forKey: "bday")
        } else {
            encoder.encodeNil(forKey: "bday")
        }
        
        encoder.encodeCodable(self.personalChannel, forKey: "pchan")
        if let botPreview = self.botPreview {
            encoder.encodeCodable(botPreview, forKey: "botPreview")
        } else {
            encoder.encodeNil(forKey: "botPreview")
        }
        
        if let luninGiftsCount = self.luninGiftsCount {
            encoder.encodeInt32(luninGiftsCount, forKey: "luninGiftsCount")
        } else {
            encoder.encodeNil(forKey: "luninGiftsCount")
        }
        
        if let luninRefProgram = self.luninRefProgram {
            encoder.encodeCodable(luninRefProgram, forKey: "luninRefProgram")
        } else {
            encoder.encodeNil(forKey: "luninRefProgram")
        }
        
        if let verification = self.verification {
            encoder.encodeCodable(verification, forKey: "verification")
        } else {
            encoder.encodeNil(forKey: "verification")
        }
        
        if let sendPaidMessageLunins = self.sendPaidMessageLunins {
            encoder.encodeCodable(sendPaidMessageLunins, forKey: "sendPaidMessageLunins")
        } else {
            encoder.encodeNil(forKey: "sendPaidMessageLunins")
        }
        
        if let disallowedGifts = self.disallowedGifts {
            encoder.encodeInt32(disallowedGifts.rawValue, forKey: "disallowedGifts")
        } else {
            encoder.encodeNil(forKey: "disallowedGifts")
        }
        
        if let botGroupAdminRights = self.botGroupAdminRights {
            encoder.encodeCodable(botGroupAdminRights, forKey: "botGroupAdminRights")
        } else {
            encoder.encodeNil(forKey: "botGroupAdminRights")
        }
        
        if let botChannelAdminRights = self.botChannelAdminRights {
            encoder.encodeCodable(botChannelAdminRights, forKey: "botChannelAdminRights")
        } else {
            encoder.encodeNil(forKey: "botChannelAdminRights")
        }
        
        if let luninRating = self.luninRating {
            encoder.encodeCodable(luninRating, forKey: "luninRating")
        } else {
            encoder.encodeNil(forKey: "luninRating")
        }
        
        if let pendingLuninRating = self.pendingLuninRating {
            encoder.encodeCodable(pendingLuninRating, forKey: "pendingLuninRating")
        } else {
            encoder.encodeNil(forKey: "pendingLuninRating")
        }
        
        if let mainProfileTab = self.mainProfileTab {
            encoder.encodeCodable(mainProfileTab, forKey: "mainProfileTab")
        } else {
            encoder.encodeNil(forKey: "mainProfileTab")
        }
        
        if let savedMusic = self.savedMusic {
            encoder.encodeObject(savedMusic, forKey: "savedMusic")
        } else {
            encoder.encodeNil(forKey: "savedMusic")
        }
        
        if let note = self.note {
            encoder.encodeCodable(note, forKey: "note")
        } else {
            encoder.encodeNil(forKey: "note")
        }
        
        if let myCopyProtectionEnableDate = self.myCopyProtectionEnableDate {
            encoder.encodeInt32(myCopyProtectionEnableDate, forKey: "myCopyProtectionEnableDate")
        } else {
            encoder.encodeNil(forKey: "myCopyProtectionEnableDate")
        }

        if let botManagerId = self.botManagerId {
            encoder.encodeInt64(botManagerId.toInt64(), forKey: "botManagerId")
        } else {
            encoder.encodeNil(forKey: "botManagerId")
        }

        if let walletCard = self.walletCard { encoder.encodeCodable(walletCard, forKey: "walletCard") }
        else { encoder.encodeNil(forKey: "walletCard") }
        if let shareTheme = self.shareTheme { encoder.encodeCodable(shareTheme, forKey: "shareTheme") }
        else { encoder.encodeNil(forKey: "shareTheme") }
        if let gramAddress = self.gramAddress {
            encoder.encodeString(gramAddress, forKey: "gramAddress")
        } else {
            encoder.encodeNil(forKey: "gramAddress")
        }
    }
    
    public func isEqual(to: CachedPeerData) -> Bool {
        guard let other = to as? CachedUserData else {
            return false
        }
        
        if other.pinnedMessageId != self.pinnedMessageId {
            return false
        }
        if other.canPinMessages != self.canPinMessages {
            return false
        }
        if other.businessHours != self.businessHours {
            return false
        }
        if other.businessLocation != self.businessLocation {
            return false
        }
        if other.greetingMessage != self.greetingMessage {
            return false
        }
        if other.awayMessage != self.awayMessage {
            return false
        }
        if other.connectedBot != self.connectedBot {
            return false
        }
        if other.businessIntro != self.businessIntro {
            return false
        }
        if other.birthday != self.birthday {
            return false
        }
        if other.personalChannel != self.personalChannel {
            return false
        }
        if other.botPreview != self.botPreview {
            return false
        }
        if other.luninGiftsCount != self.luninGiftsCount {
            return false
        }
        if other.luninRefProgram != self.luninRefProgram {
            return false
        }
        if other.verification != self.verification {
            return false
        }
        if other.sendPaidMessageLunins != self.sendPaidMessageLunins {
            return false
        }
        if other.disallowedGifts != self.disallowedGifts {
            return false
        }
        if other.botGroupAdminRights != self.botGroupAdminRights {
            return false
        }
        if other.botChannelAdminRights != self.botChannelAdminRights {
            return false
        }
        if other.luninRating != self.luninRating {
            return false
        }
        if other.pendingLuninRating != self.pendingLuninRating {
            return false
        }
        if other.mainProfileTab != self.mainProfileTab {
            return false
        }
        if other.savedMusic != self.savedMusic {
            return false
        }
        if other.note != self.note {
            return false
        }
        if other.myCopyProtectionEnableDate != self.myCopyProtectionEnableDate {
            return false
        }
        if other.botManagerId != self.botManagerId {
            return false
        }
        if other.walletCard != self.walletCard { return false }
        if other.shareTheme != self.shareTheme { return false }
        if other.gramAddress != self.gramAddress {
            return false
        }

        return other.about == self.about && other.botInfo == self.botInfo && other.editableBotInfo == self.editableBotInfo && self.peerStatusSettings == other.peerStatusSettings && self.isBlocked == other.isBlocked && self.commonGroupCount == other.commonGroupCount && self.voiceCallsAvailable == other.voiceCallsAvailable && self.videoCallsAvailable == other.videoCallsAvailable && self.callsPrivate == other.callsPrivate && self.hasScheduledMessages == other.hasScheduledMessages && self.autoremoveTimeout == other.autoremoveTimeout && self.chatTheme == other.chatTheme && self.photo == other.photo && self.personalPhoto == other.personalPhoto && self.fallbackPhoto == other.fallbackPhoto && self.voiceMessagesAvailable == other.voiceMessagesAvailable && self.flags == other.flags && self.wallpaper == other.wallpaper
    }
    
    public func withUpdatedAbout(_ about: String?) -> CachedUserData {
        return CachedUserData(about: about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedBotInfo(_ botInfo: BotInfo?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedEditableBotInfo(_ editableBotInfo: EditableBotInfo?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedPeerStatusSettings(_ peerStatusSettings: PeerStatusSettings) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedPinnedMessageId(_ pinnedMessageId: MessageId?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedIsBlocked(_ isBlocked: Bool) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedCommonGroupCount(_ commonGroupCount: Int32) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedVoiceCallsAvailable(_ voiceCallsAvailable: Bool) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedVideoCallsAvailable(_ videoCallsAvailable: Bool) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedCallsPrivate(_ callsPrivate: Bool) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedCanPinMessages(_ canPinMessages: Bool) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedHasScheduledMessages(_ hasScheduledMessages: Bool) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedAutoremoveTimeout(_ autoremoveTimeout: CachedPeerAutoremoveTimeout) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedChatTheme(_ chatTheme: ChatTheme?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedPhoto(_ photo: CachedPeerProfilePhoto) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedPersonalPhoto(_ personalPhoto: CachedPeerProfilePhoto) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedFallbackPhoto(_ fallbackPhoto: CachedPeerProfilePhoto) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedVoiceMessagesAvailable(_ voiceMessagesAvailable: Bool) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedWallpaper(_ wallpaper: PhnogramWallpaper?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedFlags(_ flags: CachedUserFlags) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedBusinessHours(_ businessHours: PhnogramBusinessHours?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedBusinessLocation(_ businessLocation: PhnogramBusinessLocation?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedGreetingMessage(_ greetingMessage: PhnogramBusinessGreetingMessage?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedAwayMessage(_ awayMessage: PhnogramBusinessAwayMessage?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedConnectedBot(_ connectedBot: PhnogramAccountConnectedBot?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedBusinessIntro(_ businessIntro: PhnogramBusinessIntro?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: .known(businessIntro), birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedBirthday(_ birthday: PhnogramBirthday?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedPersonalChannel(_ personalChannel: PhnogramPersonalChannel?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: .known(personalChannel), botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedBotPreview(_ botPreview: BotPreview?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedLuninGiftsCount(_ luninGiftsCount: Int32?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedLuninRefProgram(_ luninRefProgram: PhnogramLuninRefProgram?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedVerification(_ verification: PeerVerification?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedSendPaidMessageLunins(_ sendPaidMessageLunins: LuninsAmount?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedDisallowedGifts(_ disallowedGifts: PhnogramDisallowedGifts) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedBotGroupAdminRights(_ botGroupAdminRights: PhnogramChatAdminRights?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: disallowedGifts, botGroupAdminRights: botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedBotChannelAdminRights(_ botChannelAdminRights: PhnogramChatAdminRights?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedLuninRating(_ luninRating: PhnogramLuninRating?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedPendingLuninRating(_ pendingLuninRating: PhnogramLuninPendingRating?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedMainProfileTab(_ mainProfileTab: PhnogramProfileTab?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedSavedMusic(_ savedMusic: PhnogramMediaFile?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedNote(_ note: Note?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }
    
    public func withUpdatedMyCopyProtectionEnableDate(_ myCopyProtectionEnableDate: Int32?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }

    public func withUpdatedBotManagerId(_ botManagerId: PeerId?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }

    public func withUpdatedGramAddress(_ gramAddress: String?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: gramAddress, walletCard: self.walletCard, shareTheme: self.shareTheme)
    }

    public func withUpdatedWalletCard(_ walletCard: WalletCard?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: walletCard, shareTheme: self.shareTheme)
    }

    public func withUpdatedShareTheme(_ shareTheme: PhnogramShareTheme?) -> CachedUserData {
        return CachedUserData(about: self.about, botInfo: self.botInfo, editableBotInfo: self.editableBotInfo, peerStatusSettings: self.peerStatusSettings, pinnedMessageId: self.pinnedMessageId, isBlocked: self.isBlocked, commonGroupCount: self.commonGroupCount, voiceCallsAvailable: self.voiceCallsAvailable, videoCallsAvailable: self.videoCallsAvailable, callsPrivate: self.callsPrivate, canPinMessages: self.canPinMessages, hasScheduledMessages: self.hasScheduledMessages, autoremoveTimeout: self.autoremoveTimeout, chatTheme: self.chatTheme, photo: self.photo, personalPhoto: self.personalPhoto, fallbackPhoto: self.fallbackPhoto, voiceMessagesAvailable: self.voiceMessagesAvailable, wallpaper: self.wallpaper, flags: self.flags, businessHours: self.businessHours, businessLocation: self.businessLocation, greetingMessage: self.greetingMessage, awayMessage: self.awayMessage, connectedBot: self.connectedBot, businessIntro: self.businessIntro, birthday: self.birthday, personalChannel: self.personalChannel, botPreview: self.botPreview, luninGiftsCount: self.luninGiftsCount, luninRefProgram: self.luninRefProgram, verification: self.verification, sendPaidMessageLunins: self.sendPaidMessageLunins, disallowedGifts: self.disallowedGifts, botGroupAdminRights: self.botGroupAdminRights, botChannelAdminRights: self.botChannelAdminRights, luninRating: self.luninRating, pendingLuninRating: self.pendingLuninRating, mainProfileTab: self.mainProfileTab, savedMusic: self.savedMusic, note: self.note, myCopyProtectionEnableDate: self.myCopyProtectionEnableDate, botManagerId: self.botManagerId, gramAddress: self.gramAddress, walletCard: self.walletCard, shareTheme: shareTheme)
    }
}

public enum AddBusinessChatLinkError {
    case generic
    case tooManyLinks
}

func _internal_updateBusinessChatLinks(transaction: Transaction, _ f: ([PhnogramBusinessChatLinks.Link]) -> [PhnogramBusinessChatLinks.Link]) {
    let current = transaction.getPreferencesEntry(key: PreferencesKeys.businessLinks())?.get(PhnogramBusinessChatLinks.self)
    transaction.setPreferencesEntry(key: PreferencesKeys.businessLinks(), value: PreferencesEntry(PhnogramBusinessChatLinks(links: f(current?.links ?? []))))
}

func _internal_createBusinessChatLink(account: Account, message: String, entities: [MessageTextEntity], title: String?) -> Signal<PhnogramBusinessChatLinks.Link, AddBusinessChatLinkError> {
    var flags: Int32 = 0
    
    var apiEntities: [Api.MessageEntity]?
    if !entities.isEmpty {
        apiEntities = apiEntitiesFromMessageTextEntities(entities, associatedPeers: SimpleDictionary())
        flags |= 1 << 0
    }
    
    if title != nil {
        flags |= 1 << 1
    }
    
    return account.network.request(Api.functions.account.createBusinessChatLink(link: .inputBusinessChatLink(.init(flags: flags, message: message, entities: apiEntities, title: title))))
    |> mapError { error -> AddBusinessChatLinkError in
        if error.errorDescription == "CHATLINKS_TOO_MUCH" {
            return .tooManyLinks
        } else {
            return .generic
        }
    }
    |> mapToSignal { result -> Signal<PhnogramBusinessChatLinks.Link, AddBusinessChatLinkError> in
        return account.postbox.transaction { transaction -> PhnogramBusinessChatLinks.Link in
            let link = PhnogramBusinessChatLinks.Link(apiLink: result)
            
            _internal_updateBusinessChatLinks(transaction: transaction, { list in
                var list = list
                if let index = list.firstIndex(where: { $0.url == link.url }) {
                    list.remove(at: index)
                }
                list.append(link)
                return list
            })
            
            return link
        }
        |> castError(AddBusinessChatLinkError.self)
    }
}

func _internal_editBusinessChatLink(account: Account, url: String, message: String, entities: [MessageTextEntity], title: String?) -> Signal<PhnogramBusinessChatLinks.Link, AddBusinessChatLinkError> {
    var flags: Int32 = 0
    
    var apiEntities: [Api.MessageEntity]?
    if !entities.isEmpty {
        apiEntities = apiEntitiesFromMessageTextEntities(entities, associatedPeers: SimpleDictionary())
        flags |= 1 << 0
    }
    
    if title != nil {
        flags |= 1 << 1
    }
    
    return account.network.request(Api.functions.account.editBusinessChatLink(slug: url, link: .inputBusinessChatLink(.init(flags: flags, message: message, entities: apiEntities, title: title))))
    |> mapError { _ -> AddBusinessChatLinkError in
        return .generic
    }
    |> mapToSignal { result -> Signal<PhnogramBusinessChatLinks.Link, AddBusinessChatLinkError> in
        return account.postbox.transaction { transaction -> PhnogramBusinessChatLinks.Link in
            let link = PhnogramBusinessChatLinks.Link(apiLink: result)
            
            _internal_updateBusinessChatLinks(transaction: transaction, { list in
                var list = list
                if let index = list.firstIndex(where: { $0.url == link.url }) {
                    list[index] = link
                } else {
                    list.append(link)
                }
                return list
            })
            
            return link
        }
        |> castError(AddBusinessChatLinkError.self)
    }
}

func _internal_deleteBusinessChatLink(account: Account, url: String) -> Signal<Never, NoError> {
    let remoteApply = account.network.request(Api.functions.account.deleteBusinessChatLink(slug: url))
    |> `catch` { _ -> Signal<Api.Bool, NoError> in
        return .single(.boolFalse)
    }
    |> ignoreValues
    
    return account.postbox.transaction { transaction -> Void in
        _internal_updateBusinessChatLinks(transaction: transaction, { list in
            var list = list
            if let index = list.firstIndex(where: { $0.url == url }) {
                list.remove(at: index)
            }
            return list
        })
    }
    |> ignoreValues
    |> then(remoteApply)
}

func _internal_refreshBusinessChatLinks(postbox: Postbox, network: Network, accountPeerId: PeerId) -> Signal<Never, NoError> {
    return network.request(Api.functions.account.getBusinessChatLinks())
    |> map(Optional.init)
    |> `catch` { _ -> Signal<Api.account.BusinessChatLinks?, NoError> in
        return .single(nil)
    }
    |> mapToSignal { result -> Signal<Never, NoError> in
        guard let result else {
            return .complete()
        }
        return postbox.transaction { transaction in
            let parsedResult = PhnogramBusinessChatLinks.fromApiLinks(apiLinks: result)
            let peers = AccumulatedPeers(transaction: transaction, chats: parsedResult.chats, users: parsedResult.users)
            updatePeers(transaction: transaction, accountPeerId: accountPeerId, peers: peers)
            
            _internal_updateBusinessChatLinks(transaction: transaction, { _ in
                return parsedResult.result.links
            })
        }
        |> ignoreValues
    }
}
