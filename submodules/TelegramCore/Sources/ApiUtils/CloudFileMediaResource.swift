import Foundation
import Postbox
internal import TelegramApi


protocol PhnogramCloudMediaResource: PhnogramMediaResource {
    func apiInputLocation(fileReference: Data?) -> Api.InputFileLocation?
}

/// Identifies a downloadable cloud resource in a log report: its id, as the FetchV2 log lines
/// name it. (An Api value prints only its constructor name.)
public func extractMediaResourceDebugInfo(resource: MediaResource) -> String? {
    guard let cloudResource = resource as? PhnogramCloudMediaResource, cloudResource.apiInputLocation(fileReference: nil) != nil else {
        return nil
    }
    return resource.id.stringRepresentation
}

public protocol PhnogramMultipartFetchableResource: PhnogramMediaResource {
    var datacenterId: Int { get }
}

public protocol PhnogramCloudMediaResourceWithFileReference {
    var fileReference: Data? { get }
}

extension CloudFileMediaResource: PhnogramCloudMediaResource, PhnogramMultipartFetchableResource, PhnogramCloudMediaResourceWithFileReference {
    func apiInputLocation(fileReference: Data?) -> Api.InputFileLocation? {
        return Api.InputFileLocation.inputFileLocation(.init(volumeId: self.volumeId, localId: self.localId, secret: self.secret, fileReference: Buffer(data: fileReference ?? Data())))
    }
}

extension CloudPhotoSizeMediaResource: PhnogramCloudMediaResource, PhnogramMultipartFetchableResource, PhnogramCloudMediaResourceWithFileReference {
    func apiInputLocation(fileReference: Data?) -> Api.InputFileLocation? {
        return Api.InputFileLocation.inputPhotoFileLocation(.init(id: self.photoId, accessHash: self.accessHash, fileReference: Buffer(data: fileReference ?? Data()), thumbSize: self.sizeSpec))
    }
}

extension CloudDocumentSizeMediaResource: PhnogramCloudMediaResource, PhnogramMultipartFetchableResource, PhnogramCloudMediaResourceWithFileReference {
    func apiInputLocation(fileReference: Data?) -> Api.InputFileLocation? {
        return Api.InputFileLocation.inputDocumentFileLocation(.init(id: self.documentId, accessHash: self.accessHash, fileReference: Buffer(data: fileReference ?? Data()), thumbSize: self.sizeSpec))
    }
}

extension CloudPeerPhotoSizeMediaResource: PhnogramMultipartFetchableResource {
    func apiInputLocation(peerReference: PeerReference) -> Api.InputFileLocation? {
        let flags: Int32
        switch self.sizeSpec {
            case .small:
                flags = 0
            case .fullSize:
                flags = 1 << 0
        }
        if let photoId = self.photoId {
            return Api.InputFileLocation.inputPeerPhotoFileLocation(.init(flags: flags, peer: peerReference.inputPeer, photoId: photoId))
        } else {
            return nil
        }
    }
}

extension CloudStickerPackThumbnailMediaResource: PhnogramMultipartFetchableResource {
    func apiInputLocation(packReference: StickerPackReference) -> Api.InputFileLocation? {
        if let thumbVersion = self.thumbVersion {
            return Api.InputFileLocation.inputStickerSetThumb(.init(stickerset: packReference.apiInputStickerSet, thumbVersion: thumbVersion))
        } else {
            return nil
        }
    }
}

extension CloudDocumentMediaResource: PhnogramCloudMediaResource, PhnogramMultipartFetchableResource, PhnogramCloudMediaResourceWithFileReference {
    func apiInputLocation(fileReference: Data?) -> Api.InputFileLocation? {
        return Api.InputFileLocation.inputDocumentFileLocation(.init(id: self.fileId, accessHash: self.accessHash, fileReference: Buffer(data: fileReference ?? Data()), thumbSize: ""))
    }
}

extension SecretFileMediaResource: PhnogramCloudMediaResource, PhnogramMultipartFetchableResource {
    func apiInputLocation(fileReference: Data?) -> Api.InputFileLocation? {
        return .inputEncryptedFileLocation(.init(id: self.fileId, accessHash: self.accessHash))
    }
}
