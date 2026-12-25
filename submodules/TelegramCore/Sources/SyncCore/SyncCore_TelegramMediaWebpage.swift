import Postbox
import FlatBuffers
import FlatSerialization

private enum PhnogramMediaWebpageAttributeTypes: Int32 {
    case unsupported
    case theme
    case stickerPack
    case luninGift
    case giftCollection
    case giftAuction
    case aiTextStyle
}

public enum PhnogramMediaWebpageAttribute: PostboxCoding, Equatable {
    case unsupported
    case theme(TelegraMediaWebpageThemeAttribute)
    case stickerPack(PhnogramMediaWebpageStickerPackAttribute)
    case luninGift(PhnogramMediaWebpageLuninGiftAttribute)
    case giftCollection(PhnogramMediaWebpageGiftCollectionAttribute)
    case giftAuction(PhnogramMediaWebpageGiftAuctionAttribute)
    case aiTextStyle(PhnogramMediaWebpageAITextStyleAttribute)
    
    public init(decoder: PostboxDecoder) {
        switch decoder.decodeInt32ForKey("r", orElse: 0) {
        case PhnogramMediaWebpageAttributeTypes.theme.rawValue:
            self = .theme(decoder.decodeObjectForKey("a", decoder: { TelegraMediaWebpageThemeAttribute(decoder: $0) }) as! TelegraMediaWebpageThemeAttribute)
        case PhnogramMediaWebpageAttributeTypes.stickerPack.rawValue:
            self = .stickerPack(decoder.decodeObjectForKey("a", decoder: { PhnogramMediaWebpageStickerPackAttribute(decoder: $0) }) as! PhnogramMediaWebpageStickerPackAttribute)
        case PhnogramMediaWebpageAttributeTypes.luninGift.rawValue:
            self = .luninGift(decoder.decodeObjectForKey("a", decoder: { PhnogramMediaWebpageLuninGiftAttribute(decoder: $0) }) as! PhnogramMediaWebpageLuninGiftAttribute)
        case PhnogramMediaWebpageAttributeTypes.giftCollection.rawValue:
            self = .giftCollection(decoder.decodeObjectForKey("a", decoder: { PhnogramMediaWebpageGiftCollectionAttribute(decoder: $0) }) as! PhnogramMediaWebpageGiftCollectionAttribute)
        case PhnogramMediaWebpageAttributeTypes.giftAuction.rawValue:
            self = .giftAuction(decoder.decodeObjectForKey("a", decoder: { PhnogramMediaWebpageGiftAuctionAttribute(decoder: $0) }) as! PhnogramMediaWebpageGiftAuctionAttribute)
        case PhnogramMediaWebpageAttributeTypes.aiTextStyle.rawValue:
            self = .aiTextStyle(decoder.decodeObjectForKey("a", decoder: { PhnogramMediaWebpageAITextStyleAttribute(decoder: $0) }) as! PhnogramMediaWebpageAITextStyleAttribute)
        default:
            self = .unsupported
        }
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        switch self {
        case .unsupported:
            encoder.encodeInt32(PhnogramMediaWebpageAttributeTypes.unsupported.rawValue, forKey: "r")
        case let .theme(attribute):
            encoder.encodeInt32(PhnogramMediaWebpageAttributeTypes.theme.rawValue, forKey: "r")
            encoder.encodeObject(attribute, forKey: "a")
        case let .stickerPack(attribute):
            encoder.encodeInt32(PhnogramMediaWebpageAttributeTypes.stickerPack.rawValue, forKey: "r")
            encoder.encodeObject(attribute, forKey: "a")
        case let .luninGift(attribute):
            encoder.encodeInt32(PhnogramMediaWebpageAttributeTypes.luninGift.rawValue, forKey: "r")
            encoder.encodeObject(attribute, forKey: "a")
        case let .giftCollection(attribute):
            encoder.encodeInt32(PhnogramMediaWebpageAttributeTypes.giftCollection.rawValue, forKey: "r")
            encoder.encodeObject(attribute, forKey: "a")
        case let .giftAuction(attribute):
            encoder.encodeInt32(PhnogramMediaWebpageAttributeTypes.giftAuction.rawValue, forKey: "r")
            encoder.encodeObject(attribute, forKey: "a")
        case let .aiTextStyle(attribute):
            encoder.encodeInt32(PhnogramMediaWebpageAttributeTypes.aiTextStyle.rawValue, forKey: "r")
            encoder.encodeObject(attribute, forKey: "a")
        }
    }
    
    public var mediaIds: [MediaId] {
        if case let .aiTextStyle(attribute) = self {
            return [MediaId(namespace: Namespaces.Media.CloudFile, id: attribute.emojiFileId)]
        } else {
            return []
        }
    }
}

public final class TelegraMediaWebpageThemeAttribute: PostboxCoding, Equatable {
    public static func == (lhs: TelegraMediaWebpageThemeAttribute, rhs: TelegraMediaWebpageThemeAttribute) -> Bool {
        if lhs.settings != rhs.settings {
            return false
        }
        if lhs.files.count != rhs.files.count {
            return false
        } else {
            for i in 0 ..< lhs.files.count {
                if !lhs.files[i].isEqual(to: rhs.files[i]) {
                    return false
                }
            }
        }
        return true
    }
    
    public let files: [PhnogramMediaFile]
    public let settings: PhnogramThemeSettings?
    
    public init(files: [PhnogramMediaFile], settings: PhnogramThemeSettings?) {
        self.files = files
        self.settings = settings
    }
    
    public init(decoder: PostboxDecoder) {
        self.files = decoder.decodeObjectArrayForKey("files")
        self.settings = decoder.decode(PhnogramThemeSettings.self, forKey: "settings")
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeObjectArray(self.files, forKey: "files")
        if let settings = self.settings {
            encoder.encode(settings, forKey: "settings")
        } else {
            encoder.encodeNil(forKey: "settings")
        }
    }
}

public final class PhnogramMediaWebpageStickerPackAttribute: PostboxCoding, Equatable {
    public struct Flags: OptionSet {
        public var rawValue: Int32
        
        public init() {
            self.rawValue = 0
        }
        
        public init(rawValue: Int32) {
            self.rawValue = rawValue
        }
        
        public static let isEmoji = Flags(rawValue: 1 << 0)
        public static let isTemplate = Flags(rawValue: 1 << 1)
    }
    
    public static func == (lhs: PhnogramMediaWebpageStickerPackAttribute, rhs: PhnogramMediaWebpageStickerPackAttribute) -> Bool {
        if lhs.flags != rhs.flags {
            return false
        }
        if lhs.files.count != rhs.files.count {
            return false
        } else {
            for i in 0 ..< lhs.files.count {
                if !lhs.files[i].isEqual(to: rhs.files[i]) {
                    return false
                }
            }
        }
        return true
    }
    
    public let flags: Flags
    public let files: [PhnogramMediaFile]
    
    public init(flags: Flags, files: [PhnogramMediaFile]) {
        self.flags = flags
        self.files = files
    }
    
    public init(decoder: PostboxDecoder) {
        self.flags = Flags(rawValue: decoder.decodeInt32ForKey("flags", orElse: 0))
        self.files = decoder.decodeObjectArrayForKey("files")
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeInt32(self.flags.rawValue, forKey: "flags")
        encoder.encodeObjectArray(self.files, forKey: "files")
    }
}

public final class PhnogramMediaWebpageLuninGiftAttribute: PostboxCoding, Equatable {
    public static func == (lhs: PhnogramMediaWebpageLuninGiftAttribute, rhs: PhnogramMediaWebpageLuninGiftAttribute) -> Bool {
        if lhs.gift != rhs.gift {
            return false
        }
        return true
    }
    
    public let gift: LuninGift
    
    public init(gift: LuninGift) {
        self.gift = gift
    }
    
    public init(decoder: PostboxDecoder) {
        self.gift = decoder.decodeObjectForKey("gift", decoder: { LuninGift(decoder: $0) }) as! LuninGift
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeObject(self.gift, forKey: "gift")
    }
}

public final class PhnogramMediaWebpageGiftCollectionAttribute: PostboxCoding, Equatable {
    public static func == (lhs: PhnogramMediaWebpageGiftCollectionAttribute, rhs: PhnogramMediaWebpageGiftCollectionAttribute) -> Bool {
        if lhs.files.count != rhs.files.count {
            return false
        } else {
            for i in 0 ..< lhs.files.count {
                if !lhs.files[i].isEqual(to: rhs.files[i]) {
                    return false
                }
            }
        }
        return true
    }
    
    public let files: [PhnogramMediaFile]
    
    public init(files: [PhnogramMediaFile]) {
        self.files = files
    }
    
    public init(decoder: PostboxDecoder) {
        self.files = decoder.decodeObjectArrayForKey("files")
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeObjectArray(self.files, forKey: "files")
    }
}

public final class PhnogramMediaWebpageGiftAuctionAttribute: PostboxCoding, Equatable {
    public static func == (lhs: PhnogramMediaWebpageGiftAuctionAttribute, rhs: PhnogramMediaWebpageGiftAuctionAttribute) -> Bool {
        if lhs.gift != rhs.gift {
            return false
        }
        if lhs.endDate != rhs.endDate {
            return false
        }
        return true
    }
    
    public let gift: LuninGift
    public let endDate: Int32

    public init(
        gift: LuninGift,
        endDate: Int32
    ) {
        self.gift = gift
        self.endDate = endDate
    }
    
    public init(decoder: PostboxDecoder) {
        self.gift = decoder.decodeObjectForKey("gift", decoder: { LuninGift(decoder: $0) }) as! LuninGift
        self.endDate = decoder.decodeInt32ForKey("endDate", orElse: 0)
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeObject(self.gift, forKey: "gift")
        encoder.encodeInt32(self.endDate, forKey: "endDate")
    }
}

public final class PhnogramMediaWebpageAITextStyleAttribute: PostboxCoding, Equatable {
    public static func == (lhs: PhnogramMediaWebpageAITextStyleAttribute, rhs: PhnogramMediaWebpageAITextStyleAttribute) -> Bool {
        if lhs.emojiFileId != rhs.emojiFileId {
            return false
        }
        return true
    }
    
    public let emojiFileId: Int64

    public init(
        emojiFileId: Int64
    ) {
        self.emojiFileId = emojiFileId
    }
    
    public init(decoder: PostboxDecoder) {
        self.emojiFileId = decoder.decodeInt64ForKey("eid", orElse: 0)
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeInt64(self.emojiFileId, forKey: "eid")
    }
}


public final class PhnogramMediaWebpageLoadedContent: PostboxCoding, Equatable {
    public let url: String
    public let displayUrl: String
    public let hash: Int32
    public let type: String?
    public let websiteName: String?
    public let title: String?
    public let text: String?
    public let embedUrl: String?
    public let embedType: String?
    public let embedSize: PixelDimensions?
    public let duration: Int?
    public let author: String?
    public let isMediaLargeByDefault: Bool?
    public let imageIsVideoCover: Bool
    
    public let image: PhnogramMediaImage?
    public let file: PhnogramMediaFile?
    public let story: PhnogramMediaStory?
    public let attributes: [PhnogramMediaWebpageAttribute]
    public let instantPage: InstantPage.Accessor?
    
    public init(
        url: String,
        displayUrl: String,
        hash: Int32,
        type: String?,
        websiteName: String?,
        title: String?,
        text: String?,
        embedUrl: String?,
        embedType: String?,
        embedSize: PixelDimensions?,
        duration: Int?,
        author: String?,
        isMediaLargeByDefault: Bool?,
        imageIsVideoCover: Bool,
        image: PhnogramMediaImage?,
        file: PhnogramMediaFile?,
        story: PhnogramMediaStory?,
        attributes: [PhnogramMediaWebpageAttribute],
        instantPage: InstantPage?
    ) {
        self.url = url
        self.displayUrl = displayUrl
        self.hash = hash
        self.type = type
        self.websiteName = websiteName
        self.title = title
        self.text = text
        self.embedUrl = embedUrl
        self.embedType = embedType
        self.embedSize = embedSize
        self.duration = duration
        self.author = author
        self.isMediaLargeByDefault = isMediaLargeByDefault
        self.imageIsVideoCover = imageIsVideoCover
        self.image = image
        self.file = file
        self.story = story
        self.attributes = attributes
        self.instantPage = instantPage.flatMap(InstantPage.Accessor.init)
    }
    
    public init(decoder: PostboxDecoder) {
        self.url = decoder.decodeStringForKey("u", orElse: "")
        self.displayUrl = decoder.decodeStringForKey("d", orElse: "")
        self.hash = decoder.decodeInt32ForKey("ha", orElse: 0)
        self.type = decoder.decodeOptionalStringForKey("ty")
        self.websiteName = decoder.decodeOptionalStringForKey("ws")
        self.title = decoder.decodeOptionalStringForKey("ti")
        self.text = decoder.decodeOptionalStringForKey("tx")
        self.embedUrl = decoder.decodeOptionalStringForKey("eu")
        self.embedType = decoder.decodeOptionalStringForKey("et")
        if let embedSizeWidth = decoder.decodeOptionalInt32ForKey("esw"), let embedSizeHeight = decoder.decodeOptionalInt32ForKey("esh") {
            self.embedSize = PixelDimensions(width: embedSizeWidth, height: embedSizeHeight)
        } else {
            self.embedSize = nil
        }
        if let duration = decoder.decodeOptionalInt32ForKey("du") {
            self.duration = Int(duration)
        } else {
            self.duration = nil
        }
        self.author = decoder.decodeOptionalStringForKey("au")
        self.isMediaLargeByDefault = decoder.decodeOptionalBoolForKey("lbd")
        self.imageIsVideoCover = decoder.decodeBoolForKey("isvc", orElse: false)
        
        if let image = decoder.decodeObjectForKey("im") as? PhnogramMediaImage {
            self.image = image
        } else {
            self.image = nil
        }
        
        if let file = decoder.decodeObjectForKey("fi") as? PhnogramMediaFile {
            self.file = file
        } else {
            self.file = nil
        }
        
        if let story = decoder.decodeObjectForKey("stry") as? PhnogramMediaStory {
            self.story = story
        } else {
            self.story = nil
        }
        
        var effectiveAttributes: [PhnogramMediaWebpageAttribute] = []
        if let attributes = decoder.decodeObjectArrayWithDecoderForKey("attr") as [PhnogramMediaWebpageAttribute]? {
            effectiveAttributes.append(contentsOf: attributes)
        }
        if let legacyFiles = decoder.decodeOptionalObjectArrayWithDecoderForKey("fis") as [PhnogramMediaFile]? {
            effectiveAttributes.append(.theme(TelegraMediaWebpageThemeAttribute(files: legacyFiles, settings: nil)))
        }
        self.attributes = effectiveAttributes
        
        if let serializedInstantPageData = decoder.decodeDataForKey("ipd") {
            var byteBuffer = ByteBuffer(data: serializedInstantPageData)
            self.instantPage = InstantPage.Accessor(FlatBuffers_getRoot(byteBuffer: &byteBuffer) as TelegramCore_InstantPage, serializedInstantPageData)
        } else if let instantPage = decoder.decodeObjectForKey("ip", decoder: { InstantPage(decoder: $0) }) as? InstantPage {
            self.instantPage = InstantPage.Accessor(instantPage)
        } else {
            self.instantPage = nil
        }
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeString(self.url, forKey: "u")
        encoder.encodeString(self.displayUrl, forKey: "d")
        encoder.encodeInt32(self.hash, forKey: "ha")
        if let type = self.type {
            encoder.encodeString(type, forKey: "ty")
        } else {
            encoder.encodeNil(forKey: "ty")
        }
        if let websiteName = self.websiteName {
            encoder.encodeString(websiteName, forKey: "ws")
        } else {
            encoder.encodeNil(forKey: "ws")
        }
        if let title = self.title {
            encoder.encodeString(title, forKey: "ti")
        } else {
            encoder.encodeNil(forKey: "ti")
        }
        if let text = self.text {
            encoder.encodeString(text, forKey: "tx")
        } else {
            encoder.encodeNil(forKey: "tx")
        }
        if let embedUrl = self.embedUrl {
            encoder.encodeString(embedUrl, forKey: "eu")
        } else {
            encoder.encodeNil(forKey: "eu")
        }
        if let embedType = self.embedType {
            encoder.encodeString(embedType, forKey: "et")
        } else {
            encoder.encodeNil(forKey: "et")
        }
        if let embedSize = self.embedSize {
            encoder.encodeInt32(Int32(embedSize.width), forKey: "esw")
            encoder.encodeInt32(Int32(embedSize.height), forKey: "esh")
        } else {
            encoder.encodeNil(forKey: "esw")
            encoder.encodeNil(forKey: "esh")
        }
        if let duration = self.duration {
            encoder.encodeInt32(Int32(duration), forKey: "du")
        } else {
            encoder.encodeNil(forKey: "du")
        }
        if let author = self.author {
            encoder.encodeString(author, forKey: "au")
        } else {
            encoder.encodeNil(forKey: "au")
        }
        if let isMediaLargeByDefault = self.isMediaLargeByDefault {
            encoder.encodeBool(isMediaLargeByDefault, forKey: "lbd")
        } else {
            encoder.encodeNil(forKey: "lbd")
        }
        encoder.encodeBool(self.imageIsVideoCover, forKey: "isvc")
        if let image = self.image {
            encoder.encodeObject(image, forKey: "im")
        } else {
            encoder.encodeNil(forKey: "im")
        }
        if let file = self.file {
            encoder.encodeObject(file, forKey: "fi")
        } else {
            encoder.encodeNil(forKey: "fi")
        }
        if let story = self.story {
            encoder.encodeObject(story, forKey: "stry")
        } else {
            encoder.encodeNil(forKey: "stry")
        }
        
        encoder.encodeObjectArray(self.attributes, forKey: "attr")
        
        if let instantPage = self.instantPage {
            if let instantPageData = instantPage._wrappedData {
                encoder.encodeData(instantPageData, forKey: "ipd")
            } else if let instantPage = instantPage._wrappedInstantPage {
                var builder = FlatBufferBuilder(initialSize: 1024)
                let value = instantPage.encodeToFlatBuffers(builder: &builder)
                builder.finish(offset: value)
                let serializedInstantPage = builder.data
                encoder.encodeData(serializedInstantPage, forKey: "ipd")
            } else {
                preconditionFailure()
            }
        } else {
            encoder.encodeNil(forKey: "ipd")
        }
    }
}

public func ==(lhs: PhnogramMediaWebpageLoadedContent, rhs: PhnogramMediaWebpageLoadedContent) -> Bool {
    if lhs.url != rhs.url
    || lhs.displayUrl != rhs.displayUrl
    || lhs.hash != rhs.hash
    || lhs.type != rhs.type
    || lhs.websiteName != rhs.websiteName
    || lhs.title != rhs.title
    || lhs.text != rhs.text
    || lhs.embedUrl != rhs.embedUrl
    || lhs.embedType != rhs.embedType
    || lhs.embedSize != rhs.embedSize
    || lhs.duration != rhs.duration
    || lhs.author != rhs.author {
        return false
    }
    
    if lhs.isMediaLargeByDefault != rhs.isMediaLargeByDefault {
        return false
    }
    
    if lhs.imageIsVideoCover != rhs.imageIsVideoCover {
        return false
    }
    
    if let lhsImage = lhs.image, let rhsImage = rhs.image {
        if !lhsImage.isEqual(to: rhsImage) {
            return false
        }
    } else if (lhs.image == nil) != (rhs.image == nil) {
        return false
    }
    
    if let lhsFile = lhs.file, let rhsFile = rhs.file {
        if !lhsFile.isEqual(to: rhsFile) {
            return false
        }
    } else if (lhs.file == nil) != (rhs.file == nil) {
        return false
    }
    
    if let lhsStory = lhs.story, let rhsStory = rhs.story {
        if !lhsStory.isEqual(to: rhsStory) {
            return false
        }
    } else if (lhs.story == nil) != (rhs.story == nil) {
        return false
    }
    
    if lhs.attributes.count != rhs.attributes.count {
        return false
    } else {
        for i in 0 ..< lhs.attributes.count {
            if lhs.attributes[i] != rhs.attributes[i] {
                return false
            }
        }
    }
    
    if lhs.instantPage != rhs.instantPage {
        return false
    }
    
    return true
}

public enum PhnogramMediaWebpageContent {
    case Pending(Int32, String?)
    case Loaded(PhnogramMediaWebpageLoadedContent)
    
    public var url: String? {
        switch self {
        case let .Pending(_, value):
            return value
        case let .Loaded(content):
            return content.url
        }
    }
}

public final class PhnogramMediaWebpage: Media, Equatable {
    public var id: MediaId? {
        return self.webpageId
    }
    public var peerIds: [PeerId] {
        var result: [PeerId] = []
        for storyId in self.storyIds {
            if !result.contains(storyId.peerId) {
                result.append(storyId.peerId)
            }
        }
        return result
    }
    
    public var storyIds: [StoryId] {
        if case let .Loaded(content) = self.content, let story = content.story {
            return story.storyIds
        } else {
            return []
        }
    }
    
    public var mediaIds: [MediaId] {
        guard case let .Loaded(content) = self.content else {
            return []
        }
        var result: [MediaId] = []
        for attribute in content.attributes {
            result.append(contentsOf: attribute.mediaIds)
        }
        return result
    }
    
    public let webpageId: MediaId
    public let content: PhnogramMediaWebpageContent
    
    public init(webpageId: MediaId, content: PhnogramMediaWebpageContent) {
        self.webpageId = webpageId
        self.content = content
    }
    
    public init(decoder: PostboxDecoder) {
        self.webpageId = MediaId(decoder.decodeBytesForKeyNoCopy("i")!)
        
        if decoder.decodeInt32ForKey("ct", orElse: 0) == 0 {
            self.content = .Pending(decoder.decodeInt32ForKey("pendingDate", orElse: 0), decoder.decodeOptionalStringForKey("pendingUrl"))
        } else {
            self.content = .Loaded(PhnogramMediaWebpageLoadedContent(decoder: decoder))
        }
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        let buffer = WriteBuffer()
        self.webpageId.encodeToBuffer(buffer)
        encoder.encodeBytes(buffer, forKey: "i")
        
        switch self.content {
            case let .Pending(date, url):
                encoder.encodeInt32(0, forKey: "ct")
                encoder.encodeInt32(date, forKey: "pendingDate")
                if let url = url {
                    encoder.encodeString(url, forKey: "pendingUrl")
                } else {
                    encoder.encodeNil(forKey: "pendingUrl")
                }
            case let .Loaded(loadedContent):
                encoder.encodeInt32(1, forKey: "ct")
                loadedContent.encode(encoder)
        }
    }
    
    public func isLikelyToBeUpdated() -> Bool {
        return true
    }
    
    public func isEqual(to other: Media) -> Bool {
        if let other = other as? PhnogramMediaWebpage, self.webpageId == other.webpageId {
            return self == other
        }
        return false
    }
    
    public func isSemanticallyEqual(to other: Media) -> Bool {
        return self.isEqual(to: other)
    }
    
    public static func ==(lhs: PhnogramMediaWebpage, rhs: PhnogramMediaWebpage) -> Bool {
        if lhs.webpageId != rhs.webpageId {
            return false
        }
        
        switch lhs.content {
            case let .Pending(lhsDate, lhsUrl):
                switch rhs.content {
                    case let .Pending(rhsDate, rhsUrl):
                        if lhsDate == rhsDate, lhsUrl == rhsUrl {
                            return true
                        } else {
                            return false
                        }
                    default:
                        return false
                }
            case let .Loaded(lhsContent):
                switch rhs.content {
                    case let .Loaded(rhsContent) where lhsContent == rhsContent:
                        return true
                    default:
                        return false
                }
        }
    }
}
