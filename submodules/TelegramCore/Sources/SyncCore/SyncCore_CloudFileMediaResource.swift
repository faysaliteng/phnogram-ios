import Foundation
import Postbox
internal import TelegramApi
import FlatBuffers
import FlatSerialization

public struct CloudFileMediaResourceId: Hashable, Equatable {
    let datacenterId: Int
    let volumeId: Int64
    let localId: Int32
    let secret: Int64
    
    init(datacenterId: Int, volumeId: Int64, localId: Int32, secret: Int64) {
        self.datacenterId = datacenterId
        self.volumeId = volumeId
        self.localId = localId
        self.secret = secret
    }
    
    public var uniqueId: String {
        return "phnogram-cloud-file-\(self.datacenterId)-\(self.volumeId)-\(self.localId)-\(self.secret)"
    }
}

public final class CloudFileMediaResource: PhnogramMediaResource {
    public let datacenterId: Int
    public let volumeId: Int64
    public let localId: Int32
    public let secret: Int64
    public let size: Int64?
    public let fileReference: Data?
    
    public var id: MediaResourceId {
        return MediaResourceId(CloudFileMediaResourceId(datacenterId: self.datacenterId, volumeId: self.volumeId, localId: self.localId, secret: self.secret).uniqueId)
    }
    
    public init(datacenterId: Int, volumeId: Int64, localId: Int32, secret: Int64, size: Int64?, fileReference: Data?) {
        self.datacenterId = datacenterId
        self.volumeId = volumeId
        self.localId = localId
        self.secret = secret
        self.size = size
        self.fileReference = fileReference
    }
    
    public required init(decoder: PostboxDecoder) {
        self.datacenterId = Int(decoder.decodeInt32ForKey("d", orElse: 0))
        self.volumeId = decoder.decodeInt64ForKey("v", orElse: 0)
        self.localId = decoder.decodeInt32ForKey("l", orElse: 0)
        self.secret = decoder.decodeInt64ForKey("s", orElse: 0)
        if let size = decoder.decodeOptionalInt64ForKey("n64") {
            self.size = size
        } else if let size = decoder.decodeOptionalInt32ForKey("n") {
            self.size = Int64(size)
        } else {
            self.size = nil
        }
        self.fileReference = decoder.decodeBytesForKey("fr")?.makeData()
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeInt32(Int32(self.datacenterId), forKey: "d")
        encoder.encodeInt64(self.volumeId, forKey: "v")
        encoder.encodeInt32(self.localId, forKey: "l")
        encoder.encodeInt64(self.secret, forKey: "s")
        if let size = self.size {
            encoder.encodeInt64(size, forKey: "n64")
        } else {
            encoder.encodeNil(forKey: "n64")
        }
        if let fileReference = self.fileReference {
            encoder.encodeBytes(MemoryBuffer(data: fileReference), forKey: "fr")
        } else {
            encoder.encodeNil(forKey: "fr")
        }
    }
    
    public func isEqual(to: MediaResource) -> Bool {
        if let to = to as? CloudFileMediaResource {
            return self.datacenterId == to.datacenterId && self.volumeId == to.volumeId && self.localId == to.localId && self.secret == to.secret && self.size == to.size && self.fileReference == to.fileReference
        } else {
            return false
        }
    }
}

public struct CloudPhotoSizeMediaResourceId: Hashable, Equatable {
    let datacenterId: Int32
    let photoId: Int64
    let sizeSpec: String
    
    init(datacenterId: Int32, photoId: Int64, sizeSpec: String) {
        self.datacenterId = datacenterId
        self.photoId = photoId
        self.sizeSpec = sizeSpec
    }
    
    public var uniqueId: String {
        return "phnogram-cloud-photo-size-\(self.datacenterId)-\(self.photoId)-\(self.sizeSpec)"
    }
}

public final class CloudPhotoSizeMediaResource: PhnogramMediaResource {
    public let datacenterId: Int
    public let photoId: Int64
    public let accessHash: Int64
    public let sizeSpec: String
    public let size: Int64?
    public let fileReference: Data?
    
    public var id: MediaResourceId {
        return MediaResourceId(CloudPhotoSizeMediaResourceId(datacenterId: Int32(self.datacenterId), photoId: self.photoId, sizeSpec: self.sizeSpec).uniqueId)
    }
    
    public init(datacenterId: Int32, photoId: Int64, accessHash: Int64, sizeSpec: String, size: Int64?, fileReference: Data?) {
        self.datacenterId = Int(datacenterId)
        self.photoId = photoId
        self.accessHash = accessHash
        self.sizeSpec = sizeSpec
        self.size = size
        self.fileReference = fileReference
    }
    
    public required init(decoder: PostboxDecoder) {
        self.datacenterId = Int(decoder.decodeInt32ForKey("d", orElse: 0))
        self.photoId = decoder.decodeInt64ForKey("i", orElse: 0)
        self.accessHash = decoder.decodeInt64ForKey("h", orElse: 0)
        self.sizeSpec = decoder.decodeStringForKey("s", orElse: "")
        if let size = decoder.decodeOptionalInt64ForKey("n64") {
            self.size = size
        } else if let size = decoder.decodeOptionalInt32ForKey("n") {
            self.size = Int64(size)
        } else {
            self.size = nil
        }
        self.fileReference = decoder.decodeBytesForKey("fr")?.makeData()
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeInt32(Int32(self.datacenterId), forKey: "d")
        encoder.encodeInt64(self.photoId, forKey: "i")
        encoder.encodeInt64(self.accessHash, forKey: "h")
        encoder.encodeString(self.sizeSpec, forKey: "s")
        if let size = self.size {
            encoder.encodeInt64(size, forKey: "n64")
        } else {
            encoder.encodeNil(forKey: "n64")
        }
        if let fileReference = self.fileReference {
            encoder.encodeBytes(MemoryBuffer(data: fileReference), forKey: "fr")
        } else {
            encoder.encodeNil(forKey: "fr")
        }
    }
    
    public func isEqual(to: MediaResource) -> Bool {
        if let to = to as? CloudPhotoSizeMediaResource {
            return self.datacenterId == to.datacenterId && self.photoId == to.photoId && self.accessHash == to.accessHash && self.sizeSpec == to.sizeSpec && self.size == to.size && self.fileReference == to.fileReference
        } else {
            return false
        }
    }
}

public struct CloudDocumentSizeMediaResourceId: Hashable, Equatable {
    let datacenterId: Int32
    let documentId: Int64
    let sizeSpec: String
    
    init(datacenterId: Int32, documentId: Int64, sizeSpec: String) {
        self.datacenterId = datacenterId
        self.documentId = documentId
        self.sizeSpec = sizeSpec
    }
    
    public var uniqueId: String {
        return "phnogram-cloud-document-size-\(self.datacenterId)-\(self.documentId)-\(self.sizeSpec)"
    }
}

public final class CloudDocumentSizeMediaResource: PhnogramMediaResource {
    public let datacenterId: Int
    public let documentId: Int64
    public let accessHash: Int64
    public let sizeSpec: String
    public let fileReference: Data?
    public var size: Int64? {
        return nil
    }
    
    public var id: MediaResourceId {
        return MediaResourceId(CloudDocumentSizeMediaResourceId(datacenterId: Int32(self.datacenterId), documentId: self.documentId, sizeSpec: self.sizeSpec).uniqueId)
    }
    
    public init(datacenterId: Int32, documentId: Int64, accessHash: Int64, sizeSpec: String, fileReference: Data?) {
        self.datacenterId = Int(datacenterId)
        self.documentId = documentId
        self.accessHash = accessHash
        self.sizeSpec = sizeSpec
        self.fileReference = fileReference
    }
    
    public required init(decoder: PostboxDecoder) {
        self.datacenterId = Int(decoder.decodeInt32ForKey("d", orElse: 0))
        self.documentId = decoder.decodeInt64ForKey("i", orElse: 0)
        self.accessHash = decoder.decodeInt64ForKey("h", orElse: 0)
        self.sizeSpec = decoder.decodeStringForKey("s", orElse: "")
        self.fileReference = decoder.decodeBytesForKey("fr")?.makeData()
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeInt32(Int32(self.datacenterId), forKey: "d")
        encoder.encodeInt64(self.documentId, forKey: "i")
        encoder.encodeInt64(self.accessHash, forKey: "h")
        encoder.encodeString(self.sizeSpec, forKey: "s")
        if let fileReference = self.fileReference {
            encoder.encodeBytes(MemoryBuffer(data: fileReference), forKey: "fr")
        } else {
            encoder.encodeNil(forKey: "fr")
        }
    }
    
    public func isEqual(to: MediaResource) -> Bool {
        if let to = to as? CloudDocumentSizeMediaResource {
            return self.datacenterId == to.datacenterId && self.documentId == to.documentId && self.accessHash == to.accessHash && self.sizeSpec == to.sizeSpec && self.fileReference == to.fileReference
        } else {
            return false
        }
    }
}

public enum CloudPeerPhotoSizeSpec: Int32 {
    case small
    case fullSize
}

public struct CloudPeerPhotoSizeMediaResourceId: Hashable, Equatable {
    let datacenterId: Int32
    let photoId: Int64?
    let sizeSpec: CloudPeerPhotoSizeSpec
    let volumeId: Int64?
    let localId: Int32?
    
    init(datacenterId: Int32, photoId: Int64?, sizeSpec: CloudPeerPhotoSizeSpec, volumeId: Int64?, localId: Int32?) {
        self.datacenterId = datacenterId
        self.photoId = photoId
        self.sizeSpec = sizeSpec
        self.volumeId = volumeId
        self.localId = localId
    }
    
    public var uniqueId: String {
        if let photoId = self.photoId {
            return "phnogram-peer-photo-size-\(self.datacenterId)-\(photoId)-\(self.sizeSpec.rawValue)-\(self.volumeId ?? 0)-\(self.localId ?? 0)"
        } else {
            return "phnogram-peer-photo-size-\(self.datacenterId)-\(self.sizeSpec.rawValue)-\(self.volumeId ?? 0)-\(self.localId ?? 0)"
        }
    }
}

public final class CloudPeerPhotoSizeMediaResource: PhnogramMediaResource {
    public let datacenterId: Int
    public let photoId: Int64?
    public let sizeSpec: CloudPeerPhotoSizeSpec
    public let volumeId: Int64?
    public let localId: Int32?
    public var size: Int64? {
        return nil
    }
    
    public var id: MediaResourceId {
        return MediaResourceId(CloudPeerPhotoSizeMediaResourceId(datacenterId: Int32(self.datacenterId), photoId: self.photoId, sizeSpec: self.sizeSpec, volumeId: self.volumeId, localId: self.localId).uniqueId)
    }
    
    public init(datacenterId: Int32, photoId: Int64?, sizeSpec: CloudPeerPhotoSizeSpec, volumeId: Int64?, localId: Int32?) {
        self.datacenterId = Int(datacenterId)
        self.photoId = photoId
        self.sizeSpec = sizeSpec
        self.volumeId = volumeId
        self.localId = localId
    }
    
    public required init(decoder: PostboxDecoder) {
        self.datacenterId = Int(decoder.decodeInt32ForKey("d", orElse: 0))
        self.photoId = decoder.decodeOptionalInt64ForKey("p")
        self.sizeSpec = CloudPeerPhotoSizeSpec(rawValue: decoder.decodeInt32ForKey("s", orElse: 0)) ?? .small
        self.volumeId = decoder.decodeOptionalInt64ForKey("v")
        self.localId = decoder.decodeOptionalInt32ForKey("l")
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeInt32(Int32(self.datacenterId), forKey: "d")
        if let photoId = self.photoId {
            encoder.encodeInt64(photoId, forKey: "p")
        } else {
            encoder.encodeNil(forKey: "p")
        }
        encoder.encodeInt32(self.sizeSpec.rawValue, forKey: "s")
        if let volumeId = self.volumeId {
            encoder.encodeInt64(volumeId, forKey: "v")
        } else {
            encoder.encodeNil(forKey: "v")
        }
        if let localId = self.localId {
            encoder.encodeInt32(localId, forKey: "l")
        } else {
            encoder.encodeNil(forKey: "l")
        }
    }
    
    public func isEqual(to: MediaResource) -> Bool {
        if let to = to as? CloudPeerPhotoSizeMediaResource {
            return self.datacenterId == to.datacenterId && self.photoId == to.photoId && self.sizeSpec == to.sizeSpec && self.volumeId == to.volumeId && self.localId == to.localId
        } else {
            return false
        }
    }
}

public struct CloudStickerPackThumbnailMediaResourceId: Hashable, Equatable {
    let datacenterId: Int32
    let thumbVersion: Int32?
    let volumeId: Int64?
    let localId: Int32?
    
    init(datacenterId: Int32, thumbVersion: Int32?, volumeId: Int64?, localId: Int32?) {
        self.datacenterId = datacenterId
        self.thumbVersion = thumbVersion
        self.volumeId = volumeId
        self.localId = localId
    }
    
    public var uniqueId: String {
        if let thumbVersion = self.thumbVersion {
            return "phnogram-stickerpackthumbnail-\(self.datacenterId)-\(thumbVersion)-\(self.volumeId ?? 0)-\(self.localId ?? 0)"
        } else {
            return "phnogram-stickerpackthumbnail-\(self.datacenterId)-\(self.volumeId ?? 0)-\(self.localId ?? 0)"
        }
    }
}

public final class CloudStickerPackThumbnailMediaResource: PhnogramMediaResource {
    public let datacenterId: Int
    public let thumbVersion: Int32?
    public let volumeId: Int64?
    public let localId: Int32?
    public var size: Int64? {
        return nil
    }
    
    public var id: MediaResourceId {
        return MediaResourceId(CloudStickerPackThumbnailMediaResourceId(datacenterId: Int32(self.datacenterId), thumbVersion: self.thumbVersion, volumeId: self.volumeId, localId: self.localId).uniqueId)
    }
    
    public init(datacenterId: Int32, thumbVersion: Int32?, volumeId: Int64?, localId: Int32?) {
        self.datacenterId = Int(datacenterId)
        self.thumbVersion = thumbVersion
        self.volumeId = volumeId
        self.localId = localId
    }
    
    public required init(decoder: PostboxDecoder) {
        self.datacenterId = Int(decoder.decodeInt32ForKey("d", orElse: 0))
        self.thumbVersion = decoder.decodeOptionalInt32ForKey("t")
        self.volumeId = decoder.decodeOptionalInt64ForKey("v")
        self.localId = decoder.decodeOptionalInt32ForKey("l")
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeInt32(Int32(self.datacenterId), forKey: "d")
        if let thumbVersion = self.thumbVersion {
            encoder.encodeInt32(thumbVersion, forKey: "t")
        } else {
            encoder.encodeNil(forKey: "t")
        }
        if let volumeId = self.volumeId {
            encoder.encodeInt64(volumeId, forKey: "v")
        } else {
            encoder.encodeNil(forKey: "v")
        }
        if let localId = self.localId {
            encoder.encodeInt32(localId, forKey: "l")
        } else {
            encoder.encodeNil(forKey: "l")
        }
    }
    
    public func isEqual(to: MediaResource) -> Bool {
        if let to = to as? CloudStickerPackThumbnailMediaResource {
            return self.datacenterId == to.datacenterId && self.thumbVersion == to.thumbVersion && self.volumeId == to.volumeId && self.localId == to.localId
        } else {
            return false
        }
    }
}

public struct CloudDocumentMediaResourceId: Hashable, Equatable {
    public let datacenterId: Int
    public let fileId: Int64
    
    init(datacenterId: Int, fileId: Int64) {
        self.datacenterId = datacenterId
        self.fileId = fileId
    }
    
    public var uniqueId: String {
        return "phnogram-cloud-document-\(self.datacenterId)-\(self.fileId)"
    }
}

public final class CloudDocumentMediaResource: PhnogramMediaResource {
    public let datacenterId: Int
    public let fileId: Int64
    public let accessHash: Int64
    public let size: Int64?
    public let fileReference: Data?
    public let fileName: String?
    
    public var id: MediaResourceId {
        return MediaResourceId(CloudDocumentMediaResourceId(datacenterId: self.datacenterId, fileId: self.fileId).uniqueId)
	}
    
    public init(datacenterId: Int, fileId: Int64, accessHash: Int64, size: Int64?, fileReference: Data?, fileName: String?) {
        self.datacenterId = datacenterId
        self.fileId = fileId
        self.accessHash = accessHash
        self.size = size
        self.fileReference = fileReference
        self.fileName = fileName
    }
    
    public required init(decoder: PostboxDecoder) {
        self.datacenterId = Int(decoder.decodeInt32ForKey("d", orElse: 0))
        self.fileId = decoder.decodeInt64ForKey("f", orElse: 0)
        self.accessHash = decoder.decodeInt64ForKey("a", orElse: 0)
        if let size = decoder.decodeOptionalInt64ForKey("n64") {
            self.size = size
        } else if let size = decoder.decodeOptionalInt32ForKey("n") {
            self.size = Int64(size)
        } else {
            self.size = nil
        }
        self.fileReference = decoder.decodeBytesForKey("fr")?.makeData()
        self.fileName = decoder.decodeOptionalStringForKey("fn")
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeInt32(Int32(self.datacenterId), forKey: "d")
        encoder.encodeInt64(self.fileId, forKey: "f")
        encoder.encodeInt64(self.accessHash, forKey: "a")
        if let size = self.size {
            encoder.encodeInt64(size, forKey: "n64")
        } else {
            encoder.encodeNil(forKey: "n64")
        }
        if let fileReference = self.fileReference {
            encoder.encodeBytes(MemoryBuffer(data: fileReference), forKey: "fr")
        } else {
            encoder.encodeNil(forKey: "fr")
        }
        if let fileName = self.fileName {
            encoder.encodeString(fileName, forKey: "fn")
        } else {
            encoder.encodeNil(forKey: "fn")
        }
    }
    
    public func isEqual(to: MediaResource) -> Bool {
        if let to = to as? CloudDocumentMediaResource {
            return self.datacenterId == to.datacenterId && self.fileId == to.fileId && self.accessHash == to.accessHash && self.size == to.size && self.fileReference == to.fileReference
        } else {
            return false
        }
    }
}

public struct LocalFileMediaResourceId: Hashable, Equatable {
    public let fileId: Int64
    
    public var uniqueId: String {
        return "phnogram-local-file-\(self.fileId)"
    }
}

public class LocalFileMediaResource: PhnogramMediaResource, Codable {
    public let fileId: Int64
    public let size: Int64?
    
    public let isSecretRelated: Bool
    
    public init(fileId: Int64, size: Int64? = nil, isSecretRelated: Bool = false) {
        self.fileId = fileId
        self.size = size
        self.isSecretRelated = isSecretRelated
    }
    
    public required init(decoder: PostboxDecoder) {
        self.fileId = decoder.decodeInt64ForKey("f", orElse: 0)
        self.isSecretRelated = decoder.decodeBoolForKey("sr", orElse: false)
        if let size = decoder.decodeOptionalInt64ForKey("s64") {
            self.size = size
        } else if let size = decoder.decodeOptionalInt32ForKey("s") {
            self.size = Int64(size)
        } else {
            self.size = nil
        }
    }

    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: StringCodingKey.self)

        self.fileId = try container.decode(Int64.self, forKey: "f")
        self.isSecretRelated = try container.decodeIfPresent(Bool.self, forKey: "sr") ?? false
        if let size = try container.decodeIfPresent(Int64.self, forKey: "s64") {
            self.size = size
        } else {
            self.size = (try container.decodeIfPresent(Int32.self, forKey: "s")).flatMap(Int64.init)
        }
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeInt64(self.fileId, forKey: "f")
        encoder.encodeBool(self.isSecretRelated, forKey: "sr")
        if let size = self.size {
            encoder.encodeInt64(size, forKey: "s64")
        } else {
            encoder.encodeNil(forKey: "s64")
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: StringCodingKey.self)

        try container.encode(self.fileId, forKey: "f")
        try container.encode(self.isSecretRelated, forKey: "sr")
        try container.encodeIfPresent(self.size, forKey: "s64")
    }
    
    public var id: MediaResourceId {
        return MediaResourceId(LocalFileMediaResourceId(fileId: self.fileId).uniqueId)
    }
    
    public func isEqual(to: MediaResource) -> Bool {
        if let to = to as? LocalFileMediaResource {
            return self.fileId == to.fileId && self.size == to.size && self.isSecretRelated == to.isSecretRelated
        } else {
            return false
        }
    }
}

public struct LocalFileReferenceMediaResourceId: Hashable, Equatable {
    public let randomId: Int64
    
    public var uniqueId: String {
        return "local-file-\(self.randomId)"
    }
}

public class LocalFileReferenceMediaResource: PhnogramMediaResource {
    public let localFilePath: String
    public let randomId: Int64
    public let isUniquelyReferencedTemporaryFile: Bool
    public let size: Int64?
    
    public init(localFilePath: String, randomId: Int64, isUniquelyReferencedTemporaryFile: Bool = false, size: Int64? = nil) {
        self.localFilePath = localFilePath
        self.randomId = randomId
        self.isUniquelyReferencedTemporaryFile = isUniquelyReferencedTemporaryFile
        self.size = size
    }
    
    public required init(decoder: PostboxDecoder) {
        self.localFilePath = decoder.decodeStringForKey("p", orElse: "")
        self.randomId = decoder.decodeInt64ForKey("r", orElse: 0)
        self.isUniquelyReferencedTemporaryFile = decoder.decodeInt32ForKey("t", orElse: 0) != 0
        if let size = decoder.decodeOptionalInt64ForKey("s64") {
            self.size = size
        } else if let size = decoder.decodeOptionalInt32ForKey("s") {
            self.size = Int64(size)
        } else {
            self.size = nil
        }
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeString(self.localFilePath, forKey: "p")
        encoder.encodeInt64(self.randomId, forKey: "r")
        encoder.encodeInt32(self.isUniquelyReferencedTemporaryFile ? 1 : 0, forKey: "t")
        if let size = self.size {
            encoder.encodeInt64(size, forKey: "s64")
        } else {
            encoder.encodeNil(forKey: "s")
        }
    }
    
    public var id: MediaResourceId {
        return MediaResourceId(LocalFileReferenceMediaResourceId(randomId: self.randomId).uniqueId)
    }
    
    public func isEqual(to: MediaResource) -> Bool {
        if let to = to as? LocalFileReferenceMediaResource {
            return self.localFilePath == to.localFilePath && self.randomId == to.randomId && self.size == to.size && self.isUniquelyReferencedTemporaryFile == to.isUniquelyReferencedTemporaryFile
        } else {
            return false
        }
    }
}

public struct HttpReferenceMediaResourceId: Hashable, Equatable {
    public let url: String
    
    public var uniqueId: String {
        return "http-\(persistentHash32(self.url))"
    }
}

public final class HttpReferenceMediaResource: PhnogramMediaResource {
    public let url: String
    public let size: Int64?
    
    public init(url: String, size: Int64?) {
        self.url = url
        self.size = size
    }
    
    public required init(decoder: PostboxDecoder) {
        self.url = decoder.decodeStringForKey("u", orElse: "")
        if let size = decoder.decodeOptionalInt64ForKey("s64") {
            self.size = size
        } else if let size = decoder.decodeOptionalInt32ForKey("s") {
            self.size = Int64(size)
        } else {
            self.size = nil
        }
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeString(self.url, forKey: "u")
        if let size = self.size {
            encoder.encodeInt64(size, forKey: "s64")
        } else {
            encoder.encodeNil(forKey: "s64")
        }
    }
    
    public var id: MediaResourceId {
        return MediaResourceId(HttpReferenceMediaResourceId(url: self.url).uniqueId)
    }
    
    public func isEqual(to: MediaResource) -> Bool {
        if let to = to as? HttpReferenceMediaResource {
            return to.url == self.url
        } else {
            return false
        }
    }
}

public struct WebFileReferenceMediaResourceId: Hashable, Equatable {
    public let url: String
    public let accessHash: Int64
    public let size: Int64
    
    public var uniqueId: String {
        return "proxy-\(persistentHash32(self.url))-\(size)-\(accessHash)"
    }
}

protocol MediaResourceWithWebFileReference: PhnogramMediaResource {
    var apiInputLocation: Api.InputWebFileLocation { get }
}

public final class WebFileReferenceMediaResource: PhnogramMediaResource, MediaResourceWithWebFileReference {
    public let url: String
    public let actualSize: Int64
    public var size: Int64? {
        return self.actualSize
    }
    public let accessHash: Int64
    
    public init(url: String, size: Int64, accessHash: Int64) {
        self.url = url
        self.actualSize = size
        self.accessHash = accessHash
    }
    
    public required init(decoder: PostboxDecoder) {
        self.url = decoder.decodeStringForKey("u", orElse: "")
        if let size = decoder.decodeOptionalInt64ForKey("s64") {
            self.actualSize = size
        } else {
            self.actualSize = Int64(decoder.decodeInt32ForKey("s", orElse: 0))
        }
        self.accessHash = decoder.decodeInt64ForKey("h", orElse: 0)
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeString(self.url, forKey: "u")
        encoder.encodeInt64(self.actualSize, forKey: "s64")
        encoder.encodeInt64(self.accessHash, forKey: "h")
    }
    
    public var id: MediaResourceId {
        return MediaResourceId(WebFileReferenceMediaResourceId(url: self.url, accessHash: accessHash, size: self.actualSize).uniqueId)
    }
    
    public func isEqual(to: MediaResource) -> Bool {
        if let to = to as? WebFileReferenceMediaResource {
            return to.url == self.url && to.size == self.size && to.accessHash == self.accessHash
        } else {
            return false
        }
    }
    
    var apiInputLocation: Api.InputWebFileLocation {
        return .inputWebFileLocation(.init(url: self.url, accessHash: self.accessHash))
    }
}

final class AlbumCoverResource: PhnogramMediaResource, MediaResourceWithWebFileReference {
    var id: MediaResourceId {
        return MediaResourceId("AlbumCoverResource-\(self.datacenterId)-\(self.title)-\(self.performer)")
    }
    
    let datacenterId: Int
    let size: Int64? = nil
    
    func isEqual(to: MediaResource) -> Bool {
        return self === to
    }
    
    var fileReference: Data? {
        if let file = self.file, let resource = file.media.resource as? CloudDocumentMediaResource {
            return resource.fileReference
        } else {
            return nil
        }
    }
    
    let file: FileMediaReference?
    let title: String
    let performer: String
    let isThumbnail: Bool
    
    init(datacenterId: Int, file: FileMediaReference?, title: String, performer: String, isThumbnail: Bool) {
        self.datacenterId = datacenterId
        self.file = file
        self.title = title
        self.performer = performer
        self.isThumbnail = isThumbnail
    }
    
    init(decoder: PostboxDecoder) {
        preconditionFailure()
    }
    
    func encode(_ encoder: PostboxEncoder) {
    }
    
    var apiInputLocation: Api.InputWebFileLocation {
        var flags: Int32 = 0
        var document: Api.InputDocument?
        if let file = self.file, let resource = file.media.resource as? CloudDocumentMediaResource {
            document = .inputDocument(.init(id: resource.fileId, accessHash: resource.accessHash, fileReference: Buffer(data: resource.fileReference ?? Data())))
            flags |= 1 << 0
        }
        var requestTitle: String?
        var requestPerformer: String?
        if !self.title.isEmpty || !self.performer.isEmpty {
            requestTitle = self.title
            requestPerformer = self.performer
            flags |= 1 << 1
        }
        if self.isThumbnail {
            flags |= 1 << 2
        }
        return .inputWebFileAudioAlbumThumbLocation(.init(
            flags: flags,
            document: document,
            title: requestTitle,
            performer: requestPerformer
        ))
    }
}

public struct SecretFileMediaResourceId: Hashable, Equatable {
    public let fileId: Int64
    public let datacenterId: Int32
    
    public var uniqueId: String {
        return "secret-file-\(self.fileId)-\(self.datacenterId)"
    }
    
    public init(fileId: Int64, datacenterId: Int32) {
        self.fileId = fileId
        self.datacenterId = datacenterId
    }
}

public final class SecretFileMediaResource: PhnogramMediaResource {
    public let fileId: Int64
    public let accessHash: Int64
    public var size: Int64? {
        return self.decryptedSize
    }
    public let containerSize: Int64
    public let decryptedSize: Int64
    public let datacenterId: Int
    public let key: SecretFileEncryptionKey
    
    public init(fileId: Int64, accessHash: Int64, containerSize: Int64, decryptedSize: Int64, datacenterId: Int, key: SecretFileEncryptionKey) {
        self.fileId = fileId
        self.accessHash = accessHash
        self.containerSize = containerSize
        self.decryptedSize = decryptedSize
        self.datacenterId = datacenterId
        self.key = key
    }
    
    public init(decoder: PostboxDecoder) {
        self.fileId = decoder.decodeInt64ForKey("i", orElse: 0)
        self.accessHash = decoder.decodeInt64ForKey("a", orElse: 0)
        
        if let containerSize = decoder.decodeOptionalInt64ForKey("s64") {
            self.containerSize = containerSize
        } else {
            self.containerSize = Int64(decoder.decodeInt32ForKey("s", orElse: 0))
        }
        if let decryptedSize = decoder.decodeOptionalInt64ForKey("ds64") {
            self.decryptedSize = decryptedSize
        } else {
            self.decryptedSize = Int64(decoder.decodeInt32ForKey("ds", orElse: 0))
        }
        self.datacenterId = Int(decoder.decodeInt32ForKey("d", orElse: 0))
        self.key = decoder.decodeObjectForKey("k", decoder: { SecretFileEncryptionKey(decoder: $0) }) as! SecretFileEncryptionKey
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeInt64(self.fileId, forKey: "i")
        encoder.encodeInt64(self.accessHash, forKey: "a")
        encoder.encodeInt64(self.containerSize, forKey: "s64")
        encoder.encodeInt64(self.decryptedSize, forKey: "ds64")
        encoder.encodeInt32(Int32(self.datacenterId), forKey: "d")
        encoder.encodeObject(self.key, forKey: "k")
    }
    
    public var id: MediaResourceId {
        return MediaResourceId(SecretFileMediaResourceId(fileId: self.fileId, datacenterId: Int32(self.datacenterId)).uniqueId)
    }
    
    public func isEqual(to: MediaResource) -> Bool {
        if let to = to as? SecretFileMediaResource {
            if self.fileId != to.fileId {
                return false
            }
            if self.accessHash != to.accessHash {
                return false
            }
            if self.containerSize != to.containerSize {
                return false
            }
            if self.decryptedSize != to.decryptedSize {
                return false
            }
            if self.datacenterId != to.datacenterId {
                return false
            }
            if self.key != to.key {
                return false
            }
            return true
        } else {
            return false
        }
    }
}

public struct EmptyMediaResourceId {
    public var uniqueId: String {
        return "empty-resource"
    }
    
    public var hashValue: Int {
        return 0
    }
}

public final class EmptyMediaResource: PhnogramMediaResource {
    public var size: Int64? {
        return nil
    }
    
    public init() {
    }
    
    public init(decoder: PostboxDecoder) {
    }
    
    public func encode(_ encoder: PostboxEncoder) {
    }
    
    public var id: MediaResourceId {
        return MediaResourceId(EmptyMediaResourceId().uniqueId)
    }
    
    public func isEqual(to: MediaResource) -> Bool {
        return to is EmptyMediaResource
    }
}

public struct WallpaperDataResourceId {
    public var uniqueId: String {
        return "wallpaper-\(self.slug)"
    }

    public var hashValue: Int {
        return self.slug.hashValue
    }

    public var slug: String

    public init(slug: String) {
        self.slug = slug
    }
}

public final class WallpaperDataResource: PhnogramMediaResource {
    public var size: Int64? {
        return nil
    }
    
    public let slug: String

    public init(slug: String) {
        self.slug = slug
    }

    public init(decoder: PostboxDecoder) {
        self.slug = decoder.decodeStringForKey("s", orElse: "")
    }

    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeString(self.slug, forKey: "s")
    }

    public var id: MediaResourceId {
        return MediaResourceId(WallpaperDataResourceId(slug: self.slug).uniqueId)
    }

    public func isEqual(to: MediaResource) -> Bool {
        guard let to = to as? WallpaperDataResource else {
            return false
        }
        if self.slug != to.slug {
            return false
        }
        return true
    }
}

public func PhnogramMediaResource_parse(flatBuffersData data: Data) throws -> PhnogramMediaResource {
    var byteBuffer = ByteBuffer(data: data)
    let flatBuffersObject: TelegramCore_PhnogramMediaResource = FlatBuffers_getRoot(byteBuffer: &byteBuffer)
    
    return try PhnogramMediaResource_parse(flatBuffersObject: flatBuffersObject)
}
    
public func PhnogramMediaResource_parse(flatBuffersObject: TelegramCore_PhnogramMediaResource) throws -> PhnogramMediaResource {
    switch flatBuffersObject.valueType {
    case .phnogrammediaresourceCloudfilemediaresource:
        guard let value = flatBuffersObject.value(type: TelegramCore_PhnogramMediaResource_CloudFileMediaResource.self) else {
            throw FlatBuffersError.missingRequiredField()
        }
        return CloudFileMediaResource(
            datacenterId: Int(value.datacenterId),
            volumeId: value.volumeId,
            localId: value.localId,
            secret: value.secret,
            size: value.size == 0 ? nil : value.size,
            fileReference: value.fileReference.isEmpty ? nil : Data(value.fileReference)
        )
    case .phnogrammediaresourceClouddocumentsizemediaresource:
        guard let value = flatBuffersObject.value(type: TelegramCore_PhnogramMediaResource_CloudDocumentSizeMediaResource.self) else {
            throw FlatBuffersError.missingRequiredField()
        }
        return CloudDocumentSizeMediaResource(
            datacenterId: value.datacenterId,
            documentId: value.documentId,
            accessHash: value.accessHash,
            sizeSpec: value.sizeSpec,
            fileReference: value.fileReference.isEmpty ? nil : Data(value.fileReference)
        )
    case .phnogrammediaresourceCloudphotosizemediaresource:
        guard let value = flatBuffersObject.value(type: TelegramCore_PhnogramMediaResource_CloudPhotoSizeMediaResource.self) else {
            throw FlatBuffersError.missingRequiredField()
        }
        return CloudPhotoSizeMediaResource(
            datacenterId: value.datacenterId,
            photoId: value.photoId,
            accessHash: value.accessHash,
            sizeSpec: value.sizeSpec,
            size: value.size == 0 ? nil : value.size,
            fileReference: value.fileReference.isEmpty ? nil : Data(value.fileReference)
        )
    case .phnogrammediaresourceCloudpeerphotosizemediaresource:
        guard let value = flatBuffersObject.value(type: TelegramCore_PhnogramMediaResource_CloudPeerPhotoSizeMediaResource.self) else {
            throw FlatBuffersError.missingRequiredField()
        }
        let sizeSpec: CloudPeerPhotoSizeSpec
        switch value.sizeSpec {
        case .small:
            sizeSpec = .small
        case .fullSize:
            sizeSpec = .fullSize
        }
        return CloudPeerPhotoSizeMediaResource(
            datacenterId: value.datacenterId,
            photoId: value.photoId == Int64.min ? nil : value.photoId,
            sizeSpec: sizeSpec,
            volumeId: value.volumeId == Int64.min ? nil : value.volumeId,
            localId: value.localId == Int32.min ? nil : value.localId
        )
    case .phnogrammediaresourceCloudstickerpackthumbnailmediaresource:
        guard let value = flatBuffersObject.value(type: TelegramCore_PhnogramMediaResource_CloudStickerPackThumbnailMediaResource.self) else {
            throw FlatBuffersError.missingRequiredField()
        }
        return CloudStickerPackThumbnailMediaResource(
            datacenterId: value.datacenterId,
            thumbVersion: value.thumbVersion == Int32.min ? nil : value.thumbVersion,
            volumeId: value.volumeId == Int64.min ? nil : value.volumeId,
            localId: value.localId == Int32.min ? nil : value.localId
        )
    case .phnogrammediaresourceClouddocumentmediaresource:
        guard let value = flatBuffersObject.value(type: TelegramCore_PhnogramMediaResource_CloudDocumentMediaResource.self) else {
            throw FlatBuffersError.missingRequiredField()
        }
        return CloudDocumentMediaResource(
            datacenterId: Int(value.datacenterId),
            fileId: value.fileId,
            accessHash: value.accessHash,
            size: value.size == 0 ? nil : value.size,
            fileReference: value.fileReference.isEmpty ? nil : Data(value.fileReference),
            fileName: value.fileName
        )
    case .phnogrammediaresourceLocalfilemediaresource:
        guard let value = flatBuffersObject.value(type: TelegramCore_PhnogramMediaResource_LocalFileMediaResource.self) else {
            throw FlatBuffersError.missingRequiredField()
        }
        return LocalFileMediaResource(
            fileId: value.fileId,
            size: value.size == Int64.min ? nil : value.size,
            isSecretRelated: value.isSecretRelated
        )
    case .none_:
        throw FlatBuffersError.missingRequiredField()
    }
}

public func PhnogramMediaResource_serialize(resource: PhnogramMediaResource, flatBuffersBuilder builder: inout FlatBufferBuilder) -> Offset? {
    switch resource {
    case let resource as CloudFileMediaResource:
        let fileReferenceOffset = resource.fileReference.flatMap { builder.createVector(bytes: $0) }
        
        let start = TelegramCore_PhnogramMediaResource_CloudFileMediaResource.startPhnogramMediaResource_CloudFileMediaResource(&builder)
        
        TelegramCore_PhnogramMediaResource_CloudFileMediaResource.add(datacenterId: Int32(resource.datacenterId), &builder)
        TelegramCore_PhnogramMediaResource_CloudFileMediaResource.add(volumeId: resource.volumeId, &builder)
        TelegramCore_PhnogramMediaResource_CloudFileMediaResource.add(localId: resource.localId, &builder)
        TelegramCore_PhnogramMediaResource_CloudFileMediaResource.add(secret: resource.secret, &builder)
        TelegramCore_PhnogramMediaResource_CloudFileMediaResource.add(size: resource.size ?? 0, &builder)
        
        if let fileReferenceOffset {
            TelegramCore_PhnogramMediaResource_CloudFileMediaResource.addVectorOf(fileReference: fileReferenceOffset, &builder)
        }
        
        let offset = TelegramCore_PhnogramMediaResource_CloudFileMediaResource.endPhnogramMediaResource_CloudFileMediaResource(&builder, start: start)
        return TelegramCore_PhnogramMediaResource.createPhnogramMediaResource(&builder, valueType: .phnogrammediaresourceCloudfilemediaresource, valueOffset: offset)
    case let resource as CloudDocumentSizeMediaResource:
        let sizeSpecOffset = builder.create(string: resource.sizeSpec)
        let fileReferenceOffset = resource.fileReference.flatMap { builder.createVector(bytes: $0) }
        
        let start = TelegramCore_PhnogramMediaResource_CloudDocumentSizeMediaResource.startPhnogramMediaResource_CloudDocumentSizeMediaResource(&builder)
        
        TelegramCore_PhnogramMediaResource_CloudDocumentSizeMediaResource.add(datacenterId: Int32(resource.datacenterId), &builder)
        TelegramCore_PhnogramMediaResource_CloudDocumentSizeMediaResource.add(documentId: resource.documentId, &builder)
        TelegramCore_PhnogramMediaResource_CloudDocumentSizeMediaResource.add(accessHash: resource.accessHash, &builder)
        TelegramCore_PhnogramMediaResource_CloudDocumentSizeMediaResource.add(sizeSpec: sizeSpecOffset, &builder)
        if let fileReferenceOffset {
            TelegramCore_PhnogramMediaResource_CloudDocumentSizeMediaResource.addVectorOf(fileReference: fileReferenceOffset, &builder)
        }
        
        let offset = TelegramCore_PhnogramMediaResource_CloudDocumentSizeMediaResource.endPhnogramMediaResource_CloudDocumentSizeMediaResource(&builder, start: start)
        return TelegramCore_PhnogramMediaResource.createPhnogramMediaResource(&builder, valueType: .phnogrammediaresourceClouddocumentsizemediaresource, valueOffset: offset)
    case let resource as CloudPhotoSizeMediaResource:
        let sizeSpecOffset = builder.create(string: resource.sizeSpec)
        let fileReferenceOffset = resource.fileReference.flatMap { builder.createVector(bytes: $0) }
        
        let start = TelegramCore_PhnogramMediaResource_CloudPhotoSizeMediaResource.startPhnogramMediaResource_CloudPhotoSizeMediaResource(&builder)
        
        TelegramCore_PhnogramMediaResource_CloudPhotoSizeMediaResource.add(datacenterId: Int32(resource.datacenterId), &builder)
        TelegramCore_PhnogramMediaResource_CloudPhotoSizeMediaResource.add(photoId: resource.photoId, &builder)
        TelegramCore_PhnogramMediaResource_CloudPhotoSizeMediaResource.add(accessHash: resource.accessHash, &builder)
        TelegramCore_PhnogramMediaResource_CloudPhotoSizeMediaResource.add(sizeSpec: sizeSpecOffset, &builder)
        TelegramCore_PhnogramMediaResource_CloudPhotoSizeMediaResource.add(size: resource.size ?? 0, &builder)
        if let fileReferenceOffset {
            TelegramCore_PhnogramMediaResource_CloudPhotoSizeMediaResource.addVectorOf(fileReference: fileReferenceOffset, &builder)
        }
        
        let offset = TelegramCore_PhnogramMediaResource_CloudPhotoSizeMediaResource.endPhnogramMediaResource_CloudPhotoSizeMediaResource(&builder, start: start)
        return TelegramCore_PhnogramMediaResource.createPhnogramMediaResource(&builder, valueType: .phnogrammediaresourceCloudphotosizemediaresource, valueOffset: offset)
    case let resource as CloudPeerPhotoSizeMediaResource:
        let start = TelegramCore_PhnogramMediaResource_CloudPeerPhotoSizeMediaResource.startPhnogramMediaResource_CloudPeerPhotoSizeMediaResource(&builder)
        
        let sizeSpec: TelegramCore_CloudPeerPhotoSizeSpec
        switch resource.sizeSpec {
        case .small:
            sizeSpec = .small
        case .fullSize:
            sizeSpec = .fullSize
        }
        
        TelegramCore_PhnogramMediaResource_CloudPeerPhotoSizeMediaResource.add(datacenterId: Int32(resource.datacenterId), &builder)
        TelegramCore_PhnogramMediaResource_CloudPeerPhotoSizeMediaResource.add(photoId: resource.photoId ?? Int64.min, &builder)
        TelegramCore_PhnogramMediaResource_CloudPeerPhotoSizeMediaResource.add(sizeSpec: sizeSpec, &builder)
        TelegramCore_PhnogramMediaResource_CloudPeerPhotoSizeMediaResource.add(volumeId: resource.volumeId ?? Int64.min, &builder)
        TelegramCore_PhnogramMediaResource_CloudPeerPhotoSizeMediaResource.add(localId: resource.localId ?? Int32.min, &builder)
        
        let offset = TelegramCore_PhnogramMediaResource_CloudPeerPhotoSizeMediaResource.endPhnogramMediaResource_CloudPeerPhotoSizeMediaResource(&builder, start: start)
        return TelegramCore_PhnogramMediaResource.createPhnogramMediaResource(&builder, valueType: .phnogrammediaresourceCloudpeerphotosizemediaresource, valueOffset: offset)
    case let resource as CloudStickerPackThumbnailMediaResource:
        let start = TelegramCore_PhnogramMediaResource_CloudStickerPackThumbnailMediaResource.startPhnogramMediaResource_CloudStickerPackThumbnailMediaResource(&builder)
        
        TelegramCore_PhnogramMediaResource_CloudStickerPackThumbnailMediaResource.add(datacenterId: Int32(resource.datacenterId), &builder)
        TelegramCore_PhnogramMediaResource_CloudStickerPackThumbnailMediaResource.add(thumbVersion: resource.thumbVersion ?? Int32.min, &builder)
        TelegramCore_PhnogramMediaResource_CloudStickerPackThumbnailMediaResource.add(volumeId: resource.volumeId ?? Int64.min, &builder)
        TelegramCore_PhnogramMediaResource_CloudStickerPackThumbnailMediaResource.add(localId: resource.localId ?? Int32.min, &builder)
        
        let offset = TelegramCore_PhnogramMediaResource_CloudStickerPackThumbnailMediaResource.endPhnogramMediaResource_CloudStickerPackThumbnailMediaResource(&builder, start: start)
        return TelegramCore_PhnogramMediaResource.createPhnogramMediaResource(&builder, valueType: .phnogrammediaresourceCloudstickerpackthumbnailmediaresource, valueOffset: offset)
    case let resource as CloudDocumentMediaResource:
        let fileNameOffset = resource.fileName.flatMap { builder.create(string: $0) }
        let fileReferenceOffset = resource.fileReference.flatMap { builder.createVector(bytes: $0) }
        
        let start = TelegramCore_PhnogramMediaResource_CloudDocumentMediaResource.startPhnogramMediaResource_CloudDocumentMediaResource(&builder)
        
        TelegramCore_PhnogramMediaResource_CloudDocumentMediaResource.add(datacenterId: Int32(resource.datacenterId), &builder)
        TelegramCore_PhnogramMediaResource_CloudDocumentMediaResource.add(fileId: resource.fileId, &builder)
        TelegramCore_PhnogramMediaResource_CloudDocumentMediaResource.add(accessHash: resource.accessHash, &builder)
        TelegramCore_PhnogramMediaResource_CloudDocumentMediaResource.add(size: resource.size ?? 0, &builder)
        if let fileReferenceOffset {
            TelegramCore_PhnogramMediaResource_CloudDocumentMediaResource.addVectorOf(fileReference: fileReferenceOffset, &builder)
        }
        if let fileNameOffset {
            TelegramCore_PhnogramMediaResource_CloudDocumentMediaResource.add(fileName: fileNameOffset, &builder)
        }
        
        let offset = TelegramCore_PhnogramMediaResource_CloudDocumentMediaResource.endPhnogramMediaResource_CloudDocumentMediaResource(&builder, start: start)
        return TelegramCore_PhnogramMediaResource.createPhnogramMediaResource(&builder, valueType: .phnogrammediaresourceClouddocumentmediaresource, valueOffset: offset)
    case let resource as LocalFileMediaResource:
        let start = TelegramCore_PhnogramMediaResource_LocalFileMediaResource.startPhnogramMediaResource_LocalFileMediaResource(&builder)
        
        TelegramCore_PhnogramMediaResource_LocalFileMediaResource.add(fileId: resource.fileId, &builder)
        TelegramCore_PhnogramMediaResource_LocalFileMediaResource.add(size: resource.size ?? Int64.min, &builder)
        TelegramCore_PhnogramMediaResource_LocalFileMediaResource.add(isSecretRelated: resource.isSecretRelated, &builder)
        
        let offset = TelegramCore_PhnogramMediaResource_LocalFileMediaResource.endPhnogramMediaResource_LocalFileMediaResource(&builder, start: start)
        return TelegramCore_PhnogramMediaResource.createPhnogramMediaResource(&builder, valueType: .phnogrammediaresourceLocalfilemediaresource, valueOffset: offset)
    default:
        assertionFailure()
        return nil
    }
}

public extension TelegramCore_PhnogramMediaResource {
    var id: MediaResourceId {
        switch self.valueType {
        case .phnogrammediaresourceCloudfilemediaresource:
            guard let value = self.value(type: TelegramCore_PhnogramMediaResource_CloudFileMediaResource.self) else {
                return MediaResourceId("")
            }
            return MediaResourceId(CloudFileMediaResourceId(datacenterId: Int(value.datacenterId), volumeId: value.volumeId, localId: value.localId, secret: value.secret).uniqueId)
        case .phnogrammediaresourceClouddocumentsizemediaresource:
            guard let value = self.value(type: TelegramCore_PhnogramMediaResource_CloudDocumentSizeMediaResource.self) else {
                return MediaResourceId("")
            }
            return MediaResourceId(CloudDocumentSizeMediaResourceId(datacenterId: Int32(value.datacenterId), documentId: value.documentId, sizeSpec: value.sizeSpec).uniqueId)
        case .phnogrammediaresourceCloudphotosizemediaresource:
            guard let value = self.value(type: TelegramCore_PhnogramMediaResource_CloudPhotoSizeMediaResource.self) else {
                return MediaResourceId("")
            }
            return MediaResourceId(CloudPhotoSizeMediaResourceId(datacenterId: Int32(value.datacenterId), photoId: value.photoId, sizeSpec: value.sizeSpec).uniqueId)
        case .phnogrammediaresourceCloudpeerphotosizemediaresource:
            guard let value = self.value(type: TelegramCore_PhnogramMediaResource_CloudPeerPhotoSizeMediaResource.self) else {
                return MediaResourceId("")
            }
            let sizeSpec: CloudPeerPhotoSizeSpec
            switch value.sizeSpec {
            case .small:
                sizeSpec = .small
            case .fullSize:
                sizeSpec = .fullSize
            }
            return MediaResourceId(CloudPeerPhotoSizeMediaResourceId(datacenterId: Int32(value.datacenterId), photoId: value.photoId, sizeSpec: sizeSpec, volumeId: value.volumeId, localId: value.localId).uniqueId)
        case .phnogrammediaresourceCloudstickerpackthumbnailmediaresource:
            guard let value = self.value(type: TelegramCore_PhnogramMediaResource_CloudStickerPackThumbnailMediaResource.self) else {
                return MediaResourceId("")
            }
            return MediaResourceId(CloudStickerPackThumbnailMediaResourceId(datacenterId: Int32(value.datacenterId), thumbVersion: value.thumbVersion, volumeId: value.volumeId, localId: value.localId).uniqueId)
        case .phnogrammediaresourceClouddocumentmediaresource:
            guard let value = self.value(type: TelegramCore_PhnogramMediaResource_CloudDocumentMediaResource.self) else {
                return MediaResourceId("")
            }
            return MediaResourceId(CloudDocumentMediaResourceId(datacenterId: Int(value.datacenterId), fileId: value.fileId).uniqueId)
        case .phnogrammediaresourceLocalfilemediaresource:
            guard let value = self.value(type: TelegramCore_PhnogramMediaResource_LocalFileMediaResource.self) else {
                return MediaResourceId("")
            }
            return MediaResourceId(LocalFileMediaResourceId(fileId: value.fileId).uniqueId)
        case .none_:
            return MediaResourceId("")
        }
    }
}
