import Foundation
import Postbox

public enum PhnogramMediaExpiredContentData: Int32 {
    case image
    case file
    case voiceMessage
    case videoMessage
}

public final class PhnogramMediaExpiredContent: Media, Equatable {
    public let data: PhnogramMediaExpiredContentData
    
    public let id: MediaId? = nil
    public let peerIds: [PeerId] = []
    
    public init(data: PhnogramMediaExpiredContentData) {
        self.data = data
    }
    
    public init(decoder: PostboxDecoder) {
        self.data = PhnogramMediaExpiredContentData(rawValue: decoder.decodeInt32ForKey("d", orElse: 0))!
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeInt32(self.data.rawValue, forKey: "d")
    }
    
    public static func ==(lhs: PhnogramMediaExpiredContent, rhs: PhnogramMediaExpiredContent) -> Bool {
        return lhs.isEqual(to: rhs)
    }
    
    public func isEqual(to other: Media) -> Bool {
        if let other = other as? PhnogramMediaExpiredContent {
            return self.data == other.data
        } else {
            return false
        }
    }
    
    public func isSemanticallyEqual(to other: Media) -> Bool {
        return self.isEqual(to: other)
    }
}
