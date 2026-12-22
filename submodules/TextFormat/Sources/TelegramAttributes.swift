import Foundation
import TelegramCore

public final class PhnogramHashtag {
    public let peerName: String?
    public let hashtag: String
    
    public init(peerName: String?, hashtag: String) {
        self.peerName = peerName
        self.hashtag = hashtag
    }
}

public final class PhnogramPeerMention {
    public let peerId: EnginePeer.Id
    public let mention: String
    
    public init(peerId: EnginePeer.Id, mention: String) {
        self.peerId = peerId
        self.mention = mention
    }
}

public final class PhnogramTimecode {
    public let time: Double
    public let text: String
    
    public init(time: Double, text: String) {
        self.time = time
        self.text = text
    }
}

public final class PhnogramTonAddress {
    public let address: String
    public let range: NSRange

    public init(address: String, range: NSRange) {
        self.address = address
        self.range = range
    }
}

public struct PhnogramTextAttributes {
    public static let URL = "UrlAttributeT"
    public static let PeerMention = "PhnogramPeerMention"
    public static let PeerTextMention = "PhnogramPeerTextMention"
    public static let BotCommand = "PhnogramBotCommand"
    public static let Hashtag = "PhnogramHashtag"
    public static let BankCard = "PhnogramBankCard"
    public static let TonAddress = "PhnogramTonAddress"
    public static let Timecode = "PhnogramTimecode"
    public static let BlockQuote = "PhnogramBlockQuote"
    public static let Pre = "PhnogramPre"
    public static let Spoiler = "PhnogramSpoiler"
    public static let Code = "PhnogramCode"
    public static let Button = "PhnogramButton"
    public static let Date = "PhnogramDate"
}
