import Foundation
import Postbox
import SwiftSignalKit
import MtProtoKit
internal import TelegramApi

public extension PhnogramEngine.Phno {
    /// The server turns any picture into a sticker, which is then sent like every other sticker. A picture with see-through parts
    /// keeps its shape; `isOutlined` draws a white edge around it.
    func makeSticker(imageData: Data, emoji: String, isOutlined: Bool) -> Signal<PhnogramMediaFile, PhnoError> {
        return multipartUpload(network: self.account.network, postbox: self.account.postbox, source: .data(imageData), encrypt: false, tag: PhnogramMediaResourceFetchTag(statsCategory: .image, userContentType: .image), hintFileSize: nil, hintFileIsLarge: false, forceNoBigParts: true)
        |> mapError { _ -> PhnoError in
            return .generic
        }
        |> mapToSignal { result -> Signal<PhnogramMediaFile, PhnoError> in
            guard case let .inputFile(file) = result else {
                return .complete()
            }
            return self.request(Api.functions.phno.makeSticker(flags: isOutlined ? (1 << 0) : 0, file: file, emoji: emoji))
            |> mapToSignal { document -> Signal<PhnogramMediaFile, PhnoError> in
                guard let sticker = phnogramMediaFileFromApiDocument(document, altDocuments: nil) else {
                    return .fail(.generic)
                }
                return .single(sticker)
            }
        }
    }
    
    /// Sends a card that opens the pack.
    func sendStickerPack(_ pack: StickerPackCollectionInfo, peerId: EnginePeer.Id) -> Signal<Never, PhnoError> {
        let stickerSet = StickerPackReference.id(id: pack.id.id, accessHash: pack.accessHash).apiInputStickerSet
        return self.inputPeer(peerId)
        |> mapToSignal { inputPeer -> Signal<Never, PhnoError> in
            return self.requestUpdates(Api.functions.phno.sendStickerPack(peer: inputPeer, stickerset: stickerSet, randomId: PhnogramEngine.Phno.newRandomId()))
        }
    }
}
