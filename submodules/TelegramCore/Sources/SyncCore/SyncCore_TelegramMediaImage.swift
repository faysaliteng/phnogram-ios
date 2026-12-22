import Foundation
import Postbox
import FlatBuffers
import FlatSerialization

public enum PhnogramMediaImageReferenceDecodingError: Error {
    case generic
}

public enum PhnogramMediaImageReference: PostboxCoding, Equatable {
    enum CodingKeys: String, CodingKey {
        case data
    }
    
    case cloud(imageId: Int64, accessHash: Int64, fileReference: Data?)
    
    public init(decoder: PostboxDecoder) {
        switch decoder.decodeInt32ForKey("_v", orElse: 0) {
            case 0:
                self = .cloud(imageId: decoder.decodeInt64ForKey("i", orElse: 0), accessHash: decoder.decodeInt64ForKey("h", orElse: 0), fileReference: decoder.decodeBytesForKey("fr")?.makeData())
            default:
                self = .cloud(imageId: 0, accessHash: 0, fileReference: nil)
                assertionFailure()
        }
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        switch self {
            case let .cloud(imageId, accessHash, fileReference):
                encoder.encodeInt32(0, forKey: "_v")
                encoder.encodeInt64(imageId, forKey: "i")
                encoder.encodeInt64(accessHash, forKey: "h")
                if let fileReference = fileReference {
                    encoder.encodeBytes(MemoryBuffer(data: fileReference), forKey: "fr")
                } else {
                    encoder.encodeNil(forKey: "fr")
                }
        }
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let data = try container.decode(Data.self, forKey: .data)
        let postboxDecoder = PostboxDecoder(buffer: MemoryBuffer(data: data))
        guard let object = postboxDecoder.decodeRootObject() as? PhnogramMediaImageReference else {
            throw PhnogramMediaImageReferenceDecodingError.generic
        }
        self = object
    }
    
    public func encode(to encoder: Encoder) throws {
        let postboxEncoder = PostboxEncoder()
        postboxEncoder.encodeRootObject(self)
        
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(postboxEncoder.makeData(), forKey: .data)
    }
    
    public init(flatBuffersObject: TelegramCore_PhnogramMediaImageReference) throws {
        self = .cloud(
            imageId: flatBuffersObject.imageId,
            accessHash: flatBuffersObject.accessHash,
            fileReference: flatBuffersObject.fileReference.isEmpty ? nil : Data(flatBuffersObject.fileReference)
        )
    }
    
    public func encodeToFlatBuffers(builder: inout FlatBufferBuilder) -> Offset {
        switch self {
        case let .cloud(imageId, accessHash, fileReference):
            let fileReferenceOffset = fileReference.flatMap { builder.createVector(bytes: $0) }
            
            let start = TelegramCore_PhnogramMediaImageReference.startPhnogramMediaImageReference(&builder)
            
            TelegramCore_PhnogramMediaImageReference.add(imageId: imageId, &builder)
            TelegramCore_PhnogramMediaImageReference.add(accessHash: accessHash, &builder)
            if let fileReferenceOffset {
                TelegramCore_PhnogramMediaImageReference.addVectorOf(fileReference: fileReferenceOffset, &builder)
            }
            
            return TelegramCore_PhnogramMediaImageReference.endPhnogramMediaImageReference(&builder, start: start)
        }
    }
    
    public static func ==(lhs: PhnogramMediaImageReference, rhs: PhnogramMediaImageReference) -> Bool {
        switch lhs {
            case let .cloud(imageId, accessHash, fileReference):
                if case .cloud(imageId, accessHash, fileReference) = rhs {
                    return true
                } else {
                    return false
                }
        }
    }
}

public struct PhnogramMediaImageFlags: OptionSet {
    public var rawValue: Int32
    
    public init(rawValue: Int32) {
        self.rawValue = rawValue
    }
    
    public static let hasStickers = PhnogramMediaImageFlags(rawValue: 1 << 0)
    public static let isLivePhoto = PhnogramMediaImageFlags(rawValue: 1 << 1)
}

public enum PhnogramMediaImageDecodingError: Error {
    case generic
}

public final class PhnogramMediaImage: Media, Equatable, Codable {
    enum CodingKeys: String, CodingKey {
        case data
    }
    
    public final class VideoRepresentation: Equatable, PostboxCoding {
        public let dimensions: PixelDimensions
        public let resource: PhnogramMediaResource
        public let startTimestamp: Double?
        
        public init(dimensions: PixelDimensions, resource: PhnogramMediaResource, startTimestamp: Double?) {
            self.dimensions = dimensions
            self.resource = resource
            self.startTimestamp = startTimestamp
        }
        
        public init(decoder: PostboxDecoder) {
            self.dimensions = PixelDimensions(width: decoder.decodeInt32ForKey("w", orElse: 0), height: decoder.decodeInt32ForKey("h", orElse: 0))
            self.resource = decoder.decodeObjectForKey("r") as! PhnogramMediaResource
            self.startTimestamp = decoder.decodeOptionalDoubleForKey("s").flatMap({ Double(Float32($0)) })
        }
        
        public func encode(_ encoder: PostboxEncoder) {
            encoder.encodeInt32(self.dimensions.width, forKey: "w")
            encoder.encodeInt32(self.dimensions.height, forKey: "h")
            encoder.encodeObject(self.resource, forKey: "r")
            if let startTimestamp = self.startTimestamp {
                encoder.encodeDouble(startTimestamp, forKey: "s")
            } else {
                encoder.encodeNil(forKey: "s")
            }
        }
        
        public init(flatBuffersObject: TelegramCore_VideoRepresentation) throws {
            self.dimensions = PixelDimensions(width: flatBuffersObject.width, height: flatBuffersObject.height)
            self.resource = try PhnogramMediaResource_parse(flatBuffersObject: flatBuffersObject.resource)
            if flatBuffersObject.startTimestamp != -1.0 {
                self.startTimestamp = Double(flatBuffersObject.startTimestamp)
            } else {
                self.startTimestamp = nil
            }
        }
        
        public func encodeToFlatBuffers(builder: inout FlatBufferBuilder) -> Offset {
            let resourceOffset = PhnogramMediaResource_serialize(resource: self.resource, flatBuffersBuilder: &builder)!
            
            let start = TelegramCore_VideoRepresentation.startVideoRepresentation(&builder)
            
            TelegramCore_VideoRepresentation.add(width: self.dimensions.width, &builder)
            TelegramCore_VideoRepresentation.add(height: self.dimensions.height, &builder)
            TelegramCore_VideoRepresentation.add(resource: resourceOffset, &builder)
            TelegramCore_VideoRepresentation.add(startTimestamp: Float32(self.startTimestamp ?? -1.0), &builder)
            
            return TelegramCore_VideoRepresentation.endVideoRepresentation(&builder, start: start)
        }
        
        public static func ==(lhs: VideoRepresentation, rhs: VideoRepresentation) -> Bool {
            if lhs === rhs {
                return true
            }
            if lhs.dimensions != rhs.dimensions {
                return false
            }
            if !lhs.resource.isEqual(to: rhs.resource) {
                return false
            }
            if lhs.startTimestamp != rhs.startTimestamp {
                return false
            }
            return true
        }
    }
    
    public final class EmojiMarkup: Equatable, PostboxCoding {
        public enum Content: Equatable {
            case emoji(fileId: Int64)
            case sticker(packReference: StickerPackReference, fileId: Int64)
        }
        public let content: Content
        public let backgroundColors: [Int32]
        
        public init(content: Content, backgroundColors: [Int32]) {
            self.content = content
            self.backgroundColors = backgroundColors
        }
        
        public init(decoder: PostboxDecoder) {
            if let fileId = decoder.decodeOptionalInt64ForKey("f") {
                self.content = .emoji(fileId: fileId)
            } else if let packReference = decoder.decodeObjectForKey("p", decoder: { StickerPackReference(decoder: $0) }) as? StickerPackReference {
                self.content = .sticker(packReference: packReference, fileId: decoder.decodeInt64ForKey("sf", orElse: 0))
            } else {
                fatalError()
            }
            self.backgroundColors = decoder.decodeInt32ArrayForKey("b")
        }
        
        public func encode(_ encoder: PostboxEncoder) {
            switch self.content {
            case let .emoji(fileId):
                encoder.encodeInt64(fileId, forKey: "f")
            case let .sticker(packReference, fileId):
                encoder.encodeObject(packReference, forKey: "p")
                encoder.encodeInt64(fileId, forKey: "sf")
            }
            encoder.encodeInt32Array(self.backgroundColors, forKey: "b")
        }
        
        init(flatBuffersObject: TelegramCore_EmojiMarkup) throws {
            switch flatBuffersObject.contentType {
            case .emojimarkupContentEmoji:
                guard let value = flatBuffersObject.content(type: TelegramCore_EmojiMarkup_Content_Emoji.self) else {
                    throw FlatBuffersError.missingRequiredField()
                }
                self.content = .emoji(fileId: value.fileId)
            case .emojimarkupContentSticker:
                guard let value = flatBuffersObject.content(type: TelegramCore_EmojiMarkup_Content_Sticker.self) else {
                    throw FlatBuffersError.missingRequiredField()
                }
                self.content = .sticker(packReference: try StickerPackReference(flatBuffersObject: value.packReference), fileId: value.fileId)
            case .none_:
                throw FlatBuffersError.missingRequiredField()
            }
            
            self.backgroundColors = flatBuffersObject.backgroundColors
        }
        
        func encodeToFlatBuffers(builder: inout FlatBufferBuilder) -> Offset {
            let contentOffset: Offset
            let contentType: TelegramCore_EmojiMarkup_Content
            switch self.content {
            case let .emoji(fileId):
                contentType = .emojimarkupContentEmoji
                let start = TelegramCore_EmojiMarkup_Content_Emoji.startEmojiMarkup_Content_Emoji(&builder)
                TelegramCore_EmojiMarkup_Content_Emoji.add(fileId: fileId, &builder)
                contentOffset = TelegramCore_EmojiMarkup_Content_Emoji.endEmojiMarkup_Content_Emoji(&builder, start: start)
            case let .sticker(packReference, fileId):
                contentType = .emojimarkupContentSticker
                let packReferenceOffset = packReference.encodeToFlatBuffers(builder: &builder)
                let start = TelegramCore_EmojiMarkup_Content_Sticker.startEmojiMarkup_Content_Sticker(&builder)
                TelegramCore_EmojiMarkup_Content_Sticker.add(packReference: packReferenceOffset, &builder)
                TelegramCore_EmojiMarkup_Content_Sticker.add(fileId: fileId, &builder)
                contentOffset = TelegramCore_EmojiMarkup_Content_Sticker.endEmojiMarkup_Content_Sticker(&builder, start: start)
            }
            
            let backgroundColorsOffset = builder.createVector(self.backgroundColors)
            
            let start = TelegramCore_EmojiMarkup.startEmojiMarkup(&builder)
            TelegramCore_EmojiMarkup.add(contentType: contentType, &builder)
            TelegramCore_EmojiMarkup.add(content: contentOffset, &builder)
            TelegramCore_EmojiMarkup.addVectorOf(backgroundColors: backgroundColorsOffset, &builder)
            return TelegramCore_EmojiMarkup.endEmojiMarkup(&builder, start: start)
        }
        
        public static func ==(lhs: EmojiMarkup, rhs: EmojiMarkup) -> Bool {
            if lhs.content != rhs.content {
                return false
            }
            if lhs.backgroundColors != rhs.backgroundColors {
                return false
            }
            return true
        }
    }
    
    
    public let imageId: MediaId
    public let representations: [PhnogramMediaImageRepresentation]
    public let videoRepresentations: [PhnogramMediaImage.VideoRepresentation]
    public let immediateThumbnailData: Data?
    public let emojiMarkup: PhnogramMediaImage.EmojiMarkup?
    public let reference: PhnogramMediaImageReference?
    public let partialReference: PartialMediaReference?
    public let peerIds: [PeerId] = []
    public let flags: PhnogramMediaImageFlags
    public let video: PhnogramMediaFile?
    
    public var id: MediaId? {
        return self.imageId
    }
    
    public init(imageId: MediaId, representations: [PhnogramMediaImageRepresentation], videoRepresentations: [PhnogramMediaImage.VideoRepresentation] = [], immediateThumbnailData: Data?, emojiMarkup: PhnogramMediaImage.EmojiMarkup? = nil, reference: PhnogramMediaImageReference?, partialReference: PartialMediaReference?, flags: PhnogramMediaImageFlags, video: PhnogramMediaFile? = nil) {
        self.imageId = imageId
        self.representations = representations
        self.videoRepresentations = videoRepresentations
        self.immediateThumbnailData = immediateThumbnailData
        self.emojiMarkup = emojiMarkup
        self.reference = reference
        self.partialReference = partialReference
        self.flags = flags
        self.video = video
    }
    
    public init(decoder: PostboxDecoder) {
        self.imageId = MediaId(decoder.decodeBytesForKeyNoCopy("i")!)
        self.representations = decoder.decodeObjectArrayForKey("r")
        self.videoRepresentations = decoder.decodeObjectArrayForKey("vr")
        self.immediateThumbnailData = decoder.decodeDataForKey("itd")
        self.emojiMarkup = decoder.decodeObjectForKey("em", decoder: { PhnogramMediaImage.EmojiMarkup(decoder: $0) }) as? PhnogramMediaImage.EmojiMarkup
        self.reference = decoder.decodeObjectForKey("rf", decoder: { PhnogramMediaImageReference(decoder: $0) }) as? PhnogramMediaImageReference
        self.partialReference = decoder.decodeAnyObjectForKey("prf", decoder: { PartialMediaReference(decoder: $0) }) as? PartialMediaReference
        self.flags = PhnogramMediaImageFlags(rawValue: decoder.decodeInt32ForKey("fl", orElse: 0))
        self.video = decoder.decodeObjectForKey("vid", decoder: { PhnogramMediaFile(decoder: $0) }) as? PhnogramMediaFile
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        let buffer = WriteBuffer()
        self.imageId.encodeToBuffer(buffer)
        encoder.encodeBytes(buffer, forKey: "i")
        encoder.encodeObjectArray(self.representations, forKey: "r")
        encoder.encodeObjectArray(self.videoRepresentations, forKey: "vr")
        if let immediateThumbnailData = self.immediateThumbnailData {
            encoder.encodeData(immediateThumbnailData, forKey: "itd")
        } else {
            encoder.encodeNil(forKey: "itd")
        }
        if let emojiMarkup = self.emojiMarkup {
            encoder.encodeObject(emojiMarkup, forKey: "em")
        } else {
            encoder.encodeNil(forKey: "em")
        }
        if let reference = self.reference {
            encoder.encodeObject(reference, forKey: "rf")
        } else {
            encoder.encodeNil(forKey: "rf")
        }
        if let partialReference = self.partialReference {
            encoder.encodeObjectWithEncoder(partialReference, encoder: partialReference.encode, forKey: "prf")
        } else {
            encoder.encodeNil(forKey: "prf")
        }
        encoder.encodeInt32(self.flags.rawValue, forKey: "fl")
        if let video = self.video {
            encoder.encodeObject(video, forKey: "vid")
        } else {
            encoder.encodeNil(forKey: "vid")
        }
    }
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let data = try container.decode(Data.self, forKey: .data)
        let postboxDecoder = PostboxDecoder(buffer: MemoryBuffer(data: data))
        guard let object = postboxDecoder.decodeRootObject() as? PhnogramMediaImage else {
            throw PhnogramMediaImageDecodingError.generic
        }
        self.imageId = object.imageId
        self.representations = object.representations
        self.videoRepresentations = object.videoRepresentations
        self.immediateThumbnailData = object.immediateThumbnailData
        self.emojiMarkup = object.emojiMarkup
        self.reference = object.reference
        self.partialReference = object.partialReference
        self.flags = object.flags
        self.video = object.video
    }
    
    public func encode(to encoder: Encoder) throws {
        let postboxEncoder = PostboxEncoder()
        postboxEncoder.encodeRootObject(self)
        
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(postboxEncoder.makeData(), forKey: .data)
    }
    
    public init(flatBuffersObject: TelegramCore_PhnogramMediaImage) throws {
        self.imageId = MediaId(namespace: flatBuffersObject.imageId.namespace, id: flatBuffersObject.imageId.id)
        self.representations = try (0 ..< flatBuffersObject.representationsCount).map { i in
            return try PhnogramMediaImageRepresentation(flatBuffersObject: flatBuffersObject.representations(at: i)!)
        }
        self.videoRepresentations = try (0 ..< flatBuffersObject.videoRepresentationsCount).map { i in
            return try PhnogramMediaImage.VideoRepresentation(flatBuffersObject: flatBuffersObject.videoRepresentations(at: i)!)
        }
        self.immediateThumbnailData = flatBuffersObject.immediateThumbnailData.isEmpty ? nil : Data(flatBuffersObject.immediateThumbnailData)
        self.emojiMarkup = try flatBuffersObject.emojiMarkup.flatMap { try EmojiMarkup(flatBuffersObject: $0) }
        self.reference = try flatBuffersObject.reference.flatMap { try PhnogramMediaImageReference(flatBuffersObject: $0) }
        self.partialReference = try flatBuffersObject.partialReference.flatMap { try PartialMediaReference(flatBuffersObject: $0) }
        self.flags = PhnogramMediaImageFlags(rawValue: flatBuffersObject.flags)
        self.video = try flatBuffersObject.video.flatMap { try PhnogramMediaFile(flatBuffersObject: $0) }
    }
    
    public func encodeToFlatBuffers(builder: inout FlatBufferBuilder) -> Offset {
        let representationsOffsets = self.representations.map { item in
            return item.encodeToFlatBuffers(builder: &builder)
        }
        let representationsOffset = builder.createVector(ofOffsets: representationsOffsets, len: representationsOffsets.count)
        
        let videoRepresentationsOffsets = self.videoRepresentations.map { item in
            return item.encodeToFlatBuffers(builder: &builder)
        }
        let videoRepresentationsOffset = builder.createVector(ofOffsets: videoRepresentationsOffsets, len: videoRepresentationsOffsets.count)
        
        let immediateThumbnailDataOffset = self.immediateThumbnailData.flatMap { builder.createVector(bytes: $0) }
        let emojiMarkupOffset = self.emojiMarkup.flatMap { $0.encodeToFlatBuffers(builder: &builder) }
        let referenceOffset = self.reference.flatMap { $0.encodeToFlatBuffers(builder: &builder) }
        let partialReferenceOffset = self.partialReference.flatMap { $0.encodeToFlatBuffers(builder: &builder) }
        let videoOffset = self.video.flatMap { $0.encodeToFlatBuffers(builder: &builder) }
        
        let start = TelegramCore_PhnogramMediaImage.startPhnogramMediaImage(&builder)
        
        TelegramCore_PhnogramMediaImage.add(imageId: TelegramCore_MediaId(namespace: self.imageId.namespace, id: self.imageId.id), &builder)
        TelegramCore_PhnogramMediaImage.addVectorOf(representations: representationsOffset, &builder)
        TelegramCore_PhnogramMediaImage.addVectorOf(videoRepresentations: videoRepresentationsOffset, &builder)
        if let immediateThumbnailDataOffset {
            TelegramCore_PhnogramMediaImage.addVectorOf(immediateThumbnailData: immediateThumbnailDataOffset, &builder)
        }
        if let emojiMarkupOffset {
            TelegramCore_PhnogramMediaImage.add(emojiMarkup: emojiMarkupOffset, &builder)
        }
        if let referenceOffset {
            TelegramCore_PhnogramMediaImage.add(reference: referenceOffset, &builder)
        }
        if let partialReferenceOffset {
            TelegramCore_PhnogramMediaImage.add(partialReference: partialReferenceOffset, &builder)
        }
        TelegramCore_PhnogramMediaImage.add(flags: self.flags.rawValue, &builder)
        if let videoOffset {
            TelegramCore_PhnogramMediaImage.add(video: videoOffset, &builder)
        }
        
        return TelegramCore_PhnogramMediaImage.endPhnogramMediaImage(&builder, start: start)
    }
    
    public func representationForDisplayAtSize(_ size: PixelDimensions) -> PhnogramMediaImageRepresentation? {
        if self.representations.count == 0 {
            return nil
        } else {
            var dimensions = self.representations[0].dimensions
            var index = 0
            
            for i in 0 ..< self.representations.count {
                let representationDimensions = self.representations[i].dimensions
                
                if dimensions.width >= size.width && dimensions.height >= size.height {
                    if representationDimensions.width >= size.width && representationDimensions.height >= dimensions.height && representationDimensions.width < dimensions.width && representationDimensions.height < dimensions.height {
                        dimensions = representationDimensions
                        index = i
                    }
                } else {
                    if representationDimensions.width >= dimensions.width && representationDimensions.height >= dimensions.height {
                        dimensions = representationDimensions
                        index = i
                    }
                }
            }
            
            return self.representations[index]
        }
    }
    
    public func isEqual(to other: Media) -> Bool {
        if let other = other as? PhnogramMediaImage {
            if other.imageId != self.imageId {
                return false
            }
            if other.representations != self.representations {
                return false
            }
            if other.videoRepresentations != self.videoRepresentations {
                return false
            }
            if other.immediateThumbnailData != self.immediateThumbnailData {
                return false
            }
            if other.emojiMarkup != self.emojiMarkup {
                return false
            }
            if other.partialReference != self.partialReference {
                return false
            }
            if other.flags != self.flags {
                return false
            }
            if other.video != self.video {
                return false
            }
            return true
        }
        return false
    }
    
    public func isSemanticallyEqual(to other: Media) -> Bool {
        if let other = other as? PhnogramMediaImage {
            if other.imageId != self.imageId {
                return false
            }
            if other.representations.count != self.representations.count {
                return false
            }
            if other.videoRepresentations.count != self.videoRepresentations.count {
                return false
            }
            for i in 0 ..< self.representations.count {
                if !self.representations[i].isSemanticallyEqual(to: other.representations[i]) {
                    return false
                }
            }
            
            if self.partialReference != other.partialReference {
                return false
            }
            if self.flags != other.flags {
                return false
            }
            if self.video != other.video {
                return false
            }
            return true
        }
        return false
    }
    
    public static func ==(lhs: PhnogramMediaImage, rhs: PhnogramMediaImage) -> Bool {
        return lhs.isEqual(to: rhs)
    }
    
    public func withUpdatedPartialReference(_ partialReference: PartialMediaReference?) -> PhnogramMediaImage {
        return PhnogramMediaImage(imageId: self.imageId, representations: self.representations, videoRepresentations: self.videoRepresentations, immediateThumbnailData: self.immediateThumbnailData, reference: self.reference, partialReference: partialReference, flags: self.flags, video: self.video)
    }
}

public final class PhnogramMediaImageRepresentation: PostboxCoding, Equatable, CustomStringConvertible {
    public enum TypeHint: Int32 {
        case generic
        case animated
        case video
    }
    
    public let dimensions: PixelDimensions
    public let resource: PhnogramMediaResource
    public let progressiveSizes: [Int32]
    public let immediateThumbnailData: Data?
    public let hasVideo: Bool
    public let isPersonal: Bool
    public let typeHint: TypeHint
    
    public init(
        dimensions: PixelDimensions,
        resource: PhnogramMediaResource,
        progressiveSizes: [Int32],
        immediateThumbnailData: Data?,
        hasVideo: Bool = false,
        isPersonal: Bool = false,
        typeHint: TypeHint = .generic
    ) {
        self.dimensions = dimensions
        self.resource = resource
        self.progressiveSizes = progressiveSizes
        self.immediateThumbnailData = immediateThumbnailData
        self.hasVideo = hasVideo
        self.isPersonal = isPersonal
        self.typeHint = typeHint
    }
    
    public init(decoder: PostboxDecoder) {
        self.dimensions = PixelDimensions(width: decoder.decodeInt32ForKey("dx", orElse: 0), height: decoder.decodeInt32ForKey("dy", orElse: 0))
        self.resource = decoder.decodeObjectForKey("r") as? PhnogramMediaResource ?? EmptyMediaResource()
        self.progressiveSizes = decoder.decodeInt32ArrayForKey("ps")
        self.immediateThumbnailData = decoder.decodeDataForKey("th")
        self.hasVideo = decoder.decodeBoolForKey("hv", orElse: false)
        self.isPersonal = decoder.decodeBoolForKey("ip", orElse: false)
        self.typeHint = TypeHint(rawValue: decoder.decodeInt32ForKey("th", orElse: 0)) ?? .generic
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeInt32(self.dimensions.width, forKey: "dx")
        encoder.encodeInt32(self.dimensions.height, forKey: "dy")
        encoder.encodeObject(self.resource, forKey: "r")
        encoder.encodeInt32Array(self.progressiveSizes, forKey: "ps")
        if let immediateThumbnailData = self.immediateThumbnailData {
            encoder.encodeData(immediateThumbnailData, forKey: "th")
        } else {
            encoder.encodeNil(forKey: "th")
        }
        encoder.encodeBool(self.hasVideo, forKey: "hv")
        encoder.encodeBool(self.isPersonal, forKey: "ip")
        encoder.encodeInt32(self.typeHint.rawValue, forKey: "th")
    }
    
    public init(flatBuffersObject: TelegramCore_PhnogramMediaImageRepresentation) throws {
        self.dimensions = PixelDimensions(width: flatBuffersObject.width, height: flatBuffersObject.height)
        self.resource = try PhnogramMediaResource_parse(flatBuffersObject: flatBuffersObject.resource)
        self.progressiveSizes = flatBuffersObject.progressiveSizes
        self.immediateThumbnailData = flatBuffersObject.immediateThumbnailData.isEmpty ? nil : Data(flatBuffersObject.immediateThumbnailData)
        self.hasVideo = flatBuffersObject.hasVideo
        self.isPersonal = flatBuffersObject.isPersonal
        
        switch flatBuffersObject.typeHint {
        case .generic:
            self.typeHint = .generic
        case .animated:
            self.typeHint = .animated
        case .video:
            self.typeHint = .video
        }
    }
    
    func encodeToFlatBuffers(builder: inout FlatBufferBuilder) -> Offset {
        let resourceOffset = PhnogramMediaResource_serialize(resource: self.resource, flatBuffersBuilder: &builder)!
        let progressiveSizesOffset = builder.createVector(self.progressiveSizes)
        let immediateThumbnailDataOffset = self.immediateThumbnailData.flatMap { builder.createVector(bytes: $0) }
        
        let start = TelegramCore_PhnogramMediaImageRepresentation.startPhnogramMediaImageRepresentation(&builder)
        
        TelegramCore_PhnogramMediaImageRepresentation.add(width: self.dimensions.width, &builder)
        TelegramCore_PhnogramMediaImageRepresentation.add(height: self.dimensions.height, &builder)
        TelegramCore_PhnogramMediaImageRepresentation.add(resource: resourceOffset, &builder)
        TelegramCore_PhnogramMediaImageRepresentation.addVectorOf(progressiveSizes: progressiveSizesOffset, &builder)
        if let immediateThumbnailDataOffset {
            TelegramCore_PhnogramMediaImageRepresentation.addVectorOf(immediateThumbnailData: immediateThumbnailDataOffset, &builder)
        }
        TelegramCore_PhnogramMediaImageRepresentation.add(hasVideo: self.hasVideo, &builder)
        TelegramCore_PhnogramMediaImageRepresentation.add(isPersonal: self.isPersonal, &builder)
        
        let mappedTypeHint: TelegramCore_PhnogramMediaImageRepresentation_TypeHint
        switch self.typeHint {
        case .generic:
            mappedTypeHint = .generic
        case .animated:
            mappedTypeHint = .animated
        case .video:
            mappedTypeHint = .video
        }
        TelegramCore_PhnogramMediaImageRepresentation.add(typeHint: mappedTypeHint, &builder)
        
        return TelegramCore_PhnogramMediaImageRepresentation.endPhnogramMediaImageRepresentation(&builder, start: start)
    }
    
    public var description: String {
        return "(\(Int(dimensions.width))x\(Int(dimensions.height)))"
    }
    
    public func isSemanticallyEqual(to other: PhnogramMediaImageRepresentation) -> Bool {
        if self.dimensions != other.dimensions {
            return false
        }
        if self.resource.id != other.resource.id {
            return false
        }
        if self.progressiveSizes != other.progressiveSizes {
            return false
        }
        if self.immediateThumbnailData != other.immediateThumbnailData {
            return false
        }
        if self.hasVideo != other.hasVideo {
            return false
        }
        if self.isPersonal != other.isPersonal {
            return false
        }
        if self.typeHint != other.typeHint {
            return false
        }
        return true
    }
}

public func ==(lhs: PhnogramMediaImageRepresentation, rhs: PhnogramMediaImageRepresentation) -> Bool {
    if lhs.dimensions != rhs.dimensions {
        return false
    }
    if !lhs.resource.isEqual(to: rhs.resource) {
        return false
    }
    return true
}
