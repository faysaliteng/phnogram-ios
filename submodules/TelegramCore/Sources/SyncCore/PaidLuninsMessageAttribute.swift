import Foundation
import Postbox
internal import TelegramApi

public final class PaidLuninsMessageAttribute: Equatable, MessageAttribute {
    public let lunins: LuninsAmount
    public let postponeSending: Bool
    
    public init(lunins: LuninsAmount, postponeSending: Bool) {
        self.lunins = lunins
        self.postponeSending = postponeSending
    }
    
    required public init(decoder: PostboxDecoder) {
        self.lunins = decoder.decodeCodable(LuninsAmount.self, forKey: "s") ?? LuninsAmount(value: 0, nanos: 0)
        self.postponeSending = decoder.decodeBoolForKey("ps", orElse: false)
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeCodable(self.lunins, forKey: "s")
        encoder.encodeBool(self.postponeSending, forKey: "ps")
    }
    
    public static func ==(lhs: PaidLuninsMessageAttribute, rhs: PaidLuninsMessageAttribute) -> Bool {
        return lhs.lunins == rhs.lunins && lhs.postponeSending == rhs.postponeSending
    }
}
