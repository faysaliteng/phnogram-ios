import Foundation
import FlatBuffers
import FlatSerialization
import Postbox

public func PhnogramMedia_parse(flatBuffersObject: TelegramCore_Media) throws -> Media {
    //TODO:release support other media types
    switch flatBuffersObject.valueType {
    case .mediaPhnogrammediafile:
        guard let value = flatBuffersObject.value(type: TelegramCore_Media_PhnogramMediaFile.self) else {
            throw FlatBuffersError.missingRequiredField()
        }
        return try PhnogramMediaFile(flatBuffersObject: value.file)
    case .mediaPhnogrammediaimage:
        guard let value = flatBuffersObject.value(type: TelegramCore_Media_PhnogramMediaImage.self) else {
            throw FlatBuffersError.missingRequiredField()
        }
        return try PhnogramMediaImage(flatBuffersObject: value.image)
    case .none_:
        throw FlatBuffersError.missingRequiredField()
    }
}

public func PhnogramMedia_serialize(media: Media, flatBuffersBuilder builder: inout FlatBufferBuilder) -> Offset? {
    //TODO:release support other media types
    switch media {
    case let file as PhnogramMediaFile:
        let fileOffset = file.encodeToFlatBuffers(builder: &builder)
        let start = TelegramCore_Media_PhnogramMediaFile.startMedia_PhnogramMediaFile(&builder)
        TelegramCore_Media_PhnogramMediaFile.add(file: fileOffset, &builder)
        let offset = TelegramCore_Media_PhnogramMediaFile.endMedia_PhnogramMediaFile(&builder, start: start)
        return TelegramCore_Media.createMedia(&builder, valueType: .mediaPhnogrammediafile, valueOffset: offset)
    case let image as PhnogramMediaImage:
        let imageOffset = image.encodeToFlatBuffers(builder: &builder)
        let start = TelegramCore_Media_PhnogramMediaImage.startMedia_PhnogramMediaImage(&builder)
        TelegramCore_Media_PhnogramMediaImage.add(image: imageOffset, &builder)
        let offset = TelegramCore_Media_PhnogramMediaImage.endMedia_PhnogramMediaImage(&builder, start: start)
        return TelegramCore_Media.createMedia(&builder, valueType: .mediaPhnogrammediaimage, valueOffset: offset)
    default:
        assert(false)
        return nil
    }
}

public enum PhnogramMedia {
    public struct Accessor {
        let _wrappedMedia: Media?
        let _wrapped: TelegramCore_Media?
        
        public init(_ wrapped: TelegramCore_Media) {
            self._wrapped = wrapped
            self._wrappedMedia = nil
        }
        
        public init(_ wrapped: Media) {
            self._wrapped = nil
            self._wrappedMedia = wrapped
        }
        
        public func _parse() -> Media {
            if let _wrappedMedia = self._wrappedMedia {
                return _wrappedMedia
            } else {
                return try! PhnogramMedia_parse(flatBuffersObject: self._wrapped!)
            }
        }
    }
}

public extension PhnogramMedia.Accessor {
    var id: MediaId? {
        //TODO:release support other media types
        if let _wrappedMedia = self._wrappedMedia {
            return _wrappedMedia.id
        }
        
        switch self._wrapped!.valueType {
        case .mediaPhnogrammediafile:
            guard let value = self._wrapped!.value(type: TelegramCore_Media_PhnogramMediaFile.self) else {
                return nil
            }
            return MediaId(value.file.fileId)
        case .mediaPhnogrammediaimage:
            guard let value = self._wrapped!.value(type: TelegramCore_Media_PhnogramMediaImage.self) else {
                return nil
            }
            return MediaId(value.image.imageId)
        case .none_:
            return nil
        }
    }
}
