import Foundation
import Postbox
import MtProtoKit
import SwiftSignalKit
internal import TelegramApi

public final class LuninGiftsList: Codable, Equatable {
    public let items: [LuninGift]
    public let hashValue: Int32

    public init(items: [LuninGift], hashValue: Int32) {
        self.items = items
        self.hashValue = hashValue
    }

    public static func ==(lhs: LuninGiftsList, rhs: LuninGiftsList) -> Bool {
        if lhs === rhs {
            return true
        }
        if lhs.items != rhs.items {
            return false
        }
        if lhs.hashValue != rhs.hashValue {
            return false
        }
        return true
    }
}

public enum LuninGift: Equatable, Codable, PostboxCoding {
    enum CodingKeys: String, CodingKey {
        case type
        case value
    }
    
    public struct Gift: Equatable, Codable, PostboxCoding {
        public struct Flags: OptionSet {
            public var rawValue: Int32
            
            public init(rawValue: Int32) {
                self.rawValue = rawValue
            }
            
            public static let isBirthdayGift = Flags(rawValue: 1 << 0)
            public static let requiresPremium = Flags(rawValue: 1 << 1)
            public static let peerColorAvailable = Flags(rawValue: 1 << 2)
            public static let isAuction = Flags(rawValue: 1 << 3)
        }
        
        enum CodingKeys: String, CodingKey {
            case id
            case title
            case file
            case price
            case convertLunins
            case availability
            case soldOut
            case flags
            case upgradeLunins
            case releasedBy
            case perUserLimit
            case lockedUntilDate
            case auctionSlug
            case auctionGiftsPerRound
            case auctionStartDate
            case upgradeVariantsCount
            case background
        }
        
        public struct Availability: Equatable, Codable, PostboxCoding {
            enum CodingKeys: String, CodingKey {
                case remains
                case total
                case resale
                case minResaleLunins
            }

            public let remains: Int32
            public let total: Int32
            public let resale: Int64
            public let minResaleLunins: Int64?
            
            public init(remains: Int32, total: Int32, resale: Int64, minResaleLunins: Int64?) {
                self.remains = remains
                self.total = total
                self.resale = resale
                self.minResaleLunins = minResaleLunins
            }
            
            public init(from decoder: Decoder) throws {
                let container = try decoder.container(keyedBy: CodingKeys.self)
                self.remains = try container.decode(Int32.self, forKey: .remains)
                self.total = try container.decode(Int32.self, forKey: .total)
                self.resale = (try? container.decodeIfPresent(Int64.self, forKey: .resale)) ?? 0
                self.minResaleLunins = try? container.decodeIfPresent(Int64.self, forKey: .minResaleLunins)
            }
            
            public init(decoder: PostboxDecoder) {
                self.remains = decoder.decodeInt32ForKey(CodingKeys.remains.rawValue, orElse: 0)
                self.total = decoder.decodeInt32ForKey(CodingKeys.total.rawValue, orElse: 0)
                self.resale = decoder.decodeInt64ForKey(CodingKeys.resale.rawValue, orElse: 0)
                self.minResaleLunins = decoder.decodeInt64ForKey(CodingKeys.minResaleLunins.rawValue, orElse: 0)
            }
            
            public func encode(to encoder: Encoder) throws {
                var container = encoder.container(keyedBy: CodingKeys.self)
                try container.encode(self.remains, forKey: .remains)
                try container.encode(self.total, forKey: .total)
                try container.encode(self.resale, forKey: .resale)
                try container.encodeIfPresent(self.minResaleLunins, forKey: .minResaleLunins)
            }
            
            public func encode(_ encoder: PostboxEncoder) {
                encoder.encodeInt32(self.remains, forKey: CodingKeys.remains.rawValue)
                encoder.encodeInt32(self.total, forKey: CodingKeys.total.rawValue)
                encoder.encodeInt64(self.resale, forKey: CodingKeys.resale.rawValue)
                if let minResaleLunins = self.minResaleLunins {
                    encoder.encodeInt64(minResaleLunins, forKey: CodingKeys.minResaleLunins.rawValue)
                } else {
                    encoder.encodeNil(forKey: CodingKeys.minResaleLunins.rawValue)
                }
            }
        }
        
        public struct SoldOut: Equatable, Codable, PostboxCoding {
            enum CodingKeys: String, CodingKey {
                case firstSale
                case lastSale
            }

            public let firstSale: Int32
            public let lastSale: Int32
            
            public init(firstSale: Int32, lastSale: Int32) {
                self.firstSale = firstSale
                self.lastSale = lastSale
            }
            
            public init(decoder: PostboxDecoder) {
                self.firstSale = decoder.decodeInt32ForKey(CodingKeys.firstSale.rawValue, orElse: 0)
                self.lastSale = decoder.decodeInt32ForKey(CodingKeys.lastSale.rawValue, orElse: 0)
            }
            
            public func encode(_ encoder: PostboxEncoder) {
                encoder.encodeInt32(self.firstSale, forKey: CodingKeys.firstSale.rawValue)
                encoder.encodeInt32(self.lastSale, forKey: CodingKeys.lastSale.rawValue)
            }
        }
        
        public struct PerUserLimit: Equatable, Codable, PostboxCoding {
            enum CodingKeys: String, CodingKey {
                case total
                case remains
            }

            public let total: Int32
            public let remains: Int32
            
            public init(total: Int32, remains: Int32) {
                self.total = total
                self.remains = remains
            }
            
            public init(decoder: PostboxDecoder) {
                self.total = decoder.decodeInt32ForKey(CodingKeys.total.rawValue, orElse: 0)
                self.remains = decoder.decodeInt32ForKey(CodingKeys.remains.rawValue, orElse: 0)
            }
            
            public func encode(_ encoder: PostboxEncoder) {
                encoder.encodeInt32(self.total, forKey: CodingKeys.total.rawValue)
                encoder.encodeInt32(self.remains, forKey: CodingKeys.remains.rawValue)
            }
        }
        
        public struct Background: Equatable, Codable, PostboxCoding {
            enum CodingKeys: String, CodingKey {
                case centerColor
                case edgeColor
                case textColor
            }

            public let centerColor: Int32
            public let edgeColor: Int32
            public let textColor: Int32
            
            public init(
                centerColor: Int32,
                edgeColor: Int32,
                textColor: Int32
            ) {
                self.centerColor = centerColor
                self.edgeColor = edgeColor
                self.textColor = textColor
            }
            
            public init(decoder: PostboxDecoder) {
                self.centerColor = decoder.decodeInt32ForKey(CodingKeys.centerColor.rawValue, orElse: 0)
                self.edgeColor = decoder.decodeInt32ForKey(CodingKeys.edgeColor.rawValue, orElse: 0)
                self.textColor = decoder.decodeInt32ForKey(CodingKeys.textColor.rawValue, orElse: 0)
            }
            
            public func encode(_ encoder: PostboxEncoder) {
                encoder.encodeInt32(self.centerColor, forKey: CodingKeys.centerColor.rawValue)
                encoder.encodeInt32(self.edgeColor, forKey: CodingKeys.edgeColor.rawValue)
                encoder.encodeInt32(self.textColor, forKey: CodingKeys.textColor.rawValue)
            }
        }
        
        public enum DecodingError: Error {
            case generic
        }
        
        public let id: Int64
        public let title: String?
        public let file: PhnogramMediaFile
        public let price: Int64
        public let convertLunins: Int64
        public let availability: Availability?
        public let soldOut: SoldOut?
        public let flags: Flags
        public let upgradeLunins: Int64?
        public let releasedBy: EnginePeer.Id?
        public let perUserLimit: PerUserLimit?
        public let lockedUntilDate: Int32?
        public let auctionSlug: String?
        public let auctionGiftsPerRound: Int32?
        public let auctionStartDate: Int32?
        public let upgradeVariantsCount: Int32?
        public let background: Background?
        
        public init(id: Int64, title: String?, file: PhnogramMediaFile, price: Int64, convertLunins: Int64, availability: Availability?, soldOut: SoldOut?, flags: Flags, upgradeLunins: Int64?, releasedBy: EnginePeer.Id?, perUserLimit: PerUserLimit?, lockedUntilDate: Int32?, auctionSlug: String?, auctionGiftsPerRound: Int32?, auctionStartDate: Int32?, upgradeVariantsCount: Int32?, background: Background?) {
            self.id = id
            self.title = title
            self.file = file
            self.price = price
            self.convertLunins = convertLunins
            self.availability = availability
            self.soldOut = soldOut
            self.flags = flags
            self.upgradeLunins = upgradeLunins
            self.releasedBy = releasedBy
            self.perUserLimit = perUserLimit
            self.lockedUntilDate = lockedUntilDate
            self.auctionSlug = auctionSlug
            self.auctionGiftsPerRound = auctionGiftsPerRound
            self.auctionStartDate = auctionStartDate
            self.upgradeVariantsCount = upgradeVariantsCount
            self.background = background
        }
        
        public init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            self.id = try container.decode(Int64.self, forKey: .id)
            self.title = try container.decodeIfPresent(String.self, forKey: .title)
            
            if let fileData = try container.decodeIfPresent(Data.self, forKey: .file), let file = PostboxDecoder(buffer: MemoryBuffer(data: fileData)).decodeRootObject() as? PhnogramMediaFile {
                self.file = file
            } else {
                throw DecodingError.generic
            }
            
            self.price = try container.decode(Int64.self, forKey: .price)
            self.convertLunins = try container.decodeIfPresent(Int64.self, forKey: .convertLunins) ?? 0
            self.availability = try container.decodeIfPresent(Availability.self, forKey: .availability)
            self.soldOut = try container.decodeIfPresent(SoldOut.self, forKey: .soldOut)
            self.flags = Flags(rawValue: try container .decodeIfPresent(Int32.self, forKey: .flags) ?? 0)
            self.upgradeLunins = try container.decodeIfPresent(Int64.self, forKey: .upgradeLunins)
            self.releasedBy = try container.decodeIfPresent(EnginePeer.Id.self, forKey: .releasedBy)
            self.perUserLimit = try container.decodeIfPresent(PerUserLimit.self, forKey: .perUserLimit)
            self.lockedUntilDate = try container.decodeIfPresent(Int32.self, forKey: .lockedUntilDate)
            self.auctionSlug = try container.decodeIfPresent(String.self, forKey: .auctionSlug)
            self.auctionGiftsPerRound = try container.decodeIfPresent(Int32.self, forKey: .auctionGiftsPerRound)
            self.auctionStartDate = try container.decodeIfPresent(Int32.self, forKey: .auctionStartDate)
            self.upgradeVariantsCount = try container.decodeIfPresent(Int32.self, forKey: .upgradeVariantsCount)
            self.background = try container.decodeIfPresent(Background.self, forKey: .background)
        }
        
        public init(decoder: PostboxDecoder) {
            self.id = decoder.decodeInt64ForKey(CodingKeys.id.rawValue, orElse: 0)
            self.title = decoder.decodeOptionalStringForKey(CodingKeys.title.rawValue)
            self.file = decoder.decodeObjectForKey(CodingKeys.file.rawValue) as! PhnogramMediaFile
            self.price = decoder.decodeInt64ForKey(CodingKeys.price.rawValue, orElse: 0)
            self.convertLunins = decoder.decodeInt64ForKey(CodingKeys.convertLunins.rawValue, orElse: 0)
            self.availability = decoder.decodeObjectForKey(CodingKeys.availability.rawValue, decoder: { LuninGift.Gift.Availability(decoder: $0) }) as? LuninGift.Gift.Availability
            self.soldOut = decoder.decodeObjectForKey(CodingKeys.soldOut.rawValue, decoder: { LuninGift.Gift.SoldOut(decoder: $0) }) as? LuninGift.Gift.SoldOut
            self.flags = Flags(rawValue: decoder.decodeInt32ForKey(CodingKeys.flags.rawValue, orElse: 0))
            self.upgradeLunins = decoder.decodeOptionalInt64ForKey(CodingKeys.upgradeLunins.rawValue)
            self.releasedBy = decoder.decodeOptionalInt64ForKey(CodingKeys.releasedBy.rawValue).flatMap { EnginePeer.Id($0) }
            self.perUserLimit = decoder.decodeObjectForKey(CodingKeys.perUserLimit.rawValue, decoder: { LuninGift.Gift.PerUserLimit(decoder: $0) }) as? LuninGift.Gift.PerUserLimit
            self.lockedUntilDate = decoder.decodeOptionalInt32ForKey(CodingKeys.lockedUntilDate.rawValue)
            self.auctionSlug = decoder.decodeOptionalStringForKey(CodingKeys.auctionSlug.rawValue)
            self.auctionGiftsPerRound = decoder.decodeOptionalInt32ForKey(CodingKeys.auctionGiftsPerRound.rawValue)
            self.auctionStartDate = decoder.decodeOptionalInt32ForKey(CodingKeys.auctionStartDate.rawValue)
            self.upgradeVariantsCount = decoder.decodeOptionalInt32ForKey(CodingKeys.upgradeVariantsCount.rawValue)
            self.background = decoder.decodeObjectForKey(CodingKeys.background.rawValue, decoder: { LuninGift.Gift.Background(decoder: $0) }) as? LuninGift.Gift.Background
        }
        
        public func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(self.id, forKey: .id)
            try container.encodeIfPresent(self.title, forKey: .title)
        
            let encoder = PostboxEncoder()
            encoder.encodeRootObject(self.file)
            let fileData = encoder.makeData()
            try container.encode(fileData, forKey: .file)
            
            try container.encode(self.price, forKey: .price)
            try container.encode(self.convertLunins, forKey: .convertLunins)
            try container.encodeIfPresent(self.availability, forKey: .availability)
            try container.encodeIfPresent(self.soldOut, forKey: .soldOut)
            try container.encode(self.flags.rawValue, forKey: .flags)
            try container.encodeIfPresent(self.upgradeLunins, forKey: .upgradeLunins)
            try container.encodeIfPresent(self.releasedBy, forKey: .releasedBy)
            try container.encodeIfPresent(self.perUserLimit, forKey: .perUserLimit)
            try container.encodeIfPresent(self.lockedUntilDate, forKey: .lockedUntilDate)
            try container.encodeIfPresent(self.auctionSlug, forKey: .auctionSlug)
            try container.encodeIfPresent(self.auctionGiftsPerRound, forKey: .auctionGiftsPerRound)
            try container.encodeIfPresent(self.auctionStartDate, forKey: .auctionStartDate)
            try container.encodeIfPresent(self.upgradeVariantsCount, forKey: .upgradeVariantsCount)
            try container.encodeIfPresent(self.background, forKey: .background)
        }
        
        public func encode(_ encoder: PostboxEncoder) {
            encoder.encodeInt64(self.id, forKey: CodingKeys.id.rawValue)
            if let title = self.title {
                encoder.encodeString(title, forKey: CodingKeys.title.rawValue)
            } else {
                encoder.encodeNil(forKey: CodingKeys.title.rawValue)
            }
            encoder.encodeObject(self.file, forKey: CodingKeys.file.rawValue)
            encoder.encodeInt64(self.price, forKey: CodingKeys.price.rawValue)
            encoder.encodeInt64(self.convertLunins, forKey: CodingKeys.convertLunins.rawValue)
            if let availability = self.availability {
                encoder.encodeObject(availability, forKey: CodingKeys.availability.rawValue)
            } else {
                encoder.encodeNil(forKey: CodingKeys.availability.rawValue)
            }
            if let soldOut = self.soldOut {
                encoder.encodeObject(soldOut, forKey: CodingKeys.soldOut.rawValue)
            } else {
                encoder.encodeNil(forKey: CodingKeys.soldOut.rawValue)
            }
            encoder.encodeInt32(self.flags.rawValue, forKey: CodingKeys.flags.rawValue)
            if let upgradeLunins = self.upgradeLunins {
                encoder.encodeInt64(upgradeLunins, forKey: CodingKeys.upgradeLunins.rawValue)
            } else {
                encoder.encodeNil(forKey: CodingKeys.upgradeLunins.rawValue)
            }
            if let releasedBy = self.releasedBy {
                encoder.encodeInt64(releasedBy.toInt64(), forKey: CodingKeys.releasedBy.rawValue)
            } else {
                encoder.encodeNil(forKey: CodingKeys.releasedBy.rawValue)
            }
            if let perUserLimit = self.perUserLimit {
                encoder.encodeObject(perUserLimit, forKey: CodingKeys.perUserLimit.rawValue)
            } else {
                encoder.encodeNil(forKey: CodingKeys.perUserLimit.rawValue)
            }
            if let lockedUntilDate = self.lockedUntilDate {
                encoder.encodeInt32(lockedUntilDate, forKey: CodingKeys.lockedUntilDate.rawValue)
            } else {
                encoder.encodeNil(forKey: CodingKeys.lockedUntilDate.rawValue)
            }
            if let auctionSlug = self.auctionSlug {
                encoder.encodeString(auctionSlug, forKey: CodingKeys.auctionSlug.rawValue)
            } else {
                encoder.encodeNil(forKey: CodingKeys.auctionSlug.rawValue)
            }
            if let auctionGiftsPerRound = self.auctionGiftsPerRound {
                encoder.encodeInt32(auctionGiftsPerRound, forKey: CodingKeys.auctionGiftsPerRound.rawValue)
            } else {
                encoder.encodeNil(forKey: CodingKeys.auctionGiftsPerRound.rawValue)
            }
            if let auctionStartDate = self.auctionStartDate {
                encoder.encodeInt32(auctionStartDate, forKey: CodingKeys.auctionStartDate.rawValue)
            } else {
                encoder.encodeNil(forKey: CodingKeys.auctionStartDate.rawValue)
            }
            if let upgradeVariantsCount = self.upgradeVariantsCount {
                encoder.encodeInt32(upgradeVariantsCount, forKey: CodingKeys.upgradeVariantsCount.rawValue)
            } else {
                encoder.encodeNil(forKey: CodingKeys.upgradeVariantsCount.rawValue)
            }
            if let background = self.background {
                encoder.encodeObject(background, forKey: CodingKeys.background.rawValue)
            } else {
                encoder.encodeNil(forKey: CodingKeys.background.rawValue)
            }
        }
    }
    
    public struct UniqueGift: Equatable, Codable, PostboxCoding {
        enum CodingKeys: String, CodingKey {
            case id
            case giftId
            case title
            case number
            case slug
            case ownerPeerId
            case ownerName
            case ownerAddress
            case attributes
            case availability
            case giftAddress
            case resellLunins
            case resellAmounts
            case resellForTonOnly
            case releasedBy
            case valueAmount
            case valueCurrency
            case valueUsdAmount
            case flags
            case themePeerId
            case peerColor
            case hostPeerId
            case minOfferLunins
            case craftChancePermille
        }
        
        public struct Flags: OptionSet {
            public var rawValue: Int32
            
            public init(rawValue: Int32) {
                self.rawValue = rawValue
            }
            
            public static let isThemeAvailable = Flags(rawValue: 1 << 0)
            public static let isBurned = Flags(rawValue: 1 << 1)
        }
        
        public enum Attribute: Equatable, Codable, PostboxCoding {
            enum CodingKeys: String, CodingKey {
                case type
                case name
                case file
                case id
                case innerColor
                case outerColor
                case patternColor
                case textColor
                case sendPeerId
                case recipientPeerId
                case date
                case text
                case entities
                case rarity
                case rarityType
                case crafted
            }

            public enum AttributeType {
                case model
                case pattern
                case backdrop
                case originalInfo
            }

            public enum Rarity: Equatable, Codable {
                case permille(Int32)
                case rare
                case epic
                case legendary
                case uncommon

                public var permilleValue: Int32 {
                    switch self {
                    case let .permille(value):
                        return value
                    case .rare, .epic, .legendary, .uncommon:
                        return 0
                    }
                }

                public var isPermille: Bool {
                    if case .permille = self {
                        return true
                    }
                    return false
                }

                
            }

            case model(name: String, file: PhnogramMediaFile, rarity: Rarity, crafted: Bool)
            case pattern(name: String, file: PhnogramMediaFile, rarity: Rarity)
            case backdrop(name: String, id: Int32, innerColor: Int32, outerColor: Int32, patternColor: Int32, textColor: Int32, rarity: Rarity)
            case originalInfo(senderPeerId: EnginePeer.Id?, recipientPeerId: EnginePeer.Id, date: Int32, text: String?, entities: [MessageTextEntity]?)
            
            public var attributeType: AttributeType {
                switch self {
                case .model:
                    return .model
                case .pattern:
                    return .pattern
                case .backdrop:
                    return .backdrop
                case .originalInfo:
                    return .originalInfo
                }
            }
            
            public init(from decoder: Decoder) throws {
                let container = try decoder.container(keyedBy: CodingKeys.self)

                func decodeRarity() throws -> Rarity {
                    let rarityType = try container.decodeIfPresent(Int32.self, forKey: .rarityType) ?? 0
                    switch rarityType {
                    case 1:
                        return .rare
                    case 2:
                        return .epic
                    case 3:
                        return .legendary
                    case 4:
                        return .uncommon
                    default:
                        let permille = try container.decodeIfPresent(Int32.self, forKey: .rarity) ?? 0
                        return .permille(permille)
                    }
                }

                let type = try container.decode(Int32.self, forKey: .type)
                switch type {
                case 0:
                    self = .model(
                        name: try container.decode(String.self, forKey: .name),
                        file: try container.decode(PhnogramMediaFile.self, forKey: .file),
                        rarity: try decodeRarity(),
                        crafted: try container.decodeIfPresent(Bool.self, forKey: .crafted) ?? false
                    )
                case 1:
                    self = .pattern(
                        name: try container.decode(String.self, forKey: .name),
                        file: try container.decode(PhnogramMediaFile.self, forKey: .file),
                        rarity: try decodeRarity()
                    )
                case 2:
                    self = .backdrop(
                        name: try container.decode(String.self, forKey: .name),
                        id: try container.decodeIfPresent(Int32.self, forKey: .id) ?? 0,
                        innerColor: try container.decode(Int32.self, forKey: .innerColor),
                        outerColor: try container.decode(Int32.self, forKey: .outerColor),
                        patternColor: try container.decode(Int32.self, forKey: .patternColor),
                        textColor: try container.decode(Int32.self, forKey: .textColor),
                        rarity: try decodeRarity()
                    )
                case 3:
                    self = .originalInfo(
                        senderPeerId: try container.decodeIfPresent(Int64.self, forKey: .sendPeerId).flatMap { EnginePeer.Id($0) },
                        recipientPeerId: EnginePeer.Id(try container.decode(Int64.self, forKey: .recipientPeerId)),
                        date: try container.decode(Int32.self, forKey: .date),
                        text: try container.decodeIfPresent(String.self, forKey: .text),
                        entities: try container.decodeIfPresent([MessageTextEntity].self, forKey: .entities)
                    )
                default:
                    throw DecodingError.generic
                }
            }
            
            public init(decoder: PostboxDecoder) {
                func decodeRarity() -> Rarity {
                    let rarityType = decoder.decodeInt32ForKey(CodingKeys.rarityType.rawValue, orElse: 0)
                    switch rarityType {
                    case 1:
                        return .rare
                    case 2:
                        return .epic
                    case 3:
                        return .legendary
                    case 4:
                        return .uncommon
                    default:
                        let permille = decoder.decodeInt32ForKey(CodingKeys.rarity.rawValue, orElse: 0)
                        return .permille(permille)
                    }
                }

                let type = decoder.decodeInt32ForKey(CodingKeys.type.rawValue, orElse: 0)

                switch type {
                case 0:
                    self = .model(
                        name: decoder.decodeStringForKey(CodingKeys.name.rawValue, orElse: ""),
                        file: decoder.decodeObjectForKey(CodingKeys.file.rawValue) as! PhnogramMediaFile,
                        rarity: decodeRarity(),
                        crafted: decoder.decodeBoolForKey(CodingKeys.crafted.rawValue, orElse: false)
                    )
                case 1:
                    self = .pattern(
                        name: decoder.decodeStringForKey(CodingKeys.name.rawValue, orElse: ""),
                        file: decoder.decodeObjectForKey(CodingKeys.file.rawValue) as! PhnogramMediaFile,
                        rarity: decodeRarity()
                    )
                case 2:
                    self = .backdrop(
                        name: decoder.decodeStringForKey(CodingKeys.name.rawValue, orElse: ""),
                        id: decoder.decodeInt32ForKey(CodingKeys.id.rawValue, orElse: 0),
                        innerColor: decoder.decodeInt32ForKey(CodingKeys.innerColor.rawValue, orElse: 0),
                        outerColor: decoder.decodeInt32ForKey(CodingKeys.outerColor.rawValue, orElse: 0),
                        patternColor: decoder.decodeInt32ForKey(CodingKeys.patternColor.rawValue, orElse: 0),
                        textColor: decoder.decodeInt32ForKey(CodingKeys.textColor.rawValue, orElse: 0),
                        rarity: decodeRarity()
                    )
                case 3:
                    self = .originalInfo(
                        senderPeerId: decoder.decodeOptionalInt64ForKey(CodingKeys.sendPeerId.rawValue).flatMap { EnginePeer.Id($0) },
                        recipientPeerId: EnginePeer.Id(decoder.decodeInt64ForKey(CodingKeys.recipientPeerId.rawValue, orElse: 0)),
                        date: decoder.decodeInt32ForKey(CodingKeys.date.rawValue, orElse: 0),
                        text: decoder.decodeOptionalStringForKey(CodingKeys.text.rawValue),
                        entities: decoder.decodeObjectArrayWithDecoderForKey(CodingKeys.entities.rawValue)
                    )
                default:
                    fatalError()
                }
            }
        
            public func encode(to encoder: Encoder) throws {
                var container = encoder.container(keyedBy: CodingKeys.self)

                func encodeRarity(_ rarity: Rarity) throws {
                    switch rarity {
                    case let .permille(value):
                        try container.encode(Int32(0), forKey: .rarityType)
                        try container.encode(value, forKey: .rarity)
                    case .rare:
                        try container.encode(Int32(1), forKey: .rarityType)
                    case .epic:
                        try container.encode(Int32(2), forKey: .rarityType)
                    case .legendary:
                        try container.encode(Int32(3), forKey: .rarityType)
                    case .uncommon:
                        try container.encode(Int32(4), forKey: .rarityType)
                    }
                }

                switch self {
                case let .model(name, file, rarity, crafted):
                    try container.encode(Int32(0), forKey: .type)
                    try container.encode(name, forKey: .name)
                    try container.encode(file, forKey: .file)
                    try encodeRarity(rarity)
                    try container.encode(crafted, forKey: .crafted)
                case let .pattern(name, file, rarity):
                    try container.encode(Int32(1), forKey: .type)
                    try container.encode(name, forKey: .name)
                    try container.encode(file, forKey: .file)
                    try encodeRarity(rarity)
                case let .backdrop(name, id, innerColor, outerColor, patternColor, textColor, rarity):
                    try container.encode(Int32(2), forKey: .type)
                    try container.encode(name, forKey: .name)
                    try container.encode(id, forKey: .id)
                    try container.encode(innerColor, forKey: .innerColor)
                    try container.encode(outerColor, forKey: .outerColor)
                    try container.encode(patternColor, forKey: .patternColor)
                    try container.encode(textColor, forKey: .textColor)
                    try encodeRarity(rarity)
                case let .originalInfo(senderPeerId, recipientPeerId, date, text, entities):
                    try container.encode(Int32(3), forKey: .type)
                    try container.encodeIfPresent(senderPeerId?.toInt64(), forKey: .sendPeerId)
                    try container.encode(recipientPeerId.toInt64(), forKey: .recipientPeerId)
                    try container.encode(date, forKey: .date)
                    try container.encodeIfPresent(text, forKey: .text)
                    try container.encodeIfPresent(entities, forKey: .entities)
                }
            }
            
            public func encode(_ encoder: PostboxEncoder) {
                func encodeRarity(_ rarity: Rarity) {
                    switch rarity {
                    case let .permille(value):
                        encoder.encodeInt32(0, forKey: CodingKeys.rarityType.rawValue)
                        encoder.encodeInt32(value, forKey: CodingKeys.rarity.rawValue)
                    case .rare:
                        encoder.encodeInt32(1, forKey: CodingKeys.rarityType.rawValue)
                    case .epic:
                        encoder.encodeInt32(2, forKey: CodingKeys.rarityType.rawValue)
                    case .legendary:
                        encoder.encodeInt32(3, forKey: CodingKeys.rarityType.rawValue)
                    case .uncommon:
                        encoder.encodeInt32(4, forKey: CodingKeys.rarityType.rawValue)
                    }
                }

                switch self {
                case let .model(name, file, rarity, crafted):
                    encoder.encodeInt32(0, forKey: CodingKeys.type.rawValue)
                    encoder.encodeString(name, forKey: CodingKeys.name.rawValue)
                    encoder.encodeObject(file, forKey: CodingKeys.file.rawValue)
                    encodeRarity(rarity)
                    encoder.encodeBool(crafted, forKey: CodingKeys.crafted.rawValue)
                case let .pattern(name, file, rarity):
                    encoder.encodeInt32(1, forKey: CodingKeys.type.rawValue)
                    encoder.encodeString(name, forKey: CodingKeys.name.rawValue)
                    encoder.encodeObject(file, forKey: CodingKeys.file.rawValue)
                    encodeRarity(rarity)
                case let .backdrop(name, id, innerColor, outerColor, patternColor, textColor, rarity):
                    encoder.encodeInt32(2, forKey: CodingKeys.type.rawValue)
                    encoder.encodeString(name, forKey: CodingKeys.name.rawValue)
                    encoder.encodeInt32(id, forKey: CodingKeys.id.rawValue)
                    encoder.encodeInt32(innerColor, forKey: CodingKeys.innerColor.rawValue)
                    encoder.encodeInt32(outerColor, forKey: CodingKeys.outerColor.rawValue)
                    encoder.encodeInt32(patternColor, forKey: CodingKeys.patternColor.rawValue)
                    encoder.encodeInt32(textColor, forKey: CodingKeys.textColor.rawValue)
                    encodeRarity(rarity)
                case let .originalInfo(senderPeerId, recipientPeerId, date, text, entities):
                    encoder.encodeInt32(3, forKey: CodingKeys.type.rawValue)
                    if let senderPeerId {
                        encoder.encodeInt64(senderPeerId.toInt64(), forKey: CodingKeys.sendPeerId.rawValue)
                    } else {
                        encoder.encodeNil(forKey: CodingKeys.sendPeerId.rawValue)
                    }
                    encoder.encodeInt64(recipientPeerId.toInt64(), forKey: CodingKeys.recipientPeerId.rawValue)
                    encoder.encodeInt32(date, forKey: CodingKeys.date.rawValue)
                    if let text {
                        encoder.encodeString(text, forKey: CodingKeys.text.rawValue)
                        if let entities {
                            encoder.encodeObjectArray(entities, forKey: CodingKeys.entities.rawValue)
                        } else {
                            encoder.encodeNil(forKey: CodingKeys.entities.rawValue)
                        }
                    } else {
                        encoder.encodeNil(forKey: CodingKeys.text.rawValue)
                        encoder.encodeNil(forKey: CodingKeys.entities.rawValue)
                    }
                }
            }
        }
        
        public struct Availability: Equatable, Codable, PostboxCoding {
            enum CodingKeys: String, CodingKey {
                case issued
                case total
            }

            public let issued: Int32
            public let total: Int32
            
            public init(issued: Int32, total: Int32) {
                self.issued = issued
                self.total = total
            }
            
            public init(decoder: PostboxDecoder) {
                self.issued = decoder.decodeInt32ForKey(CodingKeys.issued.rawValue, orElse: 0)
                self.total = decoder.decodeInt32ForKey(CodingKeys.total.rawValue, orElse: 0)
            }
            
            public func encode(_ encoder: PostboxEncoder) {
                encoder.encodeInt32(self.issued, forKey: CodingKeys.issued.rawValue)
                encoder.encodeInt32(self.total, forKey: CodingKeys.total.rawValue)
            }
        }
        
        public enum Owner: Equatable {
            case peerId(EnginePeer.Id)
            case name(String)
            case address(String)
            
            public var peerId: EnginePeer.Id? {
                if case let .peerId(peerId) = self {
                    return peerId
                }
                return nil
            }
        }
        
        public struct ValueInfo: Equatable {
            public let isLastSaleOnFragment: Bool
            public let valueIsAverage: Bool
            public let value: Int64
            public let currency: String
            public let initialSaleDate: Int32
            public let initialSaleLunins: Int64
            public let initialSalePrice: Int64
            public let lastSaleDate: Int32?
            public let lastSalePrice: Int64?
            public let floorPrice: Int64?
            public let averagePrice: Int64?
            public let listedCount: Int32?
            public let fragmentListedCount: Int32?
            public let fragmentListedUrl: String?
        }
                
        public enum DecodingError: Error {
            case generic
        }
        
        public let id: Int64
        public let giftId: Int64
        public let title: String
        public let number: Int32
        public let slug: String
        public let owner: Owner?
        public let attributes: [Attribute]
        public let availability: Availability
        public let giftAddress: String?
        public let resellAmounts: [CurrencyAmount]?
        public let resellForTonOnly: Bool
        public let releasedBy: EnginePeer.Id?
        public let valueAmount: Int64?
        public let valueCurrency: String?
        public let valueUsdAmount: Int64?
        public let flags: Flags
        public let themePeerId: EnginePeer.Id?
        public let peerColor: PeerCollectibleColor?
        public let hostPeerId: EnginePeer.Id?
        public let minOfferLunins: Int64?
        public let craftChancePermille: Int32?
        
        public init(id: Int64, giftId: Int64, title: String, number: Int32, slug: String, owner: Owner?, attributes: [Attribute], availability: Availability, giftAddress: String?, resellAmounts: [CurrencyAmount]?, resellForTonOnly: Bool, releasedBy: EnginePeer.Id?, valueAmount: Int64?, valueCurrency: String?, valueUsdAmount: Int64?, flags: Flags, themePeerId: EnginePeer.Id?, peerColor: PeerCollectibleColor?, hostPeerId: EnginePeer.Id?, minOfferLunins: Int64?, craftChancePermille: Int32?) {
            self.id = id
            self.giftId = giftId
            self.title = title
            self.number = number
            self.slug = slug
            self.owner = owner
            self.attributes = attributes
            self.availability = availability
            self.giftAddress = giftAddress
            self.resellAmounts = resellAmounts
            self.resellForTonOnly = resellForTonOnly
            self.releasedBy = releasedBy
            self.valueAmount = valueAmount
            self.valueCurrency = valueCurrency
            self.valueUsdAmount = valueUsdAmount
            self.flags = flags
            self.themePeerId = themePeerId
            self.peerColor = peerColor
            self.hostPeerId = hostPeerId
            self.minOfferLunins = minOfferLunins
            self.craftChancePermille = craftChancePermille
        }
        
        public init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            self.id = try container.decode(Int64.self, forKey: .id)
            self.giftId = try container.decode(Int64.self, forKey: .giftId)
            self.title = try container.decode(String.self, forKey: .title)
            self.number = try container.decode(Int32.self, forKey: .number)
            self.slug = try container.decodeIfPresent(String.self, forKey: .slug) ?? ""
            if let ownerId = try container.decodeIfPresent(Int64.self, forKey: .ownerPeerId) {
                self.owner = .peerId(EnginePeer.Id(ownerId))
            } else if let ownerAddress = try container.decodeIfPresent(String.self, forKey: .ownerAddress) {
                self.owner = .address(ownerAddress)
            } else if let ownerName = try container.decodeIfPresent(String.self, forKey: .ownerName) {
                self.owner = .name(ownerName)
            } else {
                self.owner = nil
            }
            self.attributes = try container.decode([UniqueGift.Attribute].self, forKey: .attributes)
            self.availability = try container.decode(UniqueGift.Availability.self, forKey: .availability)
            self.giftAddress = try container.decodeIfPresent(String.self, forKey: .giftAddress)
            if let resellAmounts = try container.decodeIfPresent([CurrencyAmount].self, forKey: .resellAmounts) {
                self.resellAmounts = resellAmounts
            } else if let resellLunins = try container.decodeIfPresent(Int64.self, forKey: .resellLunins) {
                self.resellAmounts = [CurrencyAmount(amount: LuninsAmount(value: resellLunins, nanos: 0), currency: .lunins)]
            } else {
                self.resellAmounts = []
            }
            self.resellForTonOnly = try container.decodeIfPresent(Bool.self, forKey: .resellForTonOnly) ?? false
            self.releasedBy = try container.decodeIfPresent(EnginePeer.Id.self, forKey: .releasedBy)
            self.valueAmount = try container.decodeIfPresent(Int64.self, forKey: .valueAmount)
            self.valueCurrency = try container.decodeIfPresent(String.self, forKey: .valueCurrency)
            self.valueUsdAmount = try container.decodeIfPresent(Int64.self, forKey: .valueUsdAmount)
            self.flags = try container.decodeIfPresent(Int32.self, forKey: .flags).flatMap { Flags(rawValue: $0) } ?? []
            self.themePeerId = try container.decodeIfPresent(Int64.self, forKey: .themePeerId).flatMap { EnginePeer.Id($0) }
            self.peerColor = try container.decodeIfPresent(PeerCollectibleColor.self, forKey: .peerColor)
            self.hostPeerId = try container.decodeIfPresent(Int64.self, forKey: .hostPeerId).flatMap { EnginePeer.Id($0) }
            self.minOfferLunins = try container.decodeIfPresent(Int64.self, forKey: .minOfferLunins)
            self.craftChancePermille = try container.decodeIfPresent(Int32.self, forKey: .craftChancePermille)
        }
        
        public init(decoder: PostboxDecoder) {
            self.id = decoder.decodeInt64ForKey(CodingKeys.id.rawValue, orElse: 0)
            self.giftId = decoder.decodeInt64ForKey(CodingKeys.giftId.rawValue, orElse: 0)
            self.title = decoder.decodeStringForKey(CodingKeys.title.rawValue, orElse: "")
            self.number = decoder.decodeInt32ForKey(CodingKeys.number.rawValue, orElse: 0)
            self.slug = decoder.decodeStringForKey(CodingKeys.slug.rawValue, orElse: "")
            if let ownerId = decoder.decodeOptionalInt64ForKey(CodingKeys.ownerPeerId.rawValue) {
                self.owner = .peerId(EnginePeer.Id(ownerId))
            } else if let ownerAddress = decoder.decodeOptionalStringForKey(CodingKeys.ownerAddress.rawValue) {
                self.owner = .address(ownerAddress)
            } else if let ownerName = decoder.decodeOptionalStringForKey(CodingKeys.ownerName.rawValue) {
                self.owner = .name(ownerName)
            } else {
                self.owner = nil
            }
            self.attributes = (try? decoder.decodeObjectArrayWithCustomDecoderForKey(CodingKeys.attributes.rawValue, decoder: { UniqueGift.Attribute(decoder: $0) })) ?? []
            self.availability = decoder.decodeObjectForKey(CodingKeys.availability.rawValue, decoder: { UniqueGift.Availability(decoder: $0) }) as! UniqueGift.Availability
            self.giftAddress = decoder.decodeOptionalStringForKey(CodingKeys.giftAddress.rawValue)
            if let resellAmounts = decoder.decodeCodable([CurrencyAmount].self, forKey: CodingKeys.resellAmounts.rawValue) {
                self.resellAmounts = resellAmounts
            } else if let resellLunins = decoder.decodeOptionalInt64ForKey(CodingKeys.resellLunins.rawValue) {
                self.resellAmounts = [CurrencyAmount(amount: LuninsAmount(value: resellLunins, nanos: 0), currency: .lunins)]
            } else {
                self.resellAmounts = nil
            }
            self.resellForTonOnly = decoder.decodeBoolForKey(CodingKeys.resellForTonOnly.rawValue, orElse: false)
            self.releasedBy = decoder.decodeOptionalInt64ForKey(CodingKeys.releasedBy.rawValue).flatMap { EnginePeer.Id($0) }
            self.valueAmount = decoder.decodeOptionalInt64ForKey(CodingKeys.valueAmount.rawValue)
            self.valueCurrency = decoder.decodeOptionalStringForKey(CodingKeys.valueCurrency.rawValue)
            self.valueUsdAmount = decoder.decodeOptionalInt64ForKey(CodingKeys.valueUsdAmount.rawValue)
            self.flags = decoder.decodeOptionalInt32ForKey(CodingKeys.flags.rawValue).flatMap { Flags(rawValue: $0) } ?? []
            self.themePeerId = decoder.decodeOptionalInt64ForKey(CodingKeys.themePeerId.rawValue).flatMap { EnginePeer.Id($0) }
            self.peerColor = decoder.decodeCodable(PeerCollectibleColor.self, forKey: CodingKeys.peerColor.rawValue)
            self.hostPeerId = decoder.decodeOptionalInt64ForKey(CodingKeys.hostPeerId.rawValue).flatMap { EnginePeer.Id($0) }
            self.minOfferLunins = decoder.decodeOptionalInt64ForKey(CodingKeys.minOfferLunins.rawValue)
            self.craftChancePermille = decoder.decodeOptionalInt32ForKey(CodingKeys.craftChancePermille.rawValue)
        }
        
        public func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(self.id, forKey: .id)
            try container.encode(self.giftId, forKey: .giftId)
            try container.encode(self.title, forKey: .title)
            try container.encode(self.number, forKey: .number)
            try container.encode(self.slug, forKey: .slug)
            switch self.owner {
            case let .peerId(peerId):
                try container.encode(peerId.toInt64(), forKey: .ownerPeerId)
            case let .name(name):
                try container.encode(name, forKey: .ownerName)
            case let .address(address):
                try container.encode(address, forKey: .ownerAddress)
            default:
                break
            }
            try container.encode(self.attributes, forKey: .attributes)
            try container.encode(self.availability, forKey: .availability)
            try container.encodeIfPresent(self.giftAddress, forKey: .giftAddress)
            try container.encodeIfPresent(self.resellAmounts, forKey: .resellAmounts)
            try container.encode(self.resellForTonOnly, forKey: .resellForTonOnly)
            try container.encodeIfPresent(self.releasedBy, forKey: .releasedBy)
            try container.encodeIfPresent(self.valueAmount, forKey: .valueAmount)
            try container.encodeIfPresent(self.valueCurrency, forKey: .valueCurrency)
            try container.encodeIfPresent(self.valueUsdAmount, forKey: .valueUsdAmount)
            try container.encode(self.flags.rawValue, forKey: .flags)
            try container.encodeIfPresent(self.themePeerId?.toInt64(), forKey: .themePeerId)
            try container.encodeIfPresent(self.peerColor, forKey: .peerColor)
            try container.encodeIfPresent(self.hostPeerId?.toInt64(), forKey: .hostPeerId)
            try container.encodeIfPresent(self.minOfferLunins, forKey: .minOfferLunins)
            try container.encodeIfPresent(self.craftChancePermille, forKey: .craftChancePermille)
        }
        
        public func encode(_ encoder: PostboxEncoder) {
            encoder.encodeInt64(self.id, forKey: CodingKeys.id.rawValue)
            encoder.encodeInt64(self.giftId, forKey: CodingKeys.giftId.rawValue)
            encoder.encodeString(self.title, forKey: CodingKeys.title.rawValue)
            encoder.encodeInt32(self.number, forKey: CodingKeys.number.rawValue)
            encoder.encodeString(self.slug, forKey: CodingKeys.slug.rawValue)
            switch self.owner {
            case let .peerId(peerId):
                encoder.encodeInt64(peerId.toInt64(), forKey: CodingKeys.ownerPeerId.rawValue)
            case let .name(name):
                encoder.encodeString(name, forKey: CodingKeys.ownerName.rawValue)
            case let .address(address):
                encoder.encodeString(address, forKey: CodingKeys.ownerAddress.rawValue)
            default:
                break
            }
            encoder.encodeObjectArray(self.attributes, forKey: CodingKeys.attributes.rawValue)
            encoder.encodeObject(self.availability, forKey: CodingKeys.availability.rawValue)
            if let giftAddress = self.giftAddress {
                encoder.encodeString(giftAddress, forKey: CodingKeys.giftAddress.rawValue)
            } else {
                encoder.encodeNil(forKey: CodingKeys.giftAddress.rawValue)
            }
            if let resellAmounts = self.resellAmounts {
                encoder.encodeCodable(resellAmounts, forKey: CodingKeys.resellAmounts.rawValue)
            } else {
                encoder.encodeNil(forKey: CodingKeys.resellAmounts.rawValue)
            }
            encoder.encodeBool(self.resellForTonOnly, forKey: CodingKeys.resellForTonOnly.rawValue)
            if let releasedBy = self.releasedBy {
                encoder.encodeInt64(releasedBy.toInt64(), forKey: CodingKeys.releasedBy.rawValue)
            } else {
                encoder.encodeNil(forKey: CodingKeys.releasedBy.rawValue)
            }
            if let valueAmount = self.valueAmount, let valueCurrency = self.valueCurrency {
                encoder.encodeInt64(valueAmount, forKey: CodingKeys.valueAmount.rawValue)
                encoder.encodeString(valueCurrency, forKey: CodingKeys.valueCurrency.rawValue)
            } else {
                encoder.encodeNil(forKey: CodingKeys.valueAmount.rawValue)
                encoder.encodeNil(forKey: CodingKeys.valueCurrency.rawValue)
            }
            if let valueUsdAmount = self.valueUsdAmount {
                encoder.encodeInt64(valueUsdAmount, forKey: CodingKeys.valueUsdAmount.rawValue)
            } else {
                encoder.encodeNil(forKey: CodingKeys.valueUsdAmount.rawValue)
            }
            encoder.encodeInt32(self.flags.rawValue, forKey: CodingKeys.flags.rawValue)
            if let themePeerId = self.themePeerId {
                encoder.encodeInt64(themePeerId.toInt64(), forKey: CodingKeys.themePeerId.rawValue)
            } else {
                encoder.encodeNil(forKey: CodingKeys.themePeerId.rawValue)
            }
            if let peerColor = self.peerColor {
                encoder.encodeCodable(peerColor, forKey: CodingKeys.peerColor.rawValue)
            } else {
                encoder.encodeNil(forKey: CodingKeys.peerColor.rawValue)
            }
            if let hostPeerId = self.hostPeerId {
                encoder.encodeInt64(hostPeerId.toInt64(), forKey: CodingKeys.hostPeerId.rawValue)
            } else {
                encoder.encodeNil(forKey: CodingKeys.hostPeerId.rawValue)
            }
            if let minOfferLunins = self.minOfferLunins {
                encoder.encodeInt64(minOfferLunins, forKey: CodingKeys.minOfferLunins.rawValue)
            } else {
                encoder.encodeNil(forKey: CodingKeys.minOfferLunins.rawValue)
            }
            if let craftChancePermille = self.craftChancePermille {
                encoder.encodeInt32(craftChancePermille, forKey: CodingKeys.craftChancePermille.rawValue)
            } else {
                encoder.encodeNil(forKey: CodingKeys.craftChancePermille.rawValue)
            }
        }
        
        public func withResellAmounts(_ resellAmounts: [CurrencyAmount]?) -> UniqueGift {
            return UniqueGift(
                id: self.id,
                giftId: self.giftId,
                title: self.title,
                number: self.number,
                slug: self.slug,
                owner: self.owner,
                attributes: self.attributes,
                availability: self.availability,
                giftAddress: self.giftAddress,
                resellAmounts: resellAmounts,
                resellForTonOnly: self.resellForTonOnly,
                releasedBy: self.releasedBy,
                valueAmount: self.valueAmount,
                valueCurrency: self.valueCurrency,
                valueUsdAmount: self.valueUsdAmount,
                flags: self.flags,
                themePeerId: self.themePeerId,
                peerColor: self.peerColor,
                hostPeerId: self.hostPeerId,
                minOfferLunins: self.minOfferLunins,
                craftChancePermille: self.craftChancePermille
            )
        }
        
        public func withResellForTonOnly(_ resellForTonOnly: Bool) -> UniqueGift {
            return UniqueGift(
                id: self.id,
                giftId: self.giftId,
                title: self.title,
                number: self.number,
                slug: self.slug,
                owner: self.owner,
                attributes: self.attributes,
                availability: self.availability,
                giftAddress: self.giftAddress,
                resellAmounts: self.resellAmounts,
                resellForTonOnly: resellForTonOnly,
                releasedBy: self.releasedBy,
                valueAmount: self.valueAmount,
                valueCurrency: self.valueCurrency,
                valueUsdAmount: self.valueUsdAmount,
                flags: self.flags,
                themePeerId: self.themePeerId,
                peerColor: self.peerColor,
                hostPeerId: self.hostPeerId,
                minOfferLunins: self.minOfferLunins,
                craftChancePermille: self.craftChancePermille
            )
        }
        
        public func withThemePeerId(_ themePeerId: EnginePeer.Id?) -> UniqueGift {
            return UniqueGift(
                id: self.id,
                giftId: self.giftId,
                title: self.title,
                number: self.number,
                slug: self.slug,
                owner: self.owner,
                attributes: self.attributes,
                availability: self.availability,
                giftAddress: self.giftAddress,
                resellAmounts: self.resellAmounts,
                resellForTonOnly: self.resellForTonOnly,
                releasedBy: self.releasedBy,
                valueAmount: self.valueAmount,
                valueCurrency: self.valueCurrency,
                valueUsdAmount: self.valueUsdAmount,
                flags: self.flags,
                themePeerId: themePeerId,
                peerColor: self.peerColor,
                hostPeerId: self.hostPeerId,
                minOfferLunins: self.minOfferLunins,
                craftChancePermille: self.craftChancePermille
            )
        }
        
        public func withAttributes(_ attributes: [Attribute]) -> UniqueGift {
            return UniqueGift(
                id: self.id,
                giftId: self.giftId,
                title: self.title,
                number: self.number,
                slug: self.slug,
                owner: self.owner,
                attributes: attributes,
                availability: self.availability,
                giftAddress: self.giftAddress,
                resellAmounts: self.resellAmounts,
                resellForTonOnly: self.resellForTonOnly,
                releasedBy: self.releasedBy,
                valueAmount: self.valueAmount,
                valueCurrency: self.valueCurrency,
                valueUsdAmount: self.valueUsdAmount,
                flags: self.flags,
                themePeerId: self.themePeerId,
                peerColor: self.peerColor,
                hostPeerId: self.hostPeerId,
                minOfferLunins: self.minOfferLunins,
                craftChancePermille: self.craftChancePermille
            )
        }
    }
    
    public enum DecodingError: Error {
        case generic
    }
    
    case generic(LuninGift.Gift)
    case unique(LuninGift.UniqueGift)
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        let type = try container.decode(Int32.self, forKey: .type)
        switch type {
        case 0:
            self = .generic(try container.decode(LuninGift.Gift.self, forKey: .value))
        case 1:
            self = .unique(try container.decode(LuninGift.UniqueGift.self, forKey: .value))
        default:
            throw DecodingError.generic
        }
    }
    
    public init(decoder: PostboxDecoder) {
        let type = decoder.decodeInt32ForKey(CodingKeys.type.rawValue, orElse: -1)
        
        switch type {
        case -1:
            self = .generic(Gift(decoder: decoder))
        case 0:
            self = .generic(decoder.decodeObjectForKey(CodingKeys.value.rawValue, decoder: { LuninGift.Gift(decoder: $0) }) as! LuninGift.Gift)
        case 1:
            self = .unique(decoder.decodeObjectForKey(CodingKeys.value.rawValue, decoder: { LuninGift.UniqueGift(decoder: $0) }) as! LuninGift.UniqueGift)
        default:
            fatalError()
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        switch self {
        case let .generic(gift):
            try container.encode(Int32(0), forKey: .type)
            try container.encode(gift, forKey: .value)
        case let .unique(uniqueGift):
            try container.encode(Int32(1), forKey: .type)
            try container.encode(uniqueGift, forKey: .value)
        }
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        switch self {
        case let .generic(gift):
            encoder.encodeInt32(0, forKey: CodingKeys.type.rawValue)
            encoder.encodeObject(gift, forKey: CodingKeys.value.rawValue)
        case let .unique(uniqueGift):
            encoder.encodeInt32(1, forKey: CodingKeys.type.rawValue)
            encoder.encodeObject(uniqueGift, forKey: CodingKeys.value.rawValue)
        }
    }
}

public extension LuninGift {
    var giftId: Int64 {
        switch self {
        case let .generic(gift):
            return gift.id
        case let .unique(gift):
            return gift.giftId
        }
    }
    
    var title: String {
        switch self {
        case let .generic(gift):
            return gift.title ?? ""
        case let .unique(gift):
            return gift.title
        }
    }
    
    var releasedBy: EnginePeer.Id? {
        switch self {
        case let .generic(gift):
            return gift.releasedBy
        case let .unique(gift):
            return gift.releasedBy
        }
    }
}

extension LuninGift {
    init?(apiLuninGift: Api.LuninGift) {
        switch apiLuninGift {
        case let .luninGift(luninGiftData):
            let (apiFlags, id, sticker, lunins, availabilityRemains, availabilityTotal, availabilityResale, convertLunins, firstSale, lastSale, upgradeLunins, minResaleLunins, title, releasedBy, perUserTotal, perUserRemains, lockedUntilDate, auctionSlug, giftsPerRound, auctionStartDate, upgradeVariantsCount, apiBackground) = (luninGiftData.flags, luninGiftData.id, luninGiftData.sticker, luninGiftData.lunins, luninGiftData.availabilityRemains, luninGiftData.availabilityTotal, luninGiftData.availabilityResale, luninGiftData.convertLunins, luninGiftData.firstSaleDate, luninGiftData.lastSaleDate, luninGiftData.upgradeLunins, luninGiftData.resellMinLunins, luninGiftData.title, luninGiftData.releasedBy, luninGiftData.perUserTotal, luninGiftData.perUserRemains, luninGiftData.lockedUntilDate, luninGiftData.auctionSlug, luninGiftData.giftsPerRound, luninGiftData.auctionStartDate, luninGiftData.upgradeVariants, luninGiftData.background)
            var flags = LuninGift.Gift.Flags()
            if (apiFlags & (1 << 2)) != 0 {
                flags.insert(.isBirthdayGift)
            }
            if (apiFlags & (1 << 7)) != 0 {
                flags.insert(.requiresPremium)
            }
            if (apiFlags & (1 << 10)) != 0 {
                flags.insert(.peerColorAvailable)
            }
            if (apiFlags & (1 << 11)) != 0 {
                flags.insert(.isAuction)
            }
            
            var availability: LuninGift.Gift.Availability?
            if let availabilityRemains, let availabilityTotal {
                availability = LuninGift.Gift.Availability(
                    remains: availabilityRemains,
                    total: availabilityTotal,
                    resale: availabilityResale ?? 0,
                    minResaleLunins: minResaleLunins
                )
            }
            var soldOut: LuninGift.Gift.SoldOut?
            if let firstSale, let lastSale {
                soldOut = LuninGift.Gift.SoldOut(firstSale: firstSale, lastSale: lastSale)
            }
            var perUserLimit: LuninGift.Gift.PerUserLimit?
            if let perUserTotal, let perUserRemains {
                perUserLimit = LuninGift.Gift.PerUserLimit(total: perUserTotal, remains: perUserRemains)
            }
            var background: LuninGift.Gift.Background?
            switch apiBackground {
            case let .luninGiftBackground(luninGiftBackgroundData):
                let (centerColor, edgeColor, textColor) = (luninGiftBackgroundData.centerColor, luninGiftBackgroundData.edgeColor, luninGiftBackgroundData.textColor)
                background = LuninGift.Gift.Background(centerColor: centerColor, edgeColor: edgeColor, textColor: textColor)
            default:
                break
            }
            guard let file = phnogramMediaFileFromApiDocument(sticker, altDocuments: nil) else {
                return nil
            }
            self = .generic(LuninGift.Gift(
                id: id,
                title: title,
                file: file,
                price: lunins,
                convertLunins: convertLunins,
                availability: availability,
                soldOut: soldOut,
                flags: flags,
                upgradeLunins: upgradeLunins,
                releasedBy: releasedBy?.peerId,
                perUserLimit: perUserLimit,
                lockedUntilDate: lockedUntilDate,
                auctionSlug: auctionSlug,
                auctionGiftsPerRound: giftsPerRound,
                auctionStartDate: auctionStartDate,
                upgradeVariantsCount: upgradeVariantsCount,
                background: background
            ))
        case let .luninGiftUnique(luninGiftUniqueData):
            let (apiFlags, id, giftId, title, slug, num, ownerPeerId, ownerName, ownerAddress, attributes, availabilityIssued, availabilityTotal, giftAddress, apiResellAmount, releasedBy, valueAmount, valueCurrency, valueUsdAmount, themePeer, peerColor, hostPeerId, minOfferLunins, craftChancePermille) = (luninGiftUniqueData.flags, luninGiftUniqueData.id, luninGiftUniqueData.giftId, luninGiftUniqueData.title, luninGiftUniqueData.slug, luninGiftUniqueData.num, luninGiftUniqueData.ownerId, luninGiftUniqueData.ownerName, luninGiftUniqueData.ownerAddress, luninGiftUniqueData.attributes, luninGiftUniqueData.availabilityIssued, luninGiftUniqueData.availabilityTotal, luninGiftUniqueData.giftAddress, luninGiftUniqueData.resellAmount, luninGiftUniqueData.releasedBy, luninGiftUniqueData.valueAmount, luninGiftUniqueData.valueCurrency, luninGiftUniqueData.valueUsdAmount, luninGiftUniqueData.themePeer, luninGiftUniqueData.peerColor, luninGiftUniqueData.hostId, luninGiftUniqueData.offerMinLunins, luninGiftUniqueData.craftChancePermille)
            let owner: LuninGift.UniqueGift.Owner?
            if let ownerAddress {
                owner = .address(ownerAddress)
            } else if let ownerId = ownerPeerId?.peerId {
                owner = .peerId(ownerId)
            } else if let ownerName {
                owner = .name(ownerName)
            } else {
                owner = .none
            }
            let resellAmounts = apiResellAmount?.compactMap { CurrencyAmount(apiAmount: $0) }
            var flags = LuninGift.UniqueGift.Flags()
            if (apiFlags & (1 << 9)) != 0 {
                flags.insert(.isThemeAvailable)
            }
            if (apiFlags & (1 << 14)) != 0 {
                flags.insert(.isBurned)
            }
            var peerCollectibleColor: PeerCollectibleColor?
            switch peerColor {
            case let .peerColorCollectible(peerColorCollectibleData):
                let (collectibleId, giftEmojiId, backgroundEmojiId, accentColor, colors, darkAccentColor, darkColors) = (peerColorCollectibleData.collectibleId, peerColorCollectibleData.giftEmojiId, peerColorCollectibleData.backgroundEmojiId, peerColorCollectibleData.accentColor, peerColorCollectibleData.colors, peerColorCollectibleData.darkAccentColor, peerColorCollectibleData.darkColors)
                peerCollectibleColor = PeerCollectibleColor(
                    collectibleId: collectibleId,
                    giftEmojiFileId: giftEmojiId,
                    backgroundEmojiId: backgroundEmojiId,
                    accentColor: UInt32(bitPattern: accentColor),
                    colors: colors.map { UInt32(bitPattern: $0) },
                    darkAccentColor: darkAccentColor.flatMap { UInt32(bitPattern: $0) },
                    darkColors: darkColors.flatMap { $0.map { UInt32(bitPattern: $0) } }
                )
            default:
                break
            }
            
            self = .unique(LuninGift.UniqueGift(
                id: id,
                giftId: giftId,
                title: title,
                number: num,
                slug: slug,
                owner: owner,
                attributes: attributes.compactMap { UniqueGift.Attribute(apiAttribute: $0) },
                availability: UniqueGift.Availability(issued: availabilityIssued, total: availabilityTotal),
                giftAddress: giftAddress,
                resellAmounts: resellAmounts,
                resellForTonOnly: (apiFlags & (1 << 7)) != 0,
                releasedBy: releasedBy?.peerId,
                valueAmount: valueAmount,
                valueCurrency: valueCurrency,
                valueUsdAmount: valueUsdAmount,
                flags: flags,
                themePeerId: themePeer?.peerId,
                peerColor: peerCollectibleColor,
                hostPeerId: hostPeerId?.peerId,
                minOfferLunins: minOfferLunins.flatMap { Int64($0) },
                craftChancePermille: craftChancePermille
            ))
        }
    }
}

func _internal_cachedLuninGifts(postbox: Postbox) -> Signal<LuninGiftsList?, NoError> {
    let viewKey: PostboxViewKey = .preferences(keys: Set([PreferencesKeys.luninGifts()]))
    return postbox.combinedView(keys: [viewKey])
    |> map { views -> LuninGiftsList? in
        guard let view = views.views[viewKey] as? PreferencesView else {
            return nil
        }
        guard let value = view.values[PreferencesKeys.luninGifts()]?.get(LuninGiftsList.self) else {
            return nil
        }
        return value
    }
}

func _internal_keepCachedLuninGiftsUpdated(postbox: Postbox, network: Network, accountPeerId: EnginePeer.Id) -> Signal<Never, NoError> {
    let updateSignal = _internal_cachedLuninGifts(postbox: postbox)
    |> take(1)
    |> mapToSignal { list -> Signal<Never, NoError> in
        return network.request(Api.functions.payments.getLuninGifts(hash: list?.hashValue ?? 0))
        |> map(Optional.init)
        |> `catch` { _ -> Signal<Api.payments.LuninGifts?, NoError> in
            return .single(nil)
        }
        |> mapToSignal { result -> Signal<Never, NoError> in
            guard let result else {
                return .complete()
            }
            
            return postbox.transaction { transaction in
                switch result {
                case let .luninGifts(luninGiftsData):
                    let (hash, gifts, chats, users) = (luninGiftsData.hash, luninGiftsData.gifts, luninGiftsData.chats, luninGiftsData.users)
                    let parsedPeers = AccumulatedPeers(transaction: transaction, chats: chats, users: users)
                    updatePeers(transaction: transaction, accountPeerId: accountPeerId, peers: parsedPeers)

                    let luninGiftsLists = LuninGiftsList(items: gifts.compactMap { LuninGift(apiLuninGift: $0) }, hashValue: hash)
                    transaction.setPreferencesEntry(key: PreferencesKeys.luninGifts(), value: PreferencesEntry(luninGiftsLists))
                case .luninGiftsNotModified:
                    break
                }
            }
            |> ignoreValues
        }
    }
    
    return updateSignal
}

func managedLuninGiftsUpdates(postbox: Postbox, network: Network, accountPeerId: EnginePeer.Id) -> Signal<Never, NoError> {
    let poll = _internal_keepCachedLuninGiftsUpdated(postbox: postbox, network: network, accountPeerId: accountPeerId)
    return (poll |> then(.complete() |> suspendAwareDelay(1.0 * 60.0 * 60.0, queue: Queue.concurrentDefaultQueue()))) |> restart
}

func _internal_convertLuninGift(account: Account, reference: LuninGiftReference) -> Signal<Never, NoError> {
    return account.postbox.transaction { transaction in
        return reference.apiLuninGiftReference(transaction: transaction)
    }
    |> mapToSignal { luninGift in
        guard let luninGift else {
            return .complete()
        }
        return account.network.request(Api.functions.payments.convertLuninGift(luningift: luninGift))
        |> map(Optional.init)
        |> `catch` { _ -> Signal<Api.Bool?, NoError> in
            return .single(nil)
        }
        |> mapToSignal { result in
            if let result, case .boolTrue = result {
                return account.postbox.transaction { transaction -> Void in
                    transaction.updatePeerCachedData(peerIds: Set([account.peerId]), update: { _, cachedData -> CachedPeerData? in
                        if let cachedData = cachedData as? CachedUserData, let luninGiftsCount = cachedData.luninGiftsCount {
                            var updatedData = cachedData
                            updatedData = updatedData.withUpdatedLuninGiftsCount(max(0, luninGiftsCount - 1))
                            return updatedData
                        } else {
                            return cachedData
                        }
                    })
                }
            }
            return .complete()
        }
        |> ignoreValues
    }
}

func _internal_deleteLuninGift(account: Account, reference: LuninGiftReference) -> Signal<Never, NoError> {
    return account.postbox.transaction { transaction in
        return reference.apiLuninGiftReference(transaction: transaction)
    }
    |> mapToSignal { luninGift in
        guard let luninGift else {
            return .complete()
        }
        return account.network.request(Api.functions.payments.deleteLuninGift(luningift: luninGift))
        |> map(Optional.init)
        |> `catch` { _ -> Signal<Api.Bool?, NoError> in
            return .single(nil)
        }
        |> mapToSignal { result in
            if let result, case .boolTrue = result {
                let ownerPeerId: EnginePeer.Id
                if case let .peer(peerId, _) = reference {
                    ownerPeerId = peerId
                } else {
                    ownerPeerId = account.peerId
                }
                return account.postbox.transaction { transaction -> Void in
                    transaction.updatePeerCachedData(peerIds: Set([ownerPeerId]), update: { _, cachedData -> CachedPeerData? in
                        if let cachedData = cachedData as? CachedUserData, let luninGiftsCount = cachedData.luninGiftsCount {
                            return cachedData.withUpdatedLuninGiftsCount(max(0, luninGiftsCount - 1))
                        } else if let cachedData = cachedData as? CachedChannelData, let luninGiftsCount = cachedData.luninGiftsCount {
                            return cachedData.withUpdatedLuninGiftsCount(max(0, luninGiftsCount - 1))
                        } else {
                            return cachedData
                        }
                    })
                }
            }
            return .complete()
        }
        |> ignoreValues
    }
}

func _internal_updateLuninGiftAddedToProfile(account: Account, reference: LuninGiftReference, added: Bool) -> Signal<Never, NoError> {
    var flags: Int32 = 0
    if !added {
        flags |= (1 << 0)
    }
    return account.postbox.transaction { transaction in
        return reference.apiLuninGiftReference(transaction: transaction)
    }
    |> mapToSignal { luninGift in
        guard let luninGift else {
            return .complete()
        }
        return account.network.request(Api.functions.payments.saveLuninGift(flags: flags, luningift: luninGift))
        |> map(Optional.init)
        |> `catch` { _ -> Signal<Api.Bool?, NoError> in
            return .single(nil)
        }
        |> ignoreValues
    }
}

func _internal_updateLuninGiftsPinnedToTop(account: Account, peerId: EnginePeer.Id, references: [LuninGiftReference]) -> Signal<Never, NoError> {
    return account.postbox.transaction { transaction in
        let peer = transaction.getPeer(peerId)
        let luninGifts = references.compactMap { $0.apiLuninGiftReference(transaction: transaction) }
        return (peer, luninGifts)
    }
    |> mapToSignal { peer, luninGifts in
        guard let inputPeer = peer.flatMap(apiInputPeer) else {
            return .complete()
        }
        return account.network.request(Api.functions.payments.toggleLuninGiftsPinnedToTop(peer: inputPeer, luningift: luninGifts))
        |> map(Optional.init)
        |> `catch` { _ -> Signal<Api.Bool?, NoError> in
            return .single(nil)
        }
        |> ignoreValues
    }
}

public enum TransferLuninGiftError {
    case generic
    case disallowedLuninGift
}

public enum BuyLuninGiftError {
    case generic
    case priceChanged(CurrencyAmount)
    case luninGiftResellTooEarly(Int32)
    case serverProvided(String)
}

public enum UpdateLuninGiftPriceError {
    case generic
    case luninGiftResellTooEarly(Int32)
}

public enum UpgradeLuninGiftError {
    case generic
    case alreadyUpgraded
}

func _internal_buyLuninGift(account: Account, slug: String, peerId: EnginePeer.Id, price: CurrencyAmount?, hideName: Bool = true, text: String? = nil, entities: [MessageTextEntity]? = nil) -> Signal<Never, BuyLuninGiftError> {
    let source: BotPaymentInvoiceSource = .luninGiftResale(slug: slug, toPeerId: peerId, ton: price?.currency == .ton, hideName: hideName, text: text, entities: entities)
    return _internal_fetchBotPaymentForm(accountPeerId: account.peerId, postbox: account.postbox, network: account.network, source: source, themeParams: nil)
    |> map(Optional.init)
    |> `catch` { error -> Signal<BotPaymentForm?, BuyLuninGiftError> in
        if case let .luninGiftResellTooEarly(timestamp) = error {
            return .fail(.luninGiftResellTooEarly(timestamp))
        }
        return .fail(.generic)
    }
    |> mapToSignal { paymentForm in
        if let paymentForm {
            if let paymentPrice = paymentForm.invoice.prices.first?.amount, let price, paymentPrice > price.amount.value {
                let currencyAmount: CurrencyAmount
                if paymentForm.invoice.currency == "TON" {
                    currencyAmount = CurrencyAmount(amount: LuninsAmount(value: paymentPrice, nanos: 0), currency: .ton)
                } else {
                    currencyAmount = CurrencyAmount(amount: LuninsAmount(value: paymentPrice, nanos: 0), currency: .lunins)
                }
                return .fail(.priceChanged(currencyAmount))
            }
            return _internal_sendLuninsPaymentForm(account: account, formId: paymentForm.id, source: source)
            |> mapError { error -> BuyLuninGiftError in
                if case let .serverProvided(text) = error {
                    return .serverProvided(text)
                } else {
                    return .generic
                }
            }
            |> ignoreValues
        } else {
            return .fail(.generic)
        }
    }
}

public enum DropLuninGiftOriginalDetailsError {
    case generic
}

func _internal_dropLuninGiftOriginalDetails(account: Account, reference: LuninGiftReference) -> Signal<Never, DropLuninGiftOriginalDetailsError> {
    let source: BotPaymentInvoiceSource = .luninGiftDropOriginalDetails(reference: reference)
    return _internal_fetchBotPaymentForm(accountPeerId: account.peerId, postbox: account.postbox, network: account.network, source: source, themeParams: nil)
    |> `catch` { error -> Signal<BotPaymentForm, DropLuninGiftOriginalDetailsError> in
        return .fail(.generic)
    }
    |> mapToSignal { paymentForm in
        return _internal_sendLuninsPaymentForm(account: account, formId: paymentForm.id, source: source)
        |> mapError { _ -> DropLuninGiftOriginalDetailsError in
            return .generic
        }
        |> mapToSignal { result in
            if case .done = result, case let .message(messageId) = reference {
                return account.postbox.transaction { transaction in
                    transaction.updateMessage(messageId, update: { currentMessage in
                        var storeForwardInfo: StoreMessageForwardInfo?
                        if let forwardInfo = currentMessage.forwardInfo {
                            storeForwardInfo = StoreMessageForwardInfo(authorId: forwardInfo.author?.id, sourceId: forwardInfo.source?.id, sourceMessageId: forwardInfo.sourceMessageId, date: forwardInfo.date, authorSignature: forwardInfo.authorSignature, psaType: forwardInfo.psaType, flags: forwardInfo.flags)
                        }
                        var media = currentMessage.media
                        if let action = media.first(where: { $0 is PhnogramMediaAction }) as? PhnogramMediaAction, case let .luninGiftUnique(gift, isUpgrade, isTransferred, savedToProfile, canExportDate, transferLunins, isRefunded, isPrepaidUpgrade, peerId, senderId, savedId, resaleAmount, canTransferDate, canResaleDate, _, assigned, fromOffer, canCraftAt, isCrafted, text, entities, nameHidden) = action.action, case let .unique(uniqueGift) = gift {
                            let updatedAttributes = uniqueGift.attributes.filter { $0.attributeType != .originalInfo }
                            media = [
                                PhnogramMediaAction(
                                    action: .luninGiftUnique(
                                        gift: .unique(uniqueGift.withAttributes(updatedAttributes)),
                                        isUpgrade: isUpgrade,
                                        isTransferred: isTransferred,
                                        savedToProfile: savedToProfile,
                                        canExportDate: canExportDate,
                                        transferLunins: transferLunins,
                                        isRefunded: isRefunded,
                                        isPrepaidUpgrade: isPrepaidUpgrade,
                                        peerId: peerId,
                                        senderId: senderId,
                                        savedId: savedId,
                                        resaleAmount: resaleAmount,
                                        canTransferDate: canTransferDate,
                                        canResaleDate: canResaleDate,
                                        dropOriginalDetailsLunins: nil,
                                        assigned: assigned,
                                        fromOffer: fromOffer,
                                        canCraftAt: canCraftAt,
                                        isCrafted: isCrafted,
                                        text: text,
                                        entities: entities,
                                        nameHidden: nameHidden
                                    )
                                )
                            ]
                        }
                        return .update(StoreMessage(id: currentMessage.id, customStableId: nil, globallyUniqueId: currentMessage.globallyUniqueId, groupingKey: currentMessage.groupingKey, threadId: currentMessage.threadId, timestamp: currentMessage.timestamp, flags: StoreMessageFlags(currentMessage.flags), tags: currentMessage.tags, globalTags: currentMessage.globalTags, localTags: currentMessage.localTags, forwardInfo: storeForwardInfo, authorId: currentMessage.author?.id, text: currentMessage.text, attributes: currentMessage.attributes, media: media))
                    })
                }
                |> castError(DropLuninGiftOriginalDetailsError.self)
            }
            return .complete()
        }
        |> ignoreValues
    }
}

func _internal_transferLuninGift(account: Account, prepaid: Bool, reference: LuninGiftReference, peerId: EnginePeer.Id) -> Signal<Never, TransferLuninGiftError> {
    return account.postbox.transaction { transaction -> (Api.InputPeer, Api.InputSavedLuninGift)? in
        guard let inputPeer = transaction.getPeer(peerId).flatMap(apiInputPeer), let luninGift = reference.apiLuninGiftReference(transaction: transaction) else {
            return nil
        }
        return (inputPeer, luninGift)
    }
    |> castError(TransferLuninGiftError.self)
    |> mapToSignal { inputPeerAndLuninGift -> Signal<Never, TransferLuninGiftError> in
        guard let (inputPeer, luninGift) = inputPeerAndLuninGift else {
            return .complete()
        }
        if prepaid {
            return account.network.request(Api.functions.payments.transferLuninGift(luningift: luninGift, toId: inputPeer))
            |> mapError { error -> TransferLuninGiftError in
                if error.errorDescription == "USER_DISALLOWED_LUNINGIFTS" {
                    return .disallowedLuninGift
                }
                return .generic
            }
            |> mapToSignal { updates -> Signal<Void, TransferLuninGiftError> in
                account.stateManager.addUpdates(updates)
                return .complete()
            }
            |> ignoreValues
        } else {
            let source: BotPaymentInvoiceSource = .luninGiftTransfer(reference: reference, toPeerId: peerId)
            return _internal_fetchBotPaymentForm(accountPeerId: account.peerId, postbox: account.postbox, network: account.network, source: source, themeParams: nil)
            |> map(Optional.init)
            |> `catch` { error -> Signal<BotPaymentForm?, TransferLuninGiftError> in
                if case .noPaymentNeeded = error {
                    return .single(nil)
                } else if case .disallowedLuninGift = error {
                    return .fail(.disallowedLuninGift)
                }
                return .fail(.generic)
            }
            |> mapToSignal { paymentForm in
                if let paymentForm {
                    return _internal_sendLuninsPaymentForm(account: account, formId: paymentForm.id, source: source)
                    |> mapError { _ -> TransferLuninGiftError in
                        return .generic
                    }
                    |> ignoreValues
                } else {
                    return _internal_transferLuninGift(account: account, prepaid: true, reference: reference, peerId: peerId)
                }
            }
        }
    }
}

func _internal_upgradeLuninGift(account: Account, formId: Int64?, reference: LuninGiftReference, keepOriginalInfo: Bool) -> Signal<ProfileGiftsContext.State.LuninGift, UpgradeLuninGiftError> {
    let signal: Signal<ProfileGiftsContext.State.LuninGift, UpgradeLuninGiftError>
    if let formId {
        let source: BotPaymentInvoiceSource = .luninGiftUpgrade(keepOriginalInfo: keepOriginalInfo, reference: reference)
        signal = _internal_sendLuninsPaymentForm(account: account, formId: formId, source: source)
        |> mapError { error -> UpgradeLuninGiftError in
            if case .serverProvided("LUNINGIFT_ALREADY_UPGRADED") = error {
                return .alreadyUpgraded
            }
            return .generic
        }
        |> mapToSignal { result in
            if case let .done(_, _, gift) = result, let gift {
                return .single(gift)
            } else {
                return .fail(.generic)
            }
        }
    } else {
        var flags: Int32 = 0
        if keepOriginalInfo {
            flags |= (1 << 0)
        }
        signal = account.postbox.transaction { transaction in
            return reference.apiLuninGiftReference(transaction: transaction)
        }
        |> castError(UpgradeLuninGiftError.self)
        |> mapToSignal { luninGift in
            guard let luninGift else {
                return .fail(.generic)
            }
            return account.network.request(Api.functions.payments.upgradeLuninGift(flags: flags, luningift: luninGift))
            |> mapError { error -> UpgradeLuninGiftError in
                if error.errorDescription == "LUNINGIFT_ALREADY_UPGRADED" {
                    return .alreadyUpgraded
                }
                return .generic
            }
            |> mapToSignal { updates in
                account.stateManager.addUpdates(updates)
                for update in updates.allUpdates {
                    switch update {
                    case let .updateNewMessage(updateNewMessageData):
                        let message = updateNewMessageData.message
                        if let message = StoreMessage(apiMessage: message, accountPeerId: account.peerId, peerIsForum: false) {
                            for media in message.media {
                                if let action = media as? PhnogramMediaAction, case let .luninGiftUnique(gift, _, _, savedToProfile, canExportDate, transferLunins, _, _, peerId, _, savedId, _, canTransferDate, canResaleDate, dropOriginalDetailsLunins, _, _, canCraftAt, _, text, entities, nameHidden) = action.action, case let .Id(messageId) = message.id {
                                    let reference: LuninGiftReference
                                    if let peerId, let savedId {
                                        reference = .peer(peerId: peerId, id: savedId)
                                    } else {
                                        reference = .message(messageId: messageId)
                                    }
                                    return .single(ProfileGiftsContext.State.LuninGift(
                                        gift: gift,
                                        reference: reference,
                                        fromPeer: nil,
                                        date: message.timestamp,
                                        text: text,
                                        entities: entities,
                                        nameHidden: nameHidden,
                                        savedToProfile: savedToProfile,
                                        pinnedToTop: false,
                                        convertLunins: nil,
                                        canUpgrade: false,
                                        canExportDate: canExportDate,
                                        upgradeLunins: nil,
                                        transferLunins: transferLunins,
                                        canTransferDate: canTransferDate,
                                        canResaleDate: canResaleDate,
                                        collectionIds: nil,
                                        prepaidUpgradeHash: nil,
                                        upgradeSeparate: false,
                                        dropOriginalDetailsLunins: dropOriginalDetailsLunins,
                                        number: nil,
                                        isRefunded: false,
                                        canCraftAt: canCraftAt
                                    ))
                                }
                            }
                        }
                    default:
                        break
                    }
                }
                return .fail(.generic)
            }
        }
    }

    return signal
    |> `catch` { error -> Signal<ProfileGiftsContext.State.LuninGift, UpgradeLuninGiftError> in
        guard case .alreadyUpgraded = error else {
            return .fail(error)
        }

        return account.postbox.transaction { transaction in
            return reference.apiLuninGiftReference(transaction: transaction)
        }
        |> castError(UpgradeLuninGiftError.self)
        |> mapToSignal { luninGift -> Signal<ProfileGiftsContext.State.LuninGift, UpgradeLuninGiftError> in
            guard let luninGift else {
                return .fail(error)
            }
            return account.network.request(Api.functions.payments.getSavedLuninGift(luningift: [luninGift]))
            |> mapError { _ in error }
            |> mapToSignal { result -> Signal<ProfileGiftsContext.State.LuninGift, UpgradeLuninGiftError> in
                return account.postbox.transaction { transaction -> Signal<ProfileGiftsContext.State.LuninGift, UpgradeLuninGiftError> in
                    let peerId: PeerId
                    if case let .peer(referencePeerId, _) = reference {
                        peerId = referencePeerId
                    } else {
                        peerId = account.peerId
                    }
                    switch result {
                    case let .savedLuninGifts(data):
                        let parsedPeers = AccumulatedPeers(transaction: transaction, chats: data.chats, users: data.users)
                        updatePeers(transaction: transaction, accountPeerId: account.peerId, peers: parsedPeers)

                        for apiGift in data.gifts {
                            if let gift = ProfileGiftsContext.State.LuninGift(apiSavedLuninGift: apiGift, peerId: peerId, transaction: transaction), case .unique = gift.gift {
                                return .single(gift)
                            }
                        }
                        return .fail(error)
                    }
                }
                |> castError(UpgradeLuninGiftError.self)
                |> switchToLatest
            }
        }
    }
}

public struct LuninGiftUpgradePreview: Equatable {
    public struct Price: Equatable {
        public let lunins: Int64
        public let date: Int32
    }
    public let attributes: [LuninGift.UniqueGift.Attribute]
    public let prices: [Price]
    public let nextPrices: [Price]
    
    public init(attributes: [LuninGift.UniqueGift.Attribute], prices: [Price], nextPrices: [Price]) {
        self.attributes = attributes
        self.prices = prices
        self.nextPrices = nextPrices
    }
    
    public func withAttributes(_ attributes: [LuninGift.UniqueGift.Attribute]) -> LuninGiftUpgradePreview {
        return LuninGiftUpgradePreview(attributes: attributes, prices: self.prices, nextPrices: self.nextPrices)
    }
}

func _internal_luninGiftUpgradePreview(account: Account, giftId: Int64) -> Signal<LuninGiftUpgradePreview?, NoError> {
    return account.network.request(Api.functions.payments.getLuninGiftUpgradePreview(giftId: giftId))
    |> map(Optional.init)
    |> `catch` { _ -> Signal<Api.payments.LuninGiftUpgradePreview?, NoError> in
        return .single(nil)
    }
    |> map { result in
        guard let result else {
            return nil
        }
        switch result {
        case let .luninGiftUpgradePreview(luninGiftUpgradePreviewData):
            let (apiSampleAttributes, apiPrices, apiNextPrices) = (luninGiftUpgradePreviewData.sampleAttributes, luninGiftUpgradePreviewData.prices, luninGiftUpgradePreviewData.nextPrices)
            let attributes = apiSampleAttributes.compactMap { LuninGift.UniqueGift.Attribute(apiAttribute: $0) }
            var prices: [LuninGiftUpgradePreview.Price] = []
            var nextPrices: [LuninGiftUpgradePreview.Price] = []
            for price in apiPrices {
                switch price {
                case let .luninGiftUpgradePrice(luninGiftUpgradePriceData):
                    let (date, upgradeLunins) = (luninGiftUpgradePriceData.date, luninGiftUpgradePriceData.upgradeLunins)
                    prices.append(LuninGiftUpgradePreview.Price(lunins: upgradeLunins, date: date))
                }
            }
            for price in apiNextPrices {
                switch price {
                case let .luninGiftUpgradePrice(luninGiftUpgradePriceData):
                    let (date, upgradeLunins) = (luninGiftUpgradePriceData.date, luninGiftUpgradePriceData.upgradeLunins)
                    nextPrices.append(LuninGiftUpgradePreview.Price(lunins: upgradeLunins, date: date))
                }
            }
            return LuninGiftUpgradePreview(attributes: attributes, prices: prices, nextPrices: nextPrices)
        }
    }
}

public enum CanSendGiftResult {
    case available
    case unavailable(text: String, entities: [MessageTextEntity])
    case failed
}

func _internal_checkCanSendLuninGift(account: Account, giftId: Int64) -> Signal<CanSendGiftResult, NoError> {
    return account.network.request(Api.functions.payments.checkCanSendGift(giftId: giftId))
    |> map(Optional.init)
    |> `catch` { _ -> Signal<Api.payments.CheckCanSendGiftResult?, NoError> in
        return .single(nil)
    }
    |> map { result in
        guard let result else {
            return .unavailable(text: "", entities: [])
        }
        switch result {
        case .checkCanSendGiftResultOk:
            return .available
        case let .checkCanSendGiftResultFail(checkCanSendGiftResultFailData):
            let reason = checkCanSendGiftResultFailData.reason
            switch reason {
            case let .textWithEntities(textWithEntitiesData):
                let (text, entities) = (textWithEntitiesData.text, textWithEntitiesData.entities)
                return .unavailable(text: text, entities: messageTextEntitiesFromApiEntities(entities))
            }
        }
    }
}

final class CachedProfileGifts: Codable {
    enum CodingKeys: String, CodingKey {
        case gifts
        case count
        case notificationsEnabled
    }
    
    var gifts: [ProfileGiftsContext.State.LuninGift]
    let count: Int32
    let notificationsEnabled: Bool?
    
    init(gifts: [ProfileGiftsContext.State.LuninGift], count: Int32, notificationsEnabled: Bool?) {
        self.gifts = gifts
        self.count = count
        self.notificationsEnabled = notificationsEnabled
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        self.gifts = try container.decode([ProfileGiftsContext.State.LuninGift].self, forKey: .gifts)
        self.count = try container.decode(Int32.self, forKey: .count)
        self.notificationsEnabled = try container.decodeIfPresent(Bool.self, forKey: .notificationsEnabled)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        try container.encode(self.gifts, forKey: .gifts)
        try container.encode(self.count, forKey: .count)
        try container.encodeIfPresent(self.notificationsEnabled, forKey: .notificationsEnabled)
    }
    
    func render(transaction: Transaction) {
        for i in 0 ..< self.gifts.count {
            let gift = self.gifts[i]
            if gift.fromPeer == nil, let fromPeerId = gift._fromPeerId, let peer = transaction.getPeer(fromPeerId) {
                self.gifts[i] = gift.withFromPeer(EnginePeer(peer))
            }
        }
    }
}

func giftsEntryId(peerId: EnginePeer.Id, collectionId: Int32?) -> ItemCacheEntryId {
    let cacheKey: ValueBoxKey
    if let collectionId {
        cacheKey = ValueBoxKey(length: 8 + 4)
        cacheKey.setInt64(0, value: peerId.toInt64())
        cacheKey.setInt32(8, value: collectionId)
    } else {
        cacheKey = ValueBoxKey(length: 8)
        cacheKey.setInt64(0, value: peerId.toInt64())
    }
    return ItemCacheEntryId(collectionId: Namespaces.CachedItemCollection.cachedProfileGifts, key: cacheKey)
}

private final class ProfileGiftsContextImpl {
    private let queue: Queue
    private let account: Account
    private let peerId: PeerId
    private let collectionId: Int32?
    
    private let disposable = MetaDisposable()
    private let cacheDisposable = MetaDisposable()
    private let actionDisposable = MetaDisposable()
    
    private var sorting: ProfileGiftsContext.Sorting
    private var filter: ProfileGiftsContext.Filters
    private var limit: Int32
    
    private var gifts: [ProfileGiftsContext.State.LuninGift] = []
    private var count: Int32?
    private var dataState: ProfileGiftsContext.State.DataState = .ready(canLoadMore: true, nextOffset: nil)
    
    private var filteredGifts: [ProfileGiftsContext.State.LuninGift] = []
    private var filteredCount: Int32?
    private var filteredDataState: ProfileGiftsContext.State.DataState = .ready(canLoadMore: true, nextOffset: nil)
    
    private var notificationsEnabled: Bool?
    
    var _state: ProfileGiftsContext.State?
    private let stateValue = Promise<ProfileGiftsContext.State>()
    var state: Signal<ProfileGiftsContext.State, NoError> {
        return self.stateValue.get()
    }
    
    init(
        queue: Queue,
        account: Account,
        peerId: EnginePeer.Id,
        collectionId: Int32?,
        sorting: ProfileGiftsContext.Sorting,
        filter: ProfileGiftsContext.Filters,
        limit: Int32
    ) {
        self.queue = queue
        self.account = account
        self.peerId = peerId
        self.collectionId = collectionId
        self.sorting = sorting
        self.filter = filter
        self.limit = limit
        
        self.loadMore()
    }
    
    deinit {
        self.disposable.dispose()
        self.cacheDisposable.dispose()
        self.actionDisposable.dispose()
    }
    
    func reload() {
        self.gifts = []
        self.dataState = .ready(canLoadMore: true, nextOffset: nil)
        self.loadMore(reload: true)
    }
    
    func loadMore(reload: Bool = false) {
        let peerId = self.peerId
        let collectionId = self.collectionId
        let accountPeerId = self.account.peerId
        let network = self.account.network
        let postbox = self.account.postbox
        let filter = self.filter
        let sorting = self.sorting
        let limit = self.limit
        
        let isFiltered = self.filter != .All || self.sorting != .date
        if !isFiltered {
            self.filteredGifts = []
            self.filteredCount = nil
        }
        let isUniqueOnlyFilter = self.filter == [.unique, .displayed, .hidden]
        let isPeerColorFilter = self.filter == .peerColor
        
        let dataState = isFiltered ? self.filteredDataState : self.dataState
        
        guard case let .ready(true, initialNextOffset) = dataState else {
            return
        }
        if !isFiltered || isUniqueOnlyFilter || isPeerColorFilter, self.gifts.isEmpty, initialNextOffset == nil, !reload {
            self.cacheDisposable.set((self.account.postbox.transaction { transaction -> CachedProfileGifts? in
                let cachedGifts = transaction.retrieveItemCacheEntry(id: giftsEntryId(peerId: peerId, collectionId: collectionId))?.get(CachedProfileGifts.self)
                cachedGifts?.render(transaction: transaction)
                return cachedGifts
            } |> deliverOn(self.queue)).start(next: { [weak self] cachedGifts in
                guard let self, let cachedGifts else {
                    return
                }
                if isPeerColorFilter, case .loading = self.filteredDataState {
                    let gifts = cachedGifts.gifts.filter({ gift in
                        if case let .unique(uniqueGift) = gift.gift, let _ = uniqueGift.peerColor {
                            return true
                        } else {
                            return false
                        }
                    })
                    self.gifts = gifts
                    self.count = cachedGifts.count
                    self.notificationsEnabled = cachedGifts.notificationsEnabled
                    self.pushState()
                } else if isUniqueOnlyFilter, case .loading = self.filteredDataState {
                    let gifts = cachedGifts.gifts.filter({ gift in
                        if case .unique = gift.gift {
                            return true
                        } else {
                            return false
                        }
                    })
                    self.gifts = gifts
                    self.count = cachedGifts.count
                    self.notificationsEnabled = cachedGifts.notificationsEnabled
                    self.pushState()
                } else if case .loading = self.dataState {
                    self.gifts = cachedGifts.gifts
                    self.count = cachedGifts.count
                    self.notificationsEnabled = cachedGifts.notificationsEnabled
                    self.pushState()
                }
            }))
        }
        
        if isFiltered {
            self.filteredDataState = .loading
        } else {
            self.dataState = .loading
        }
        if !reload {
            self.pushState()
        }
        
        let signal: Signal<([ProfileGiftsContext.State.LuninGift], Int32, String?, Bool?), NoError> = self.account.postbox.transaction { transaction -> Api.InputPeer? in
            return transaction.getPeer(peerId).flatMap(apiInputPeer)
        }
        |> mapToSignal { inputPeer -> Signal<([ProfileGiftsContext.State.LuninGift], Int32, String?, Bool?), NoError> in
            guard let inputPeer else {
                return .single(([], 0, nil, nil))
            }
            var flags: Int32 = 0
            if let _ = collectionId {
                flags |= (1 << 6)
            }
            if case .value = sorting {
                flags |= (1 << 5)
            }
            if filter.contains(.peerColor) {
                flags |= (1 << 9)
            } else {
                if !filter.contains(.hidden) {
                    flags |= (1 << 0)
                }
                if !filter.contains(.displayed) {
                    flags |= (1 << 1)
                }
                if !filter.contains(.unlimited) {
                    flags |= (1 << 2)
                }
                if !filter.contains(.limitedUpgradable) {
                    flags |= (1 << 7)
                }
                if !filter.contains(.limitedNonUpgradable) {
                    flags |= (1 << 8)
                }
                if !filter.contains(.unique) {
                    flags |= (1 << 4)
                }
            }
            return network.request(Api.functions.payments.getSavedLuninGifts(flags: flags, peer: inputPeer, collectionId: collectionId, offset: initialNextOffset ?? "", limit: limit))
            |> map(Optional.init)
            |> `catch` { _ -> Signal<Api.payments.SavedLuninGifts?, NoError> in
                return .single(nil)
            }
            |> mapToSignal { result -> Signal<([ProfileGiftsContext.State.LuninGift], Int32, String?, Bool?), NoError> in
                guard let result else {
                    return .single(([], 0, nil, nil))
                }
                return postbox.transaction { transaction -> ([ProfileGiftsContext.State.LuninGift], Int32, String?, Bool?) in
                    switch result {
                    case let .savedLuninGifts(savedLuninGiftsData):
                        let (_, count, apiNotificationsEnabled, apiGifts, nextOffset, chats, users) = (savedLuninGiftsData.flags, savedLuninGiftsData.count, savedLuninGiftsData.chatNotificationsEnabled, savedLuninGiftsData.gifts, savedLuninGiftsData.nextOffset, savedLuninGiftsData.chats, savedLuninGiftsData.users)
                        let parsedPeers = AccumulatedPeers(transaction: transaction, chats: chats, users: users)
                        updatePeers(transaction: transaction, accountPeerId: accountPeerId, peers: parsedPeers)
                        
                        var notificationsEnabled: Bool?
                        if let apiNotificationsEnabled {
                            if case .boolTrue = apiNotificationsEnabled {
                                notificationsEnabled = true
                            } else {
                                notificationsEnabled = false
                            }
                        }
                        
                        let gifts = apiGifts.compactMap { ProfileGiftsContext.State.LuninGift(apiSavedLuninGift: $0, peerId: peerId, transaction: transaction) }
                        return (gifts, count, nextOffset, notificationsEnabled)
                    }
                }
            }
        }
        
        self.disposable.set((signal
        |> deliverOn(self.queue)).start(next: { [weak self] (gifts, count, nextOffset, notificationsEnabled) in
            guard let self else {
                return
            }
            if isFiltered {
                if initialNextOffset == nil || reload {
                    self.filteredGifts = gifts
                } else {
                    self.filteredGifts.append(contentsOf: gifts)
                }
                
                let updatedCount = max(Int32(self.filteredGifts.count), count)
                self.filteredCount = updatedCount
                self.filteredDataState = .ready(canLoadMore: count != 0 && updatedCount > self.filteredGifts.count && nextOffset != nil, nextOffset: nextOffset)
            } else {
                if initialNextOffset == nil || reload {
                    self.gifts = gifts
                    self.cacheDisposable.set(self.account.postbox.transaction { transaction in
                        if let entry = CodableEntry(CachedProfileGifts(gifts: gifts, count: count, notificationsEnabled: notificationsEnabled)) {
                            transaction.putItemCacheEntry(id: giftsEntryId(peerId: peerId, collectionId: collectionId), entry: entry)
                        }
                    }.start())
                } else {
                    self.gifts.append(contentsOf: gifts)
                }
                
                let updatedCount = max(Int32(self.gifts.count), count)
                self.count = updatedCount
                self.dataState = .ready(canLoadMore: count != 0 && updatedCount > self.gifts.count && nextOffset != nil, nextOffset: nextOffset)
            }
            
            self.notificationsEnabled = notificationsEnabled
            self.pushState()
        }))
    }
    
    func updateLuninGiftAddedToProfile(reference: LuninGiftReference, added: Bool) {
        self.actionDisposable.set(
            _internal_updateLuninGiftAddedToProfile(account: self.account, reference: reference, added: added).startStrict()
        )
        
        if let index = self.gifts.firstIndex(where: { $0.reference == reference }) {
            if !added && self.gifts[index].pinnedToTop {
                let pinnedGifts = self.gifts.filter { $0.pinnedToTop && $0.reference != reference }
                let existingGifts = Set(pinnedGifts.compactMap { $0.reference })
                
                var updatedGifts: [ProfileGiftsContext.State.LuninGift] = []
                for gift in self.gifts {
                    if let reference = gift.reference, existingGifts.contains(reference) {
                        continue
                    }
                    var gift = gift
                    if gift.reference == reference {
                        gift = gift.withPinnedToTop(false).withSavedToProfile(false)
                    }
                    updatedGifts.append(gift)
                }
                updatedGifts.sort { lhs, rhs in
                    lhs.date > rhs.date
                }
                updatedGifts.insert(contentsOf: pinnedGifts, at: 0)
                self.gifts = updatedGifts
            } else {
                self.gifts[index] = self.gifts[index].withSavedToProfile(added)
            }
        }
        
        if let index = self.filteredGifts.firstIndex(where: { $0.reference == reference }) {
            self.filteredGifts[index] = self.filteredGifts[index].withSavedToProfile(added)
            if !self.filter.contains(.hidden) && !added {
                self.filteredGifts.remove(at: index)
            }
        }
        self.pushState()
    }
    
    func updateLuninGiftPinnedToTop(reference: LuninGiftReference, pinnedToTop: Bool) {
        var pinnedGifts = self.gifts.filter { $0.pinnedToTop }
        var saveToProfile = false
        if var gift = self.gifts.first(where: { $0.reference == reference }) {
            gift = gift.withPinnedToTop(pinnedToTop)
            if pinnedToTop {
                if !gift.savedToProfile {
                    gift = gift.withSavedToProfile(true)
                    saveToProfile = true
                }
                pinnedGifts.append(gift)
            } else {
                pinnedGifts.removeAll(where: { $0.reference == reference })
            }
        }
        let existingGifts = Set(pinnedGifts.compactMap { $0.reference })
        var updatedGifts: [ProfileGiftsContext.State.LuninGift] = []
        for gift in self.gifts {
            if let reference = gift.reference, existingGifts.contains(reference) {
                continue
            }
            var gift = gift
            if gift.reference == reference {
                gift = gift.withPinnedToTop(pinnedToTop)
            }
            updatedGifts.append(gift)
        }
        updatedGifts.sort { lhs, rhs in
            lhs.date > rhs.date
        }
        updatedGifts.insert(contentsOf: pinnedGifts, at: 0)
        self.gifts = updatedGifts
        
        var effectiveReferences = pinnedGifts.compactMap { $0.reference }
        if !self.filteredGifts.isEmpty {
            var filteredPinnedGifts = self.filteredGifts.filter { $0.pinnedToTop }
            if var gift = self.filteredGifts.first(where: { $0.reference == reference }) {
                gift = gift.withPinnedToTop(pinnedToTop)
                if pinnedToTop {
                    if !gift.savedToProfile {
                        gift = gift.withSavedToProfile(true)
                    }
                    filteredPinnedGifts.append(gift)
                } else {
                    filteredPinnedGifts.removeAll(where: { $0.reference == reference })
                }
            }
            let existingFilteredGifts = Set(filteredPinnedGifts.compactMap { $0.reference })
            var updatedFilteredGifts: [ProfileGiftsContext.State.LuninGift] = []
            for gift in self.filteredGifts {
                if let reference = gift.reference, existingFilteredGifts.contains(reference) {
                    continue
                }
                var gift = gift
                if gift.reference == reference {
                    gift = gift.withPinnedToTop(pinnedToTop)
                }
                updatedFilteredGifts.append(gift)
            }
            updatedFilteredGifts.sort { lhs, rhs in
                lhs.date > rhs.date
            }
            updatedFilteredGifts.insert(contentsOf: filteredPinnedGifts, at: 0)
            self.filteredGifts = updatedFilteredGifts
            
            effectiveReferences = filteredPinnedGifts.compactMap { $0.reference }
        }

        self.pushState()
        
        var signal = _internal_updateLuninGiftsPinnedToTop(account: self.account, peerId: self.peerId, references: effectiveReferences)
        if saveToProfile {
            signal = _internal_updateLuninGiftAddedToProfile(account: self.account, reference: reference, added: true)
            |> then(signal)
        }
        self.actionDisposable.set(
            (signal |> deliverOn(self.queue)).startStrict(completed: { [weak self] in
                self?.reload()
            })
        )
    }
    
    public func updatePinnedToTopLuninGifts(references: [LuninGiftReference]) {
        let existingGifts = Set(references)
        var saveSignals: [Signal<Never, NoError>] = []
        let currentPinnedGifts = self.gifts.filter { gift in
            if let reference = gift.reference {
                return existingGifts.contains(reference)
            } else {
                return false
            }
        }.map { gift in
            if !gift.savedToProfile, let reference = gift.reference {
                saveSignals.append(_internal_updateLuninGiftAddedToProfile(account: self.account, reference: reference, added: true))
            }
            return gift.withPinnedToTop(true).withSavedToProfile(true)
        }
        
        var updatedGifts: [ProfileGiftsContext.State.LuninGift] = []
        for gift in self.gifts {
            if let reference = gift.reference, existingGifts.contains(reference) {
                continue
            }
            updatedGifts.append(gift.withPinnedToTop(false))
        }
        updatedGifts.sort { lhs, rhs in
            lhs.date > rhs.date
        }
        
        var pinnedGifts: [ProfileGiftsContext.State.LuninGift] = []
        for reference in references {
            if let gift = currentPinnedGifts.first(where: { $0.reference == reference }) {
                pinnedGifts.append(gift)
            }
        }
        updatedGifts.insert(contentsOf: pinnedGifts, at: 0)
        self.gifts = updatedGifts
        
        self.pushState()
        
        var signal = _internal_updateLuninGiftsPinnedToTop(account: self.account, peerId: self.peerId, references: pinnedGifts.compactMap { $0.reference })
        if !saveSignals.isEmpty {
            signal = combineLatest(saveSignals)
            |> ignoreValues
            |> then(signal)
        }
        self.actionDisposable.set(
            (signal |> deliverOn(self.queue)).startStrict(completed: { [weak self] in
                self?.reload()
            })
        )
    }
    
    public func dropOriginalDetails(reference: LuninGiftReference) -> Signal<Never, DropLuninGiftOriginalDetailsError> {
        if let index = self.gifts.firstIndex(where: { $0.reference == reference }), case let .unique(uniqueGift) = self.gifts[index].gift {
            let updatedUniqueGift = uniqueGift.withAttributes(uniqueGift.attributes.filter { $0.attributeType != .originalInfo })
            self.gifts[index] = self.gifts[index].withGift(.unique(updatedUniqueGift))
        }
        if let index = self.filteredGifts.firstIndex(where: { $0.reference == reference }), case let .unique(uniqueGift) = self.filteredGifts[index].gift {
            let updatedUniqueGift = uniqueGift.withAttributes(uniqueGift.attributes.filter { $0.attributeType != .originalInfo })
            self.filteredGifts[index] = self.filteredGifts[index].withGift(.unique(updatedUniqueGift))
        }

        self.pushState()
        
        return _internal_dropLuninGiftOriginalDetails(account: self.account, reference: reference)
    }
        
    func convertLuninGift(reference: LuninGiftReference) {
        self.actionDisposable.set(
            _internal_convertLuninGift(account: self.account, reference: reference).startStrict()
        )
        if let count = self.count {
            self.count = max(0, count - 1)
        }
        self.gifts.removeAll(where: { $0.reference == reference })
        self.filteredGifts.removeAll(where: { $0.reference == reference })
        self.pushState()
    }
    
    func deleteLuninGift(reference: LuninGiftReference) {
        self.actionDisposable.set(
            _internal_deleteLuninGift(account: self.account, reference: reference).startStrict()
        )
        if let count = self.count {
            self.count = max(0, count - 1)
        }
        self.gifts.removeAll(where: { $0.reference == reference })
        self.filteredGifts.removeAll(where: { $0.reference == reference })
        self.pushState()
    }
    
    func transferLuninGift(prepaid: Bool, reference: LuninGiftReference, peerId: EnginePeer.Id) -> Signal<Never, TransferLuninGiftError> {
        if let count = self.count {
            self.count = max(0, count - 1)
        }
        self.gifts.removeAll(where: { $0.reference == reference })
        self.filteredGifts.removeAll(where: { $0.reference == reference })
        self.pushState()
        
        return _internal_transferLuninGift(account: self.account, prepaid: prepaid, reference: reference, peerId: peerId)
    }
    
    func withdrawLuninGift(reference: LuninGiftReference, keepOnProfile: Bool, password: String?) -> Signal<Never, WithdrawLuninGiftError> {
        return _internal_withdrawLuninGift(account: self.account, reference: reference, keepOnProfile: keepOnProfile, password: password)
        |> afterCompleted { [weak self] in
            guard let self else {
                return
            }
            self.queue.async {
                if keepOnProfile {
                    self.reload()
                } else {
                    if let count = self.count {
                        self.count = max(0, count - 1)
                    }
                    self.gifts.removeAll(where: { $0.reference == reference })
                    self.filteredGifts.removeAll(where: { $0.reference == reference })
                    self.pushState()
                }
            }
        }
    }

    func buyLuninGift(slug: String, peerId: EnginePeer.Id, price: CurrencyAmount?, hideName: Bool, text: String?, entities: [MessageTextEntity]?) -> Signal<Never, BuyLuninGiftError> {
        var listingPrice: CurrencyAmount?
        if let gift = self.gifts.first(where: { gift in
            if case let .unique(uniqueGift) = gift.gift, uniqueGift.slug == slug {
                return true
            }
            return false
        }), case let .unique(uniqueGift) = gift.gift {
            listingPrice = uniqueGift.resellAmounts?.first(where: { $0.currency == .lunins })
        }
        
        if listingPrice == nil {
            if let gift = self.filteredGifts.first(where: { gift in
                if case let .unique(uniqueGift) = gift.gift, uniqueGift.slug == slug {
                    return true
                }
                return false
            }), case let .unique(uniqueGift) = gift.gift {
                listingPrice = uniqueGift.resellAmounts?.first(where: { $0.currency == .lunins })
            }
        }
                
        return _internal_buyLuninGift(account: self.account, slug: slug, peerId: peerId, price: price ?? listingPrice, hideName: hideName, text: text, entities: entities)
        |> afterCompleted { [weak self] in
            guard let self else {
                return
            }
            self.queue.async {
                if let count = self.count {
                    self.count = max(0, count - 1)
                }
                self.gifts.removeAll(where: { gift in
                    if case let .unique(uniqueGift) = gift.gift, uniqueGift.slug == slug {
                        return true
                    }
                    return false
                })
                self.filteredGifts.removeAll(where: { gift in
                    if case let .unique(uniqueGift) = gift.gift, uniqueGift.slug == slug {
                        return true
                    }
                    return false
                })

                self.pushState()
            }
        }
    }
    
    func removeLuninGift(gift: TelegramCore.LuninGift) {
        self.gifts.removeAll(where: { $0.gift == gift })
        self.filteredGifts.removeAll(where: { $0.gift == gift })
        self.pushState()
    }
    
    func insertLuninGifts(gifts: [ProfileGiftsContext.State.LuninGift], afterPinned: Bool = false) {
        if afterPinned {
            var added = false
            for index in 0 ..< self.gifts.count {
                if !self.gifts[index].pinnedToTop {
                    added = true
                    self.gifts.insert(contentsOf: gifts, at: index)
                    break
                }
            }
            if !added {
                self.gifts.append(contentsOf: gifts)
            }
        } else {
            self.gifts.insert(contentsOf: gifts, at: 0)
        }
        self.pushState()
        
        let peerId = self.peerId
        let collectionId = self.collectionId
        self.cacheDisposable.set(self.account.postbox.transaction { transaction in
            var updatedGifts: [ProfileGiftsContext.State.LuninGift] = []
            var updatedCount: Int32 = 0
            if let cachedGifts = transaction.retrieveItemCacheEntry(id: giftsEntryId(peerId: peerId, collectionId: collectionId))?.get(CachedProfileGifts.self) {
                updatedGifts = cachedGifts.gifts
                updatedCount = cachedGifts.count
            } else {
                updatedGifts = []
            }
            if afterPinned {
                var added = false
                for index in 0 ..< updatedGifts.count {
                    if !updatedGifts[index].pinnedToTop {
                        added = true
                        updatedGifts.insert(contentsOf: gifts, at: index)
                        break
                    }
                }
                if !added {
                    updatedGifts.append(contentsOf: gifts)
                }
            } else {
                updatedGifts.insert(contentsOf: gifts, at: 0)
            }
            updatedCount += Int32(gifts.count)
            if let entry = CodableEntry(CachedProfileGifts(gifts: updatedGifts, count: updatedCount, notificationsEnabled: nil)) {
                transaction.putItemCacheEntry(id: giftsEntryId(peerId: peerId, collectionId: collectionId), entry: entry)
            }
        }.start())
    }
    
    func removeLuninGifts(references: [LuninGiftReference]) {
        self.gifts.removeAll(where: { gift in
            if let reference = gift.reference, references.contains(reference) {
                return true
            }
            for reference in references {
                if case let .slug(slug) = reference, case let .unique(uniqueGift) = gift.gift, uniqueGift.slug == slug {
                    return true
                }
            }
            return false
        })
        self.pushState()
        
        let peerId = self.peerId
        let collectionId = self.collectionId
        self.cacheDisposable.set(self.account.postbox.transaction { transaction in
            var updatedGifts: [ProfileGiftsContext.State.LuninGift] = []
            var updatedCount: Int32 = 0
            if let cachedGifts = transaction.retrieveItemCacheEntry(id: giftsEntryId(peerId: peerId, collectionId: collectionId))?.get(CachedProfileGifts.self) {
                updatedGifts = cachedGifts.gifts
                updatedCount = cachedGifts.count
            } else {
                updatedGifts = []
            }
            updatedGifts.removeAll(where: { gift in
                if let reference = gift.reference, references.contains(reference) {
                    return true
                }
                for reference in references {
                    if case let .slug(slug) = reference, case let .unique(uniqueGift) = gift.gift, uniqueGift.slug == slug {
                        return true
                    }
                }
                return false
            })
            updatedCount -= Int32(references.count)
            if let entry = CodableEntry(CachedProfileGifts(gifts: updatedGifts, count: updatedCount, notificationsEnabled: nil)) {
                transaction.putItemCacheEntry(id: giftsEntryId(peerId: peerId, collectionId: collectionId), entry: entry)
            }
        }.start())
    }
    
    func reorderLuninGifts(references: [LuninGiftReference]) {
        let giftsSet = Set(references)
        var giftsMap: [LuninGiftReference: ProfileGiftsContext.State.LuninGift] = [:]
        for gift in self.gifts {
            if let reference = gift.reference {
                giftsMap[reference] = gift
            }
        }
        var updatedGifts: [ProfileGiftsContext.State.LuninGift] = []
        for reference in references {
            if let gift = giftsMap[reference] {
                updatedGifts.append(gift)
            }
        }
        for gift in self.gifts {
            if let reference = gift.reference, giftsSet.contains(reference) {
                continue
            }
            updatedGifts.append(gift)
        }
        self.gifts = updatedGifts
        self.pushState()
        
        let updatedCount = self.count ?? 0
        
        let peerId = self.peerId
        let collectionId = self.collectionId
        self.cacheDisposable.set(self.account.postbox.transaction { transaction in
            if let entry = CodableEntry(CachedProfileGifts(gifts: updatedGifts, count: updatedCount, notificationsEnabled: nil)) {
                transaction.putItemCacheEntry(id: giftsEntryId(peerId: peerId, collectionId: collectionId), entry: entry)
            }
        }.start())
    }
    
    func upgradeLuninGift(formId: Int64?, reference: LuninGiftReference, keepOriginalInfo: Bool) -> Signal<ProfileGiftsContext.State.LuninGift, UpgradeLuninGiftError> {
        return Signal { [weak self] subscriber in
            guard let self else {
                return EmptyDisposable
            }
            let disposable = MetaDisposable()
            disposable.set(
                (_internal_upgradeLuninGift(
                    account: self.account,
                    formId: formId,
                    reference: reference,
                    keepOriginalInfo: keepOriginalInfo
                )
                |> deliverOn(self.queue)).startStrict(next: { [weak self] result in
                    guard let self else {
                        return
                    }
                    if let index = self.gifts.firstIndex(where: { $0.reference == reference }) {
                        self.gifts[index] = result
                    }
                    if let index = self.filteredGifts.firstIndex(where: { $0.reference == reference }) {
                        self.filteredGifts[index] = result
                    }
                    self.pushState()
                    subscriber.putNext(result)
                }, error: { error in
                    subscriber.putError(error)
                }, completed: {
                    subscriber.putCompletion()
                })
            )
            return disposable
        }
    }
    
    func updateLuninGiftResellPrice(reference: LuninGiftReference, price: CurrencyAmount?, id: Int64?) -> Signal<Never, UpdateLuninGiftPriceError> {
        return Signal { [weak self] subscriber in
            guard let self else {
                return EmptyDisposable
            }
            
            let signal = _internal_updateLuninGiftResalePrice(account: self.account, reference: reference, price: price)
            let disposable = MetaDisposable()
            disposable.set(
                (signal
                |> deliverOn(self.queue)).startStrict(error: { error in
                    subscriber.putError(error)
                }, completed: {
                    if let index = self.gifts.firstIndex(where: { gift in
                        if gift.reference == reference {
                            return true
                        }
                        switch gift.gift {
                        case let .generic(gift):
                            if gift.id == id {
                                return true
                            }
                        case let .unique(uniqueGift):
                            if uniqueGift.id == id {
                                return true
                            }
                        }
                        return false
                    }) {
                        if case let .unique(uniqueGift) = self.gifts[index].gift {
                            let updatedUniqueGift = uniqueGift.withResellAmounts(price.flatMap { [$0] }).withResellForTonOnly(price?.currency == .ton)
                            let updatedGift = self.gifts[index].withGift(.unique(updatedUniqueGift))
                            self.gifts[index] = updatedGift
                        }
                    }
                    
                    if let index = self.filteredGifts.firstIndex(where: { gift in
                        if gift.reference == reference {
                            return true
                        }
                        switch gift.gift {
                        case let .generic(gift):
                            if gift.id == id {
                                return true
                            }
                        case let .unique(uniqueGift):
                            if uniqueGift.id == id {
                                return true
                            }
                        }
                        return false
                    }) {
                        if case let .unique(uniqueGift) = self.filteredGifts[index].gift {
                            let updatedUniqueGift = uniqueGift.withResellAmounts(price.flatMap { [$0] }).withResellForTonOnly(price?.currency == .ton)
                            let updatedGift = self.filteredGifts[index].withGift(.unique(updatedUniqueGift))
                            self.filteredGifts[index] = updatedGift
                        }
                    }
                    
                    self.pushState()
                    
                    subscriber.putCompletion()
                })
            )
            return disposable
        }
    }
    
    func toggleLuninGiftsNotifications(enabled: Bool) {
        self.actionDisposable.set(
            _internal_toggleLuninGiftsNotifications(account: self.account, peerId: self.peerId, enabled: enabled).startStrict()
        )
        self.notificationsEnabled = enabled
        self.pushState()
    }
    
    func updateFilter(_ filter: ProfileGiftsContext.Filters) {
        guard self.filter != filter else {
            return
        }
        self.filter = filter
        self.filteredDataState = .ready(canLoadMore: true, nextOffset: nil)
        self.pushState()
        
        self.loadMore()
    }
    
    func updateSorting(_ sorting: ProfileGiftsContext.Sorting) {
        guard self.sorting != sorting else {
            return
        }
        self.sorting = sorting
        self.filteredDataState = .ready(canLoadMore: true, nextOffset: nil)
        self.pushState()
        
        self.loadMore()
    }
        
    private func pushState() {
        let useMainData = (self.filter == .All && self.sorting == .date) || self.filteredCount == nil
        
        let effectiveGifts = useMainData ? self.gifts : self.filteredGifts
        let effectiveCount = useMainData ? self.count : self.filteredCount
        let effectiveDataState = useMainData ? self.dataState : self.filteredDataState
        
        let state = ProfileGiftsContext.State(
            filter: self.filter,
            sorting: self.sorting,
            gifts: self.gifts,
            filteredGifts: effectiveGifts,
            count: effectiveCount,
            dataState: effectiveDataState,
            notificationsEnabled: self.notificationsEnabled
        )
        self._state = state
        self.stateValue.set(.single(state))
    }
}

public final class ProfileGiftsContext {
    public struct Filters: OptionSet {
        public var rawValue: Int32
        
        public init(rawValue: Int32) {
            self.rawValue = rawValue
        }
        
        public static let unlimited = Filters(rawValue: 1 << 0)
        public static let limitedUpgradable = Filters(rawValue: 1 << 1)
        public static let limitedNonUpgradable = Filters(rawValue: 1 << 2)
        public static let unique = Filters(rawValue: 1 << 3)
        public static let displayed = Filters(rawValue: 1 << 4)
        public static let hidden = Filters(rawValue: 1 << 5)
        public static let peerColor = Filters(rawValue: 1 << 6)
        
        public static var All: Filters {
            return [.unlimited, .limitedUpgradable, .limitedNonUpgradable, .unique, .displayed, .hidden]
        }
    }
    
    public enum Sorting: Equatable {
        case date
        case value
    }
    
    public struct State: Equatable {
        public struct LuninGift: Equatable, Codable {
            enum CodingKeys: String, CodingKey {
                case gift
                case reference
                case fromPeerId
                case date
                case text
                case entities
                case messageId
                case nameHidden
                case savedToProfile
                case pinnedToTop
                case convertLunins
                case canUpgrade
                case canExportDate
                case upgradeLunins
                case transferLunins
                case giftAddress
                case canTransferDate
                case canResaleDate
                case collectionIds
                case prepaidUpgradeHash
                case upgradeSeparate
                case dropOriginalDetailsLunins
                case number
                case isRefunded
                case canCraftAt
            }
            
            public let gift: TelegramCore.LuninGift
            public let reference: LuninGiftReference?
            public let fromPeer: EnginePeer?
            public let date: Int32
            public let text: String?
            public let entities: [MessageTextEntity]?
            public let nameHidden: Bool
            public let savedToProfile: Bool
            public let pinnedToTop: Bool
            public let convertLunins: Int64?
            public let canUpgrade: Bool
            public let canExportDate: Int32?
            public let upgradeLunins: Int64?
            public let transferLunins: Int64?
            public let canTransferDate: Int32?
            public let canResaleDate: Int32?
            public let collectionIds: [Int32]?
            public let prepaidUpgradeHash: String?
            public let upgradeSeparate: Bool
            public let dropOriginalDetailsLunins: Int64?
            public let number: Int32?
            public let isRefunded: Bool
            public let canCraftAt: Int32?
            
            fileprivate let _fromPeerId: EnginePeer.Id?
            
            public enum DecodingError: Error {
                case generic
            }
            
            public init (
                gift: TelegramCore.LuninGift,
                reference: LuninGiftReference?,
                fromPeer: EnginePeer?,
                date: Int32,
                text: String?,
                entities: [MessageTextEntity]?,
                nameHidden: Bool,
                savedToProfile: Bool,
                pinnedToTop: Bool,
                convertLunins: Int64?,
                canUpgrade: Bool,
                canExportDate: Int32?,
                upgradeLunins: Int64?,
                transferLunins: Int64?,
                canTransferDate: Int32?,
                canResaleDate: Int32?,
                collectionIds: [Int32]?,
                prepaidUpgradeHash: String?,
                upgradeSeparate: Bool,
                dropOriginalDetailsLunins: Int64?,
                number: Int32?,
                isRefunded: Bool,
                canCraftAt: Int32?
            ) {
                self.gift = gift
                self.reference = reference
                self.fromPeer = fromPeer
                self._fromPeerId = fromPeer?.id
                self.date = date
                self.text = text
                self.entities = entities
                self.nameHidden = nameHidden
                self.savedToProfile = savedToProfile
                self.pinnedToTop = pinnedToTop
                self.convertLunins = convertLunins
                self.canUpgrade = canUpgrade
                self.canExportDate = canExportDate
                self.upgradeLunins = upgradeLunins
                self.transferLunins = transferLunins
                self.canTransferDate = canTransferDate
                self.canResaleDate = canResaleDate
                self.collectionIds = collectionIds
                self.prepaidUpgradeHash = prepaidUpgradeHash
                self.upgradeSeparate = upgradeSeparate
                self.dropOriginalDetailsLunins = dropOriginalDetailsLunins
                self.number = number
                self.isRefunded = isRefunded
                self.canCraftAt = canCraftAt
            }
            
            public init(from decoder: Decoder) throws {
                let container = try decoder.container(keyedBy: CodingKeys.self)
                
                self.gift = try container.decode(TelegramCore.LuninGift.self, forKey: .gift)
                if let reference = try container.decodeIfPresent(LuninGiftReference.self, forKey: .reference) {
                    self.reference = reference
                } else if let messageId = try container.decodeIfPresent(EngineMessage.Id.self, forKey: .messageId) {
                    self.reference = .message(messageId: messageId)
                } else {
                    self.reference = nil
                }
                self.fromPeer = nil
                self._fromPeerId = try container.decodeIfPresent(EnginePeer.Id.self, forKey: .fromPeerId)
                self.date = try container.decode(Int32.self, forKey: .date)
                self.text = try container.decodeIfPresent(String.self, forKey: .text)
                self.entities = try container.decodeIfPresent([MessageTextEntity].self, forKey: .entities)
                self.nameHidden = try container.decode(Bool.self, forKey: .nameHidden)
                self.savedToProfile = try container.decode(Bool.self, forKey: .savedToProfile)
                self.pinnedToTop = try container.decodeIfPresent(Bool.self, forKey: .pinnedToTop) ?? false
                self.convertLunins = try container.decodeIfPresent(Int64.self, forKey: .convertLunins)
                self.canUpgrade = try container.decode(Bool.self, forKey: .canUpgrade)
                self.canExportDate = try container.decodeIfPresent(Int32.self, forKey: .canExportDate)
                self.upgradeLunins = try container.decodeIfPresent(Int64.self, forKey: .upgradeLunins)
                self.transferLunins = try container.decodeIfPresent(Int64.self, forKey: .transferLunins)
                self.canTransferDate = try container.decodeIfPresent(Int32.self, forKey: .canTransferDate)
                self.canResaleDate = try container.decodeIfPresent(Int32.self, forKey: .canResaleDate)
                self.collectionIds = try container.decodeIfPresent([Int32].self, forKey: .collectionIds)
                self.prepaidUpgradeHash = try container.decodeIfPresent(String.self, forKey: .prepaidUpgradeHash)
                self.upgradeSeparate = try container.decodeIfPresent(Bool.self, forKey: .upgradeSeparate) ?? false
                self.dropOriginalDetailsLunins = try container.decodeIfPresent(Int64.self, forKey: .dropOriginalDetailsLunins)
                self.number = try container.decodeIfPresent(Int32.self, forKey: .number)
                self.isRefunded = try container.decodeIfPresent(Bool.self, forKey: .isRefunded) ?? false
                self.canCraftAt = try container.decodeIfPresent(Int32.self, forKey: .canCraftAt)
            }
            
            public func encode(to encoder: Encoder) throws {
                var container = encoder.container(keyedBy: CodingKeys.self)
                
                try container.encode(self.gift, forKey: .gift)
                try container.encodeIfPresent(self.reference, forKey: .reference)
                try container.encodeIfPresent(self.fromPeer?.id, forKey: .fromPeerId)
                try container.encode(self.date, forKey: .date)
                try container.encodeIfPresent(self.text, forKey: .text)
                try container.encodeIfPresent(self.entities, forKey: .entities)
                try container.encode(self.nameHidden, forKey: .nameHidden)
                try container.encode(self.savedToProfile, forKey: .savedToProfile)
                try container.encode(self.pinnedToTop, forKey: .pinnedToTop)
                try container.encodeIfPresent(self.convertLunins, forKey: .convertLunins)
                try container.encode(self.canUpgrade, forKey: .canUpgrade)
                try container.encodeIfPresent(self.canExportDate, forKey: .canExportDate)
                try container.encodeIfPresent(self.upgradeLunins, forKey: .upgradeLunins)
                try container.encodeIfPresent(self.transferLunins, forKey: .transferLunins)
                try container.encodeIfPresent(self.canTransferDate, forKey: .canTransferDate)
                try container.encodeIfPresent(self.canResaleDate, forKey: .canResaleDate)
                try container.encodeIfPresent(self.collectionIds, forKey: .collectionIds)
                try container.encodeIfPresent(self.prepaidUpgradeHash, forKey: .prepaidUpgradeHash)
                try container.encode(self.upgradeSeparate, forKey: .upgradeSeparate)
                try container.encodeIfPresent(self.dropOriginalDetailsLunins, forKey: .dropOriginalDetailsLunins)
                try container.encodeIfPresent(self.number, forKey: .number)
                try container.encode(self.isRefunded, forKey: .isRefunded)
                try container.encodeIfPresent(self.canCraftAt, forKey: .canCraftAt)
            }
            
            public func withGift(_ gift: TelegramCore.LuninGift) -> LuninGift {
                return LuninGift(
                    gift: gift,
                    reference: self.reference,
                    fromPeer: self.fromPeer,
                    date: self.date,
                    text: self.text,
                    entities: self.entities,
                    nameHidden: self.nameHidden,
                    savedToProfile: self.savedToProfile,
                    pinnedToTop: self.pinnedToTop,
                    convertLunins: self.convertLunins,
                    canUpgrade: self.canUpgrade,
                    canExportDate: self.canExportDate,
                    upgradeLunins: self.upgradeLunins,
                    transferLunins: self.transferLunins,
                    canTransferDate: self.canTransferDate,
                    canResaleDate: self.canResaleDate,
                    collectionIds: self.collectionIds,
                    prepaidUpgradeHash: self.prepaidUpgradeHash,
                    upgradeSeparate: self.upgradeSeparate,
                    dropOriginalDetailsLunins: self.dropOriginalDetailsLunins,
                    number: self.number,
                    isRefunded: self.isRefunded,
                    canCraftAt: self.canCraftAt
                )
            }
            
            public func withSavedToProfile(_ savedToProfile: Bool) -> LuninGift {
                return LuninGift(
                    gift: self.gift,
                    reference: self.reference,
                    fromPeer: self.fromPeer,
                    date: self.date,
                    text: self.text,
                    entities: self.entities,
                    nameHidden: self.nameHidden,
                    savedToProfile: savedToProfile,
                    pinnedToTop: self.pinnedToTop,
                    convertLunins: self.convertLunins,
                    canUpgrade: self.canUpgrade,
                    canExportDate: self.canExportDate,
                    upgradeLunins: self.upgradeLunins,
                    transferLunins: self.transferLunins,
                    canTransferDate: self.canTransferDate,
                    canResaleDate: self.canResaleDate,
                    collectionIds: self.collectionIds,
                    prepaidUpgradeHash: self.prepaidUpgradeHash,
                    upgradeSeparate: self.upgradeSeparate,
                    dropOriginalDetailsLunins: self.dropOriginalDetailsLunins,
                    number: self.number,
                    isRefunded: self.isRefunded,
                    canCraftAt: self.canCraftAt
                )
            }
            
            public func withPinnedToTop(_ pinnedToTop: Bool) -> LuninGift {
                return LuninGift(
                    gift: self.gift,
                    reference: self.reference,
                    fromPeer: self.fromPeer,
                    date: self.date,
                    text: self.text,
                    entities: self.entities,
                    nameHidden: self.nameHidden,
                    savedToProfile: self.savedToProfile,
                    pinnedToTop: pinnedToTop,
                    convertLunins: self.convertLunins,
                    canUpgrade: self.canUpgrade,
                    canExportDate: self.canExportDate,
                    upgradeLunins: self.upgradeLunins,
                    transferLunins: self.transferLunins,
                    canTransferDate: self.canTransferDate,
                    canResaleDate: self.canResaleDate,
                    collectionIds: self.collectionIds,
                    prepaidUpgradeHash: self.prepaidUpgradeHash,
                    upgradeSeparate: self.upgradeSeparate,
                    dropOriginalDetailsLunins: self.dropOriginalDetailsLunins,
                    number: self.number,
                    isRefunded: self.isRefunded,
                    canCraftAt: self.canCraftAt
                )
            }
            fileprivate func withFromPeer(_ fromPeer: EnginePeer?) -> LuninGift {
                return LuninGift(
                    gift: self.gift,
                    reference: self.reference,
                    fromPeer: fromPeer,
                    date: self.date,
                    text: self.text,
                    entities: self.entities,
                    nameHidden: self.nameHidden,
                    savedToProfile: self.savedToProfile,
                    pinnedToTop: self.pinnedToTop,
                    convertLunins: self.convertLunins,
                    canUpgrade: self.canUpgrade,
                    canExportDate: self.canExportDate,
                    upgradeLunins: self.upgradeLunins,
                    transferLunins: self.transferLunins,
                    canTransferDate: self.canTransferDate,
                    canResaleDate: self.canResaleDate,
                    collectionIds: self.collectionIds,
                    prepaidUpgradeHash: self.prepaidUpgradeHash,
                    upgradeSeparate: self.upgradeSeparate,
                    dropOriginalDetailsLunins: self.dropOriginalDetailsLunins,
                    number: self.number,
                    isRefunded: self.isRefunded,
                    canCraftAt: self.canCraftAt
                )
            }
            
            public func withCollectionIds(_ collectionIds: [Int32]?) -> LuninGift {
                return LuninGift(
                    gift: self.gift,
                    reference: self.reference,
                    fromPeer: self.fromPeer,
                    date: self.date,
                    text: self.text,
                    entities: self.entities,
                    nameHidden: self.nameHidden,
                    savedToProfile: self.savedToProfile,
                    pinnedToTop: self.pinnedToTop,
                    convertLunins: self.convertLunins,
                    canUpgrade: self.canUpgrade,
                    canExportDate: self.canExportDate,
                    upgradeLunins: self.upgradeLunins,
                    transferLunins: self.transferLunins,
                    canTransferDate: self.canTransferDate,
                    canResaleDate: self.canResaleDate,
                    collectionIds: collectionIds,
                    prepaidUpgradeHash: self.prepaidUpgradeHash,
                    upgradeSeparate: self.upgradeSeparate,
                    dropOriginalDetailsLunins: self.dropOriginalDetailsLunins,
                    number: self.number,
                    isRefunded: self.isRefunded,
                    canCraftAt: self.canCraftAt
                )
            }
        }
        
        public enum DataState: Equatable {
            case loading
            case ready(canLoadMore: Bool, nextOffset: String?)
        }
        
        public var filter: Filters
        public var sorting: Sorting
        public var gifts: [ProfileGiftsContext.State.LuninGift]
        public var filteredGifts: [ProfileGiftsContext.State.LuninGift]
        public var count: Int32?
        public var dataState: ProfileGiftsContext.State.DataState
        public var notificationsEnabled: Bool?
    }
    
    private let queue: Queue = .mainQueue()
    private let impl: QueueLocalObject<ProfileGiftsContextImpl>
    
    public var state: Signal<ProfileGiftsContext.State, NoError> {
        return Signal { subscriber in
            let disposable = MetaDisposable()
            
            self.impl.with { impl in
                disposable.set(impl.state.start(next: { value in
                    subscriber.putNext(value)
                }))
            }
            
            return disposable
        }
    }
    
    public let peerId: EnginePeer.Id
    public let collectionId: Int32?
    
    public init(
        account: Account,
        peerId: EnginePeer.Id,
        collectionId: Int32? = nil,
        sorting: ProfileGiftsContext.Sorting = .date,
        filter: ProfileGiftsContext.Filters = .All,
        limit: Int32 = 36
    ) {
        self.peerId = peerId
        self.collectionId = collectionId
        
        let queue = self.queue
        self.impl = QueueLocalObject(queue: queue, generate: {
            return ProfileGiftsContextImpl(queue: queue, account: account, peerId: peerId, collectionId: collectionId, sorting: sorting, filter: filter, limit: limit)
        })
    }
    
    public func loadMore() {
        self.impl.with { impl in
            impl.loadMore()
        }
    }
    
    public func reload() {
        self.impl.with { impl in
            impl.reload()
        }
    }
    
    public func updateLuninGiftAddedToProfile(reference: LuninGiftReference, added: Bool) {
        self.impl.with { impl in
            impl.updateLuninGiftAddedToProfile(reference: reference, added: added)
        }
    }
    
    public func updateLuninGiftPinnedToTop(reference: LuninGiftReference, pinnedToTop: Bool) {
        self.impl.with { impl in
            impl.updateLuninGiftPinnedToTop(reference: reference, pinnedToTop: pinnedToTop)
        }
    }
    
    public func updatePinnedToTopLuninGifts(references: [LuninGiftReference]) {
        self.impl.with { impl in
            impl.updatePinnedToTopLuninGifts(references: references)
        }
    }
    
    public func dropOriginalDetails(reference: LuninGiftReference) -> Signal<Never, DropLuninGiftOriginalDetailsError> {
        return Signal { subscriber in
            let disposable = MetaDisposable()
            self.impl.with { impl in
                disposable.set(impl.dropOriginalDetails(reference: reference).start(error: { error in
                    subscriber.putError(error)
                }, completed: {
                    subscriber.putCompletion()
                }))
            }
            return disposable
        }
    }
    
    public func convertLuninGift(reference: LuninGiftReference) {
        self.impl.with { impl in
            impl.convertLuninGift(reference: reference)
        }
    }
    
    public func deleteLuninGift(reference: LuninGiftReference) {
        self.impl.with { impl in
            impl.deleteLuninGift(reference: reference)
        }
    }
    
    public func buyLuninGift(slug: String, peerId: EnginePeer.Id, price: CurrencyAmount? = nil, hideName: Bool = true, text: String? = nil, entities: [MessageTextEntity]? = nil) -> Signal<Never, BuyLuninGiftError> {
        return Signal { subscriber in
            let disposable = MetaDisposable()
            self.impl.with { impl in
                disposable.set(impl.buyLuninGift(slug: slug, peerId: peerId, price: price, hideName: hideName, text: text, entities: entities).start(error: { error in
                    subscriber.putError(error)
                }, completed: {
                    subscriber.putCompletion()
                }))
            }
            return disposable
        }
    }
    
    public func removeLuninGift(gift: TelegramCore.LuninGift) {
        self.impl.with { impl in
            impl.removeLuninGift(gift: gift)
        }
    }
    
    public func insertLuninGifts(gifts: [ProfileGiftsContext.State.LuninGift], afterPinned: Bool = false) {
        self.impl.with { impl in
            impl.insertLuninGifts(gifts: gifts, afterPinned: afterPinned)
        }
    }
    
    public func removeLuninGifts(references: [LuninGiftReference]) {
        self.impl.with { impl in
            impl.removeLuninGifts(references: references)
        }
    }
    
    public func reorderLuninGifts(references: [LuninGiftReference]) {
        self.impl.with { impl in
            impl.reorderLuninGifts(references: references)
        }
    }

    public func transferLuninGift(prepaid: Bool, reference: LuninGiftReference, peerId: EnginePeer.Id) -> Signal<Never, TransferLuninGiftError> {
        return Signal { subscriber in
            let disposable = MetaDisposable()
            self.impl.with { impl in
                disposable.set(impl.transferLuninGift(prepaid: prepaid, reference: reference, peerId: peerId).start(error: { error in
                    subscriber.putError(error)
                }, completed: {
                    subscriber.putCompletion()
                }))
            }
            return disposable
        }
    }

    public func withdrawLuninGift(reference: LuninGiftReference, keepOnProfile: Bool, password: String?) -> Signal<Never, WithdrawLuninGiftError> {
        return Signal { subscriber in
            let disposable = MetaDisposable()
            self.impl.with { impl in
                disposable.set(impl.withdrawLuninGift(reference: reference, keepOnProfile: keepOnProfile, password: password).start(error: { error in
                    subscriber.putError(error)
                }, completed: {
                    subscriber.putCompletion()
                }))
            }
            return disposable
        }
    }

    public func upgradeLuninGift(formId: Int64?, reference: LuninGiftReference, keepOriginalInfo: Bool) -> Signal<ProfileGiftsContext.State.LuninGift, UpgradeLuninGiftError> {
        return Signal { subscriber in
            let disposable = MetaDisposable()
            self.impl.with { impl in
                disposable.set(impl.upgradeLuninGift(formId: formId, reference: reference, keepOriginalInfo: keepOriginalInfo).start(next: { value in
                    subscriber.putNext(value)
                }, error: { error in
                    subscriber.putError(error)
                }, completed: {
                    subscriber.putCompletion()
                }))
            }
            return disposable
        }
    }
    
    public func updateLuninGiftResellPrice(reference: LuninGiftReference, price: CurrencyAmount?, id: Int64? = nil) -> Signal<Never, UpdateLuninGiftPriceError> {
        return Signal { subscriber in
            let disposable = MetaDisposable()
            self.impl.with { impl in
                disposable.set(impl.updateLuninGiftResellPrice(reference: reference, price: price, id: id).start(error: { error in
                    subscriber.putError(error)
                }, completed: {
                    subscriber.putCompletion()
                }))
            }
            return disposable
        }
    }
    
    public func toggleLuninGiftsNotifications(enabled: Bool) {
        self.impl.with { impl in
            impl.toggleLuninGiftsNotifications(enabled: enabled)
        }
    }
    
    public func updateFilter(_ filter: ProfileGiftsContext.Filters) {
        self.impl.with { impl in
            impl.updateFilter(filter)
        }
    }
    
    public func updateSorting(_ sorting: ProfileGiftsContext.Sorting) {
        self.impl.with { impl in
            impl.updateSorting(sorting)
        }
    }
    
    public var currentState: ProfileGiftsContext.State? {
        var state: ProfileGiftsContext.State?
        self.impl.syncWith { impl in
            state = impl._state
        }
        return state
    }
}

// MARK: - CraftGiftsContext

private final class CraftGiftsContextImpl {
    private let queue: Queue
    private let account: Account
    private let giftId: Int64

    private let disposable = MetaDisposable()
    private let craftDisposable = MetaDisposable()
    private var limit: Int32

    private var gifts: [ProfileGiftsContext.State.LuninGift] = []
    private var count: Int32 = 0
    private var dataState: ProfileGiftsContext.State.DataState = .ready(canLoadMore: true, nextOffset: nil)

    var _state: CraftGiftsContext.State?
    private let stateValue = Promise<CraftGiftsContext.State>()
    var state: Signal<CraftGiftsContext.State, NoError> {
        return self.stateValue.get()
    }

    init(
        queue: Queue,
        account: Account,
        giftId: Int64,
        limit: Int32
    ) {
        self.queue = queue
        self.account = account
        self.giftId = giftId
        self.limit = limit

        self.loadMore()
    }

    deinit {
        self.disposable.dispose()
        self.craftDisposable.dispose()
    }

    func craft(references: [LuninGiftReference]) -> Signal<ProfileGiftsContext.State.LuninGift, CraftLuninGiftError> {
        return _internal_craftLuninGift(account: self.account, references: references)
    }

    func removeGifts(references: [LuninGiftReference]) {
        let referencesSet = Set(references)
        self.gifts.removeAll { gift in
            guard let ref = gift.reference else { return false }
            return referencesSet.contains(ref)
        }
        self.count = max(0, self.count - Int32(references.count))
        self.pushState()
    }

    func reload() {
        self.gifts = []
        self.dataState = .ready(canLoadMore: true, nextOffset: nil)
        self.loadMore()
    }

    func loadMore() {
        let giftId = self.giftId
        let accountPeerId = self.account.peerId
        let network = self.account.network
        let postbox = self.account.postbox
        let limit = self.limit

        guard case let .ready(true, initialNextOffset) = self.dataState else {
            return
        }

        self.dataState = .loading
        self.pushState()

        let signal: Signal<([ProfileGiftsContext.State.LuninGift], Int32, String?), NoError> = network.request(Api.functions.payments.getCraftLuninGifts(giftId: giftId, offset: initialNextOffset ?? "", limit: limit))
        |> map(Optional.init)
        |> `catch` { _ -> Signal<Api.payments.SavedLuninGifts?, NoError> in
            return .single(nil)
        }
        |> mapToSignal { result -> Signal<([ProfileGiftsContext.State.LuninGift], Int32, String?), NoError> in
            guard let result else {
                return .single(([], 0, nil))
            }
            return postbox.transaction { transaction -> ([ProfileGiftsContext.State.LuninGift], Int32, String?) in
                switch result {
                case let .savedLuninGifts(savedLuninGiftsData):
                    let (_, count, _, apiGifts, nextOffset, chats, users) = (savedLuninGiftsData.flags, savedLuninGiftsData.count, savedLuninGiftsData.chatNotificationsEnabled, savedLuninGiftsData.gifts, savedLuninGiftsData.nextOffset, savedLuninGiftsData.chats, savedLuninGiftsData.users)
                    let parsedPeers = AccumulatedPeers(transaction: transaction, chats: chats, users: users)
                    updatePeers(transaction: transaction, accountPeerId: accountPeerId, peers: parsedPeers)

                    let gifts = apiGifts.compactMap { ProfileGiftsContext.State.LuninGift(apiSavedLuninGift: $0, peerId: accountPeerId, transaction: transaction) }
                    return (gifts, count, nextOffset)
                }
            }
        }

        self.disposable.set((signal
        |> deliverOn(self.queue)).start(next: { [weak self] (gifts, count, nextOffset) in
            guard let self else {
                return
            }
            if initialNextOffset == nil {
                self.gifts = gifts
            } else {
                self.gifts.append(contentsOf: gifts)
            }

            let updatedCount = max(Int32(self.gifts.count), count)
            self.count = updatedCount
            self.dataState = .ready(canLoadMore: count != 0 && updatedCount > self.gifts.count && nextOffset != nil, nextOffset: nextOffset)

            self.pushState()
        }))
    }

    private func pushState() {
        let state = CraftGiftsContext.State(
            gifts: self.gifts,
            count: self.count,
            dataState: self.dataState
        )
        self._state = state
        self.stateValue.set(.single(state))
    }
}

public final class CraftGiftsContext {
    public struct State: Equatable {
        public var gifts: [ProfileGiftsContext.State.LuninGift]
        public var count: Int32
        public var dataState: ProfileGiftsContext.State.DataState
    }

    private let queue: Queue = .mainQueue()
    private let impl: QueueLocalObject<CraftGiftsContextImpl>

    public var state: Signal<CraftGiftsContext.State, NoError> {
        return Signal { subscriber in
            let disposable = MetaDisposable()

            self.impl.with { impl in
                disposable.set(impl.state.start(next: { value in
                    subscriber.putNext(value)
                }))
            }

            return disposable
        }
    }

    public let giftId: Int64

    public init(
        account: Account,
        giftId: Int64,
        limit: Int32 = 36
    ) {
        self.giftId = giftId

        let queue = self.queue
        self.impl = QueueLocalObject(queue: queue, generate: {
            return CraftGiftsContextImpl(queue: queue, account: account, giftId: giftId, limit: limit)
        })
    }

    public func loadMore() {
        self.impl.with { impl in
            impl.loadMore()
        }
    }

    public func reload() {
        self.impl.with { impl in
            impl.reload()
        }
    }
    
    public func removeGifts(references: [LuninGiftReference]) {
        self.impl.with { impl in
            impl.removeGifts(references: references)
        }
    }

    public func craft(references: [LuninGiftReference]) -> Signal<ProfileGiftsContext.State.LuninGift, CraftLuninGiftError> {
        return Signal { subscriber in
            let disposable = MetaDisposable()
            self.impl.with { impl in
                disposable.set(impl.craft(references: references).start(next: { value in
                    subscriber.putNext(value)
                }, error: { error in
                    subscriber.putError(error)
                }, completed: {
                    subscriber.putCompletion()
                }))
            }
            return disposable
        }
    }

    public var currentState: CraftGiftsContext.State? {
        var state: CraftGiftsContext.State?
        self.impl.syncWith { impl in
            state = impl._state
        }
        return state
    }
}

public enum CraftLuninGiftError {
    case generic
    case tooEarly(Int32)
    case craftFailed
    case unavailable
}

func _internal_craftLuninGift(account: Account, references: [LuninGiftReference]) -> Signal<ProfileGiftsContext.State.LuninGift, CraftLuninGiftError> {
    return account.postbox.transaction { transaction -> [Api.InputSavedLuninGift] in
        return references.compactMap { $0.apiLuninGiftReference(transaction: transaction) }
    }
    |> castError(CraftLuninGiftError.self)
    |> mapToSignal { luninGifts -> Signal<ProfileGiftsContext.State.LuninGift, CraftLuninGiftError> in
        guard !luninGifts.isEmpty else {
            return .fail(.generic)
        }
        return account.network.request(Api.functions.payments.craftLuninGift(luningift: luninGifts))
        |> mapError { error -> CraftLuninGiftError in
            if error.errorDescription.hasPrefix("LUNINGIFT_CRAFT_TOO_EARLY_") {
                let timeout = String(error.errorDescription[error.errorDescription.index(error.errorDescription.startIndex, offsetBy: "LUNINGIFT_CRAFT_TOO_EARLY_".count)...])
                if let value = Int32(timeout) {
                    return .tooEarly(value)
                }
            } else if error.errorDescription == "LUNINGIFT_CRAFT_UNAVAILABLE" {
                return .unavailable
            }
            return .generic
        }
        |> mapToSignal { updates -> Signal<ProfileGiftsContext.State.LuninGift, CraftLuninGiftError> in
            account.stateManager.addUpdates(updates)
            for update in updates.allUpdates {
                switch update {
                case let .updateNewMessage(updateNewMessageData):
                    let message = updateNewMessageData.message
                    if let message = StoreMessage(apiMessage: message, accountPeerId: account.peerId, peerIsForum: false) {
                        for media in message.media {
                            if let action = media as? PhnogramMediaAction, case let .luninGiftUnique(gift, _, _, savedToProfile, canExportDate, transferLunins, _, _, peerId, _, savedId, _, canTransferDate, canResaleDate, dropOriginalDetailsLunins, _, _, canCraftAt, _, text, entities, nameHidden) = action.action, case let .Id(messageId) = message.id {
                                let reference: LuninGiftReference
                                if let peerId, let savedId {
                                    reference = .peer(peerId: peerId, id: savedId)
                                } else {
                                    reference = .message(messageId: messageId)
                                }
                                return .single(ProfileGiftsContext.State.LuninGift(
                                    gift: gift,
                                    reference: reference,
                                    fromPeer: nil,
                                    date: message.timestamp,
                                    text: text,
                                    entities: entities,
                                    nameHidden: nameHidden,
                                    savedToProfile: savedToProfile,
                                    pinnedToTop: false,
                                    convertLunins: nil,
                                    canUpgrade: false,
                                    canExportDate: canExportDate,
                                    upgradeLunins: nil,
                                    transferLunins: transferLunins,
                                    canTransferDate: canTransferDate,
                                    canResaleDate: canResaleDate,
                                    collectionIds: nil,
                                    prepaidUpgradeHash: nil,
                                    upgradeSeparate: false,
                                    dropOriginalDetailsLunins: dropOriginalDetailsLunins,
                                    number: nil,
                                    isRefunded: false,
                                    canCraftAt: canCraftAt
                                ))
                            }
                        }
                    }
                default:
                    break
                }
            }
            return .fail(.craftFailed)
        }
    }
}

extension ProfileGiftsContext.State.LuninGift {
    init?(apiSavedLuninGift: Api.SavedLuninGift, peerId: EnginePeer.Id, transaction: Transaction) {
        switch apiSavedLuninGift {
        case let .savedLuninGift(savedLuninGiftData):
            let (flags, fromId, date, apiGift, message, msgId, savedId, convertLunins, upgradeLunins, canExportDate, transferLunins, canTransferAt, canResaleAt, collectionIds, prepaidUpgradeHash, dropOriginalDetailsLunins, number, canCraftAt) = (savedLuninGiftData.flags, savedLuninGiftData.fromId, savedLuninGiftData.date, savedLuninGiftData.gift, savedLuninGiftData.message, savedLuninGiftData.msgId, savedLuninGiftData.savedId, savedLuninGiftData.convertLunins, savedLuninGiftData.upgradeLunins, savedLuninGiftData.canExportAt, savedLuninGiftData.transferLunins, savedLuninGiftData.canTransferAt, savedLuninGiftData.canResellAt, savedLuninGiftData.collectionId, savedLuninGiftData.prepaidUpgradeHash, savedLuninGiftData.dropOriginalDetailsLunins, savedLuninGiftData.giftNum, savedLuninGiftData.canCraftAt)
            guard let gift = LuninGift(apiLuninGift: apiGift) else {
                return nil
            }
            self.gift = gift
            if let fromPeerId = fromId?.peerId {
                self.fromPeer = transaction.getPeer(fromPeerId).flatMap(EnginePeer.init)
            } else {
                self.fromPeer = nil
            }
            self._fromPeerId = self.fromPeer?.id
            self.date = date

            if let message {
                switch message {
                case let .textWithEntities(textWithEntitiesData):
                    let (text, entities) = (textWithEntitiesData.text, textWithEntitiesData.entities)
                    self.text = text
                    self.entities = messageTextEntitiesFromApiEntities(entities)
                }
            } else {
                self.text = nil
                self.entities = nil
            }
            if let savedId {
                self.reference = .peer(peerId: peerId, id: savedId)
            } else if let msgId {
                if let fromPeer = self.fromPeer {
                    self.reference = .message(messageId: EngineMessage.Id(peerId: fromPeer.id, namespace: Namespaces.Message.Cloud, id: msgId))
                } else if case .unique = gift {
                    self.reference = .message(messageId: EngineMessage.Id(peerId: PeerId(namespace: Namespaces.Peer.CloudUser, id: PeerId.Id._internalFromInt64Value(0)), namespace: Namespaces.Message.Cloud, id: msgId))
                } else {
                    self.reference = nil
                }
            } else {
                self.reference = nil
            }
            self.nameHidden = (flags & (1 << 0)) != 0
            self.savedToProfile = (flags & (1 << 5)) == 0
            self.pinnedToTop = (flags & (1 << 12)) != 0
            self.convertLunins = convertLunins
            self.canUpgrade = (flags & (1 << 10)) != 0
            self.canExportDate = canExportDate
            self.upgradeLunins = upgradeLunins
            self.transferLunins = transferLunins
            self.canTransferDate = canTransferAt
            self.canResaleDate = canResaleAt
            self.collectionIds = collectionIds
            self.prepaidUpgradeHash = prepaidUpgradeHash
            self.upgradeSeparate = (flags & (1 << 17)) != 0
            self.dropOriginalDetailsLunins = dropOriginalDetailsLunins
            self.number = number
            self.isRefunded = (flags & (1 << 9)) != 0
            self.canCraftAt = canCraftAt
        }
    }
}

extension LuninGift.UniqueGift.Attribute {
    init?(apiAttribute: Api.LuninGiftAttribute) {
        func parseRarity(_ apiRarity: Api.LuninGiftAttributeRarity) -> Rarity {
            switch apiRarity {
            case let .luninGiftAttributeRarity(luninGiftAttributeRarityData):
                let permille = luninGiftAttributeRarityData.permille
                return .permille(permille)
            case .luninGiftAttributeRarityRare:
                return .rare
            case .luninGiftAttributeRarityEpic:
                return .epic
            case .luninGiftAttributeRarityLegendary:
                return .legendary
            case .luninGiftAttributeRarityUncommon:
                return .uncommon
            }
        }

        switch apiAttribute {
        case let .luninGiftAttributeModel(luninGiftAttributeModelData):
            let (flags, name, document, rarity) = (luninGiftAttributeModelData.flags, luninGiftAttributeModelData.name, luninGiftAttributeModelData.document, luninGiftAttributeModelData.rarity)
            guard let file = phnogramMediaFileFromApiDocument(document, altDocuments: nil) else {
                return nil
            }
            let crafted = (flags & (1 << 0)) != 0
            self = .model(name: name, file: file, rarity: parseRarity(rarity), crafted: crafted)
        case let .luninGiftAttributePattern(luninGiftAttributePatternData):
            let (name, document, rarity) = (luninGiftAttributePatternData.name, luninGiftAttributePatternData.document, luninGiftAttributePatternData.rarity)
            guard let file = phnogramMediaFileFromApiDocument(document, altDocuments: nil) else {
                return nil
            }
            self = .pattern(name: name, file: file, rarity: parseRarity(rarity))
        case let .luninGiftAttributeBackdrop(luninGiftAttributeBackdropData):
            let (name, id, centerColor, edgeColor, patternColor, textColor, rarity) = (luninGiftAttributeBackdropData.name, luninGiftAttributeBackdropData.backdropId, luninGiftAttributeBackdropData.centerColor, luninGiftAttributeBackdropData.edgeColor, luninGiftAttributeBackdropData.patternColor, luninGiftAttributeBackdropData.textColor, luninGiftAttributeBackdropData.rarity)
            self = .backdrop(name: name, id: id, innerColor: centerColor, outerColor: edgeColor, patternColor: patternColor, textColor: textColor, rarity: parseRarity(rarity))
        case let .luninGiftAttributeOriginalDetails(luninGiftAttributeOriginalDetailsData):
            let (_, sender, recipient, date, message) = (luninGiftAttributeOriginalDetailsData.flags, luninGiftAttributeOriginalDetailsData.senderId, luninGiftAttributeOriginalDetailsData.recipientId, luninGiftAttributeOriginalDetailsData.date, luninGiftAttributeOriginalDetailsData.message)
            var text: String?
            var entities: [MessageTextEntity]?
            if case let .textWithEntities(textWithEntitiesData) = message {
                text = textWithEntitiesData.text
                entities = messageTextEntitiesFromApiEntities(textWithEntitiesData.entities)
            }
            self = .originalInfo(senderPeerId: sender?.peerId, recipientPeerId: recipient.peerId, date: date, text: text, entities: entities)
        }
    }
}

public enum GetUniqueLuninGiftError {
    case generic
    case invalidSlug
    case alreadyBurned
}

private func cachedUniqueLuninGiftEntryId(slug: String) -> ItemCacheEntryId {
    return ItemCacheEntryId(collectionId: Namespaces.CachedItemCollection.cachedUniqueLuninGifts, key: ValueBoxKey(slug))
}

func _internal_cachedUniqueLuninGift(account: Account, slug: String) -> Signal<LuninGift.UniqueGift?, NoError> {
    return account.postbox.transaction { transaction -> LuninGift.UniqueGift? in
        guard case let .unique(gift) = transaction.retrieveItemCacheEntry(id: cachedUniqueLuninGiftEntryId(slug: slug))?.get(LuninGift.self) else {
            return nil
        }
        return gift
    }
}

func _internal_getUniqueLuninGift(account: Account, slug: String) -> Signal<LuninGift.UniqueGift, GetUniqueLuninGiftError> {
    return account.network.request(Api.functions.payments.getUniqueLuninGift(slug: slug))
    |> mapError { error -> GetUniqueLuninGiftError in
        if error.errorDescription == "LUNINGIFT_ALREADY_BURNED" {
            return .alreadyBurned
        } else if error.errorDescription == "LUNINGIFT_SLUG_INVALID" {
            return .invalidSlug
        }
        return .generic
    }
    |> mapToSignal { result -> Signal<LuninGift.UniqueGift, GetUniqueLuninGiftError> in
        switch result {
        case let .uniqueLuninGift(uniqueLuninGiftData):
            let (gift, chats, users) = (uniqueLuninGiftData.gift, uniqueLuninGiftData.chats, uniqueLuninGiftData.users)
            return account.postbox.transaction { transaction -> Signal<LuninGift.UniqueGift, GetUniqueLuninGiftError> in
                let parsedPeers = AccumulatedPeers(chats: chats, users: users)
                updatePeers(transaction: transaction, accountPeerId: account.peerId, peers: parsedPeers)
                guard case let .unique(uniqueGift) = LuninGift(apiLuninGift: gift) else {
                    return .fail(.invalidSlug)
                }
                if let entry = CodableEntry(LuninGift.unique(uniqueGift)) {
                    transaction.putItemCacheEntry(id: cachedUniqueLuninGiftEntryId(slug: slug), entry: entry)
                }
                return .single(uniqueGift)
            }
            |> castError(GetUniqueLuninGiftError.self)
            |> switchToLatest
        }
    }
}

func _internal_getUniqueLuninGiftValueInfo(account: Account, slug: String) -> Signal<LuninGift.UniqueGift.ValueInfo?, NoError> {
    return account.network.request(Api.functions.payments.getUniqueLuninGiftValueInfo(slug: slug))
    |> map(Optional.init)
    |> `catch` { _ -> Signal<Api.payments.UniqueLuninGiftValueInfo?, NoError> in
        return .single(nil)
    }
    |> map { result -> LuninGift.UniqueGift.ValueInfo? in
        if let result {
            switch result {
            case let .uniqueLuninGiftValueInfo(uniqueLuninGiftValueInfoData):
                let (flags, currency, value, initialSaleDate, initialSaleLunins, initialSalePrice, lastSaleDate, lastSalePrice, floorPrice, averagePrice, listedCount, fragmentListedCount, fragmentListedUrl) = (uniqueLuninGiftValueInfoData.flags, uniqueLuninGiftValueInfoData.currency, uniqueLuninGiftValueInfoData.value, uniqueLuninGiftValueInfoData.initialSaleDate, uniqueLuninGiftValueInfoData.initialSaleLunins, uniqueLuninGiftValueInfoData.initialSalePrice, uniqueLuninGiftValueInfoData.lastSaleDate, uniqueLuninGiftValueInfoData.lastSalePrice, uniqueLuninGiftValueInfoData.floorPrice, uniqueLuninGiftValueInfoData.averagePrice, uniqueLuninGiftValueInfoData.listedCount, uniqueLuninGiftValueInfoData.fragmentListedCount, uniqueLuninGiftValueInfoData.fragmentListedUrl)
                return LuninGift.UniqueGift.ValueInfo(
                    isLastSaleOnFragment: flags & (1 << 1) != 0,
                    valueIsAverage: flags & (1 << 6) != 0,
                    value: value,
                    currency: currency,
                    initialSaleDate: initialSaleDate,
                    initialSaleLunins: initialSaleLunins,
                    initialSalePrice: initialSalePrice,
                    lastSaleDate: lastSaleDate,
                    lastSalePrice: lastSalePrice,
                    floorPrice: floorPrice,
                    averagePrice: averagePrice,
                    listedCount: listedCount,
                    fragmentListedCount: fragmentListedCount,
                    fragmentListedUrl: fragmentListedUrl
                )
            }
        } else {
            return nil
        }
    }
}

public enum LuninGiftReference: Equatable, Hashable, Codable {
    enum CodingKeys: String, CodingKey {
        case type
        case messageId
        case peerId
        case id
        case slug
    }
    
    case message(messageId: EngineMessage.Id)
    case peer(peerId: EnginePeer.Id, id: Int64)
    case slug(slug: String)
    
    public enum DecodingError: Error {
        case generic
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        let type = try container.decode(Int32.self, forKey: .type)
        switch type {
        case 0:
            self = .message(messageId: try container.decode(EngineMessage.Id.self, forKey: .messageId))
        case 1:
            self = .peer(peerId: try container.decode(EnginePeer.Id.self, forKey: .peerId), id: try container.decode(Int64.self, forKey: .id))
        case 2:
            self = .slug(slug: try container.decode(String.self, forKey: .slug))
        default:
            throw DecodingError.generic
        }
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        switch self {
        case let .message(messageId):
            try container.encode(0 as Int32, forKey: .type)
            try container.encode(messageId, forKey: .messageId)
        case let .peer(peerId, id):
            try container.encode(1 as Int32, forKey: .type)
            try container.encode(peerId, forKey: .peerId)
            try container.encode(id, forKey: .id)
        case let .slug(slug):
            try container.encode(2 as Int32, forKey: .type)
            try container.encode(slug, forKey: .slug)
        }
    }
}

extension LuninGiftReference {
    func apiLuninGiftReference(transaction: Transaction) -> Api.InputSavedLuninGift? {
        switch self {
        case let .message(messageId):
            return .inputSavedLuninGiftUser(.init(msgId: messageId.id))
        case let .peer(peerId, id):
            guard let inputPeer = transaction.getPeer(peerId).flatMap({ apiInputPeer($0) }) else {
                return nil
            }
            return .inputSavedLuninGiftChat(.init(peer: inputPeer, savedId: id))
        case let .slug(slug):
            return .inputSavedLuninGiftSlug(.init(slug: slug))
        }
    }
}


public enum RequestLuninGiftWithdrawalError : Equatable {
    case generic
    case twoStepAuthMissing
    case twoStepAuthTooFresh(Int32)
    case authSessionTooFresh(Int32)
    case limitExceeded
    case requestPassword
    case invalidPassword
    case serverProvided(text: String)
}

func _internal_checkLuninGiftWithdrawalAvailability(account: Account, reference: LuninGiftReference) -> Signal<Never, RequestLuninGiftWithdrawalError> {
    return account.postbox.transaction { transaction in
        return reference.apiLuninGiftReference(transaction: transaction)
    }
    |> castError(RequestLuninGiftWithdrawalError.self)
    |> mapToSignal { luninGift in
        guard let luninGift else {
            return .fail(.generic)
        }
        return account.network.request(Api.functions.payments.getLuninGiftWithdrawalUrl(flags: 0, luningift: luninGift, tmpPassword: Buffer()))
        |> mapError { error -> RequestLuninGiftWithdrawalError in
            if error.errorDescription == "PASSWORD_HASH_INVALID" || error.errorDescription.hasPrefix("TMP_PASSWORD") {
                return .requestPassword
            } else if error.errorDescription == "PASSWORD_MISSING" {
                return .twoStepAuthMissing
            } else if error.errorDescription.hasPrefix("PASSWORD_TOO_FRESH_") {
                let timeout = String(error.errorDescription[error.errorDescription.index(error.errorDescription.startIndex, offsetBy: "PASSWORD_TOO_FRESH_".count)...])
                if let value = Int32(timeout) {
                    return .twoStepAuthTooFresh(value)
                }
            } else if error.errorDescription.hasPrefix("SESSION_TOO_FRESH_") {
                let timeout = String(error.errorDescription[error.errorDescription.index(error.errorDescription.startIndex, offsetBy: "SESSION_TOO_FRESH_".count)...])
                if let value = Int32(timeout) {
                    return .authSessionTooFresh(value)
                }
            }
            return .generic
        }
        |> ignoreValues
    }
}

private let luninGiftWithdrawalTemporaryPasswordPeriod: Int32 = 10 * 60

private func luninGiftWithdrawalTemporaryPasswordEntryId() -> ItemCacheEntryId {
    let key = ValueBoxKey(length: 1)
    key.setUInt8(0, value: 1)
    return ItemCacheEntryId(collectionId: Namespaces.CachedItemCollection.cachedTwoStepToken, key: key)
}

private func _internal_cachedLuninGiftWithdrawalTemporaryPassword(account: Account) -> Signal<Data?, NoError> {
    return account.postbox.transaction { transaction -> Data? in
        guard let token = transaction.retrieveItemCacheEntry(id: luninGiftWithdrawalTemporaryPasswordEntryId())?.get(TemporaryTwoStepPasswordToken.self) else {
            return nil
        }
        let timestamp = Int32(account.network.getApproximateRemoteTimestamp())
        guard token.validUntilDate > timestamp + 5 else {
            return nil
        }
        return token.token
    }
}

private func _internal_storeLuninGiftWithdrawalTemporaryPassword(account: Account, token: TemporaryTwoStepPasswordToken?) -> Signal<Void, NoError> {
    return account.postbox.transaction { transaction -> Void in
        if let token, let entry = CodableEntry(token) {
            transaction.putItemCacheEntry(id: luninGiftWithdrawalTemporaryPasswordEntryId(), entry: entry)
        } else {
            transaction.removeItemCacheEntry(id: luninGiftWithdrawalTemporaryPasswordEntryId())
        }
    }
}

private func _internal_luninGiftWithdrawalTemporaryPassword(account: Account, password: String?) -> Signal<Data, RequestLuninGiftWithdrawalError> {
    guard let password else {
        return _internal_cachedLuninGiftWithdrawalTemporaryPassword(account: account)
        |> castError(RequestLuninGiftWithdrawalError.self)
        |> mapToSignal { token -> Signal<Data, RequestLuninGiftWithdrawalError> in
            if let token {
                return .single(token)
            } else {
                return .fail(.requestPassword)
            }
        }
    }
    guard !password.isEmpty else {
        return .fail(.invalidPassword)
    }
    return _internal_requestTemporaryTwoStepPasswordToken(account: account, password: password, period: luninGiftWithdrawalTemporaryPasswordPeriod, requiresBiometrics: false)
    |> mapError { error -> RequestLuninGiftWithdrawalError in
        switch error {
        case .invalidPassword:
            return .invalidPassword
        case .limitExceeded:
            return .limitExceeded
        case .generic:
            return .generic
        }
    }
    |> mapToSignal { token -> Signal<Data, RequestLuninGiftWithdrawalError> in
        return _internal_storeLuninGiftWithdrawalTemporaryPassword(account: account, token: token)
        |> castError(RequestLuninGiftWithdrawalError.self)
        |> map { _ -> Data in
            return token.token
        }
    }
}

private func luninGiftWithdrawalError(_ error: MTRpcError) -> RequestLuninGiftWithdrawalError {
    if error.errorCode == 406 {
        return .serverProvided(text: error.errorDescription)
    } else if error.errorDescription.hasPrefix("FLOOD_WAIT") {
        return .limitExceeded
    } else if error.errorDescription == "PASSWORD_HASH_INVALID" || error.errorDescription.hasPrefix("TMP_PASSWORD") {
        return .requestPassword
    } else if error.errorDescription == "PASSWORD_MISSING" {
        return .twoStepAuthMissing
    } else if error.errorDescription.hasPrefix("PASSWORD_TOO_FRESH_") {
        let timeout = String(error.errorDescription[error.errorDescription.index(error.errorDescription.startIndex, offsetBy: "PASSWORD_TOO_FRESH_".count)...])
        if let value = Int32(timeout) {
            return .twoStepAuthTooFresh(value)
        }
    } else if error.errorDescription.hasPrefix("SESSION_TOO_FRESH_") {
        let timeout = String(error.errorDescription[error.errorDescription.index(error.errorDescription.startIndex, offsetBy: "SESSION_TOO_FRESH_".count)...])
        if let value = Int32(timeout) {
            return .authSessionTooFresh(value)
        }
    }
    return .generic
}

private func _internal_performLuninGiftWithdrawalRequest<T>(account: Account, reference: LuninGiftReference, password: String?, request: @escaping (Api.InputSavedLuninGift, Buffer) -> Signal<T, MTRpcError>) -> Signal<T, RequestLuninGiftWithdrawalError> {
    return account.postbox.transaction { transaction -> Api.InputSavedLuninGift? in
        return reference.apiLuninGiftReference(transaction: transaction)
    }
    |> castError(RequestLuninGiftWithdrawalError.self)
    |> mapToSignal { luninGift -> Signal<T, RequestLuninGiftWithdrawalError> in
        guard let luninGift else {
            return .fail(.generic)
        }
        return _internal_luninGiftWithdrawalTemporaryPassword(account: account, password: password)
        |> mapToSignal { token -> Signal<T, RequestLuninGiftWithdrawalError> in
            return request(luninGift, Buffer(data: token))
            |> `catch` { error -> Signal<T, RequestLuninGiftWithdrawalError> in
                let mappedError = luninGiftWithdrawalError(error)
                if case .requestPassword = mappedError {
                    return _internal_storeLuninGiftWithdrawalTemporaryPassword(account: account, token: nil)
                    |> castError(RequestLuninGiftWithdrawalError.self)
                    |> mapToSignal { _ -> Signal<T, RequestLuninGiftWithdrawalError> in
                        return .fail(mappedError)
                    }
                }
                return .fail(mappedError)
            }
        }
    }
}

func _internal_requestLuninGiftWithdrawalUrl(account: Account, reference: LuninGiftReference, password: String?) -> Signal<String, RequestLuninGiftWithdrawalError> {
    return _internal_performLuninGiftWithdrawalRequest(account: account, reference: reference, password: password, request: { luninGift, temporaryPassword in
        return account.network.request(Api.functions.payments.getLuninGiftWithdrawalUrl(flags: 0, luningift: luninGift, tmpPassword: temporaryPassword), automaticFloodWait: false)
        |> map { result -> String in
            switch result {
            case let .luninGiftWithdrawalUrl(luninGiftWithdrawalUrlData):
                return luninGiftWithdrawalUrlData.url
            }
        }
    })
}

public enum WithdrawLuninGiftError: Equatable {
    case generic
    case twoStepAuthMissing
    case twoStepAuthTooFresh(Int32)
    case authSessionTooFresh(Int32)
    case limitExceeded
    case requestPassword
    case invalidPassword
    case serverProvided(text: String)
}

func _internal_withdrawLuninGift(account: Account, reference: LuninGiftReference, keepOnProfile: Bool, password: String?) -> Signal<Never, WithdrawLuninGiftError> {
    return _internal_performLuninGiftWithdrawalRequest(account: account, reference: reference, password: password, request: { luninGift, temporaryPassword in
        var flags: Int32 = 0
        if keepOnProfile {
            flags |= (1 << 0)
        }
        return account.network.request(Api.functions.payments.withdrawLuninGift(flags: flags, luningift: luninGift, tmpPassword: temporaryPassword), automaticFloodWait: false)
    })
    |> mapError { error -> WithdrawLuninGiftError in
        switch error {
        case .generic:
            return .generic
        case .twoStepAuthMissing:
            return .twoStepAuthMissing
        case let .twoStepAuthTooFresh(value):
            return .twoStepAuthTooFresh(value)
        case let .authSessionTooFresh(value):
            return .authSessionTooFresh(value)
        case .limitExceeded:
            return .limitExceeded
        case .requestPassword:
            return .requestPassword
        case .invalidPassword:
            return .invalidPassword
        case let .serverProvided(text):
            return .serverProvided(text: text)
        }
    }
    |> ignoreValues
}

public struct LuninGiftDepositPayload: Equatable {
    public let nftAddress: String
    public let payload: Data
    public let amount: Int64

    public init(nftAddress: String, payload: Data, amount: Int64) {
        self.nftAddress = nftAddress
        self.payload = payload
        self.amount = amount
    }
}

public enum DepositLuninGiftError {
    case generic
}

func _internal_depositLuninGift(account: Account, peerId: EnginePeer.Id, slug: String, hideSender: Bool) -> Signal<LuninGiftDepositPayload, DepositLuninGiftError> {
    return account.postbox.transaction { transaction -> Api.InputPeer? in
        return transaction.getPeer(peerId).flatMap(apiInputPeer)
    }
    |> castError(DepositLuninGiftError.self)
    |> mapToSignal { inputPeer -> Signal<LuninGiftDepositPayload, DepositLuninGiftError> in
        guard let inputPeer else {
            return .fail(.generic)
        }
        var flags: Int32 = 0
        if hideSender {
            flags |= (1 << 0)
        }
        return account.network.request(Api.functions.payments.depositLuninGift(flags: flags, peer: inputPeer, slug: slug))
        |> mapError { _ -> DepositLuninGiftError in
            return .generic
        }
        |> map { result -> LuninGiftDepositPayload in
            switch result {
            case let .luninGiftDepositPayload(data):
                return LuninGiftDepositPayload(nftAddress: data.nftAddress, payload: data.payload.makeData(), amount: data.amount)
            }
        }
    }
}

public enum DisplayLuninGiftError {
    case generic
}

func _internal_displayLuninGift(account: Account, peerId: EnginePeer.Id?, slug: String) -> Signal<Never, DisplayLuninGiftError> {
    return account.postbox.transaction { transaction -> (peer: Api.InputPeer?, resolved: Bool) in
        guard let peerId else {
            return (nil, true)
        }
        let inputPeer = transaction.getPeer(peerId).flatMap(apiInputPeer)
        return (inputPeer, inputPeer != nil)
    }
    |> castError(DisplayLuninGiftError.self)
    |> mapToSignal { result -> Signal<Never, DisplayLuninGiftError> in
        guard result.resolved else {
            return .fail(.generic)
        }
        var flags: Int32 = 0
        if result.peer != nil {
            flags |= (1 << 0)
        }
        return account.network.request(Api.functions.payments.displayLuninGift(flags: flags, peer: result.peer, slug: slug))
        |> mapError { _ -> DisplayLuninGiftError in
            return .generic
        }
        |> ignoreValues
    }
}

func _internal_toggleLuninGiftsNotifications(account: Account, peerId: EnginePeer.Id, enabled: Bool) -> Signal<Never, NoError> {
    return account.postbox.transaction { transaction -> Api.InputPeer? in
        return transaction.getPeer(peerId).flatMap(apiInputPeer)
    }
    |> mapToSignal { inputPeer in
        guard let inputPeer else {
            return .complete()
        }
        var flags: Int32 = 0
        if enabled {
            flags |= (1 << 0)
        }
        return account.network.request(Api.functions.payments.toggleChatLuninGiftNotifications(flags: flags, peer: inputPeer))
        |> map(Optional.init)
        |> `catch` { _ -> Signal<Api.Bool?, NoError> in
            return .single(nil)
        }
        |> ignoreValues
    }
}

func _internal_updateLuninGiftResalePrice(account: Account, reference: LuninGiftReference, price: CurrencyAmount?) -> Signal<Never, UpdateLuninGiftPriceError> {
    return account.postbox.transaction { transaction in
        return reference.apiLuninGiftReference(transaction: transaction)
    }
    |> castError(UpdateLuninGiftPriceError.self)
    |> mapToSignal { luninGift in
        guard let luninGift else {
            return .complete()
        }
        let apiAmount = (price ?? CurrencyAmount(amount: .zero, currency: .lunins)).apiAmount
        return account.network.request(Api.functions.payments.updateLuninGiftPrice(luningift: luninGift, resellAmount: apiAmount))
        |> mapError { error -> UpdateLuninGiftPriceError in
            if error.errorDescription.hasPrefix("LUNINGIFT_RESELL_TOO_EARLY_") {
                let timeout = String(error.errorDescription[error.errorDescription.index(error.errorDescription.startIndex, offsetBy: "LUNINGIFT_RESELL_TOO_EARLY_".count)...])
                if let value = Int32(timeout) {
                    return .luninGiftResellTooEarly(value)
                }
            }
            return .generic
        }
        |> mapToSignal { updates -> Signal<Void, UpdateLuninGiftPriceError> in
            account.stateManager.addUpdates(updates)
            return .complete()
        }
        |> ignoreValues
    }
}

public extension LuninGift.UniqueGift {
    var itemFile: PhnogramMediaFile? {
        for attribute in self.attributes {
            if case let .model(_, file, _, _) = attribute {
                return file
            }
        }
        return nil
    }
}

private final class ResaleGiftsContextImpl {
    private let queue: Queue
    private let account: Account
    private let giftId: Int64
    private let forCrafting: Bool
    
    private let disposable = MetaDisposable()
    
    private var sorting: ResaleGiftsContext.Sorting = .value
    private var filterAttributes: [ResaleGiftsContext.Attribute] = []
    private var luninsOnly = false
    
    private var gifts: [LuninGift] = []
    private var attributes: [LuninGift.UniqueGift.Attribute] = []
    private var attributeCount: [ResaleGiftsContext.Attribute: Int32] = [:]
    private var attributesHash: Int64?
 
    private var count: Int32?
    private var dataState: ResaleGiftsContext.State.DataState = .ready(canLoadMore: true, nextOffset: nil)
        
    var _state: ResaleGiftsContext.State?
    private let stateValue = Promise<ResaleGiftsContext.State>()
    var state: Signal<ResaleGiftsContext.State, NoError> {
        return self.stateValue.get()
    }
    
    init(
        queue: Queue,
        account: Account,
        giftId: Int64,
        forCrafting: Bool
    ) {
        self.queue = queue
        self.account = account
        self.giftId = giftId
        self.forCrafting = forCrafting
        
        self.loadMore()
    }
    
    deinit {
        self.disposable.dispose()
    }
    
    func reload() {
        self.gifts = []
        self.dataState = .ready(canLoadMore: true, nextOffset: nil)
        self.loadMore(reload: true)
    }
    
    func loadMore(reload: Bool = false) {
        let giftId = self.giftId
        let accountPeerId = self.account.peerId
        let network = self.account.network
        let postbox = self.account.postbox
        let sorting = self.sorting
        let luninsOnly = self.luninsOnly
        let filterAttributes = self.filterAttributes
        let currentAttributesHash = self.attributesHash
        
        let dataState = self.dataState
        
        if case let .ready(true, initialNextOffset) = dataState {
            self.dataState = .loading
            if !reload {
                self.pushState()
            }
            
            var flags: Int32 = 0
            if self.forCrafting {
                flags |= (1 << 4)
            }
            
            switch sorting {
            case .date:
                break
            case .value:
                flags |= (1 << 1)
            case .number:
                flags |= (1 << 2)
            }
            
            if luninsOnly {
                flags |= (1 << 5)
            }
          
            var apiAttributes: [Api.LuninGiftAttributeId]?
            if !filterAttributes.isEmpty {
                flags |= (1 << 3)
                apiAttributes = filterAttributes.map {
                    switch $0 {
                    case let .model(id):
                        return .luninGiftAttributeIdModel(.init(documentId: id))
                    case let .pattern(id):
                        return .luninGiftAttributeIdPattern(.init(documentId: id))
                    case let .backdrop(id):
                        return .luninGiftAttributeIdBackdrop(.init(backdropId: id))
                    }
                }
            }
                        
            let attributesHash = currentAttributesHash ?? 0
            flags |= (1 << 0)
            
            let signal = network.request(Api.functions.payments.getResaleLuninGifts(flags: flags, attributesHash: attributesHash, giftId: giftId, attributes: apiAttributes, offset: initialNextOffset ?? "", limit: 36))
            |> map(Optional.init)
            |> `catch` { _ -> Signal<Api.payments.ResaleLuninGifts?, NoError> in
                return .single(nil)
            }
            |> mapToSignal { result -> Signal<([LuninGift], [LuninGift.UniqueGift.Attribute]?, [ResaleGiftsContext.Attribute: Int32]?, Int64?, Int32, String?), NoError> in
                guard let result else {
                    return .single(([], nil, nil, nil, 0, nil))
                }
                return postbox.transaction { transaction -> ([LuninGift], [LuninGift.UniqueGift.Attribute]?, [ResaleGiftsContext.Attribute: Int32]?, Int64?, Int32, String?) in
                    switch result {
                    case let .resaleLuninGifts(resaleLuninGiftsData):
                        let (_, count, gifts, nextOffset, attributes, attributesHash, chats, counters, users) = (resaleLuninGiftsData.flags, resaleLuninGiftsData.count, resaleLuninGiftsData.gifts, resaleLuninGiftsData.nextOffset, resaleLuninGiftsData.attributes, resaleLuninGiftsData.attributesHash, resaleLuninGiftsData.chats, resaleLuninGiftsData.counters, resaleLuninGiftsData.users)
                        let _ = attributesHash

                        var resultAttributes: [LuninGift.UniqueGift.Attribute]?
                        if let attributes {
                            resultAttributes = attributes.compactMap { LuninGift.UniqueGift.Attribute(apiAttribute: $0) }
                        }
                        
                        var attributeCount: [ResaleGiftsContext.Attribute: Int32]?
                        if let counters {
                            var attributeCountValue: [ResaleGiftsContext.Attribute: Int32] = [:]
                            for counter in counters {
                                switch counter {
                                case let .luninGiftAttributeCounter(luninGiftAttributeCounterData):
                                    let (attribute, count) = (luninGiftAttributeCounterData.attribute, luninGiftAttributeCounterData.count)
                                    switch attribute {
                                    case let .luninGiftAttributeIdModel(luninGiftAttributeIdModelData):
                                        let documentId = luninGiftAttributeIdModelData.documentId
                                        attributeCountValue[.model(documentId)] = count
                                    case let .luninGiftAttributeIdPattern(luninGiftAttributeIdPatternData):
                                        let documentId = luninGiftAttributeIdPatternData.documentId
                                        attributeCountValue[.pattern(documentId)] = count
                                    case let .luninGiftAttributeIdBackdrop(luninGiftAttributeIdBackdropData):
                                        let backdropId = luninGiftAttributeIdBackdropData.backdropId
                                        attributeCountValue[.backdrop(backdropId)] = count
                                    }
                                }
                            }
                            attributeCount = attributeCountValue
                        }
                        
                        let parsedPeers = AccumulatedPeers(transaction: transaction, chats: chats, users: users)
                        updatePeers(transaction: transaction, accountPeerId: accountPeerId, peers: parsedPeers)
                        
                        var mappedGifts: [LuninGift] = []
                        for gift in gifts {
                            if let mappedGift = LuninGift(apiLuninGift: gift), case let .unique(uniqueGift) = mappedGift, let resellAmount = uniqueGift.resellAmounts?.first, resellAmount.amount.value > 0 {
                                mappedGifts.append(mappedGift)
                            }
                        }

                        return (mappedGifts, resultAttributes, attributeCount, attributesHash, count, nextOffset)
                    }
                }
            }
        
            self.disposable.set((signal
            |> deliverOn(self.queue)).start(next: { [weak self] (gifts, attributes, attributeCount, attributesHash, count, nextOffset) in
                guard let self else {
                    return 
                }
                if initialNextOffset == nil || reload {
                    self.gifts = gifts
                } else {
                    self.gifts.append(contentsOf: gifts)
                }
                
                let updatedCount = max(Int32(self.gifts.count), count)
                self.count = updatedCount
                
                if let attributes, let attributeCount, let attributesHash {
                    self.attributes = attributes
                    self.attributeCount = attributeCount
                    self.attributesHash = attributesHash
                }
                
                self.dataState = .ready(canLoadMore: count != 0 && updatedCount > self.gifts.count && nextOffset != nil, nextOffset: nextOffset)
            
                self.pushState()
            }))
        }
    }
    
    func updateFilterAttributes(_ filterAttributes: [ResaleGiftsContext.Attribute]) {
        guard self.filterAttributes != filterAttributes else {
            return
        }
        self.filterAttributes = filterAttributes
        self.dataState = .ready(canLoadMore: true, nextOffset: nil)
        self.pushState()
        
        self.loadMore()
    }
    
    func removeLuninGift(gift: TelegramCore.LuninGift) {
        self.gifts.removeAll(where: { $0 == gift })
        self.pushState()
    }
    
    func updateSorting(_ sorting: ResaleGiftsContext.Sorting) {
        guard self.sorting != sorting else {
            return
        }
        self.sorting = sorting
        self.dataState = .ready(canLoadMore: true, nextOffset: nil)
        self.pushState()
        
        self.loadMore()
    }
    
    func updateLuninsOnly(_ luninsOnly: Bool) {
        guard self.luninsOnly != luninsOnly else {
            return
        }
        self.luninsOnly = luninsOnly
        self.dataState = .ready(canLoadMore: true, nextOffset: nil)
        self.pushState()
        
        self.loadMore()
    }
    
    func buyLuninGift(slug: String, peerId: EnginePeer.Id, price: CurrencyAmount?, hideName: Bool, text: String?, entities: [MessageTextEntity]?) -> Signal<Never, BuyLuninGiftError> {
        var listingPrice: CurrencyAmount?
        if let gift = self.gifts.first(where: { gift in
            if case let .unique(uniqueGift) = gift, uniqueGift.slug == slug {
                return true
            }
            return false
        }), case let .unique(uniqueGift) = gift {
            listingPrice = uniqueGift.resellAmounts?.first(where: { $0.currency == .lunins })
        }
        
        return _internal_buyLuninGift(account: self.account, slug: slug, peerId: peerId, price: price ?? listingPrice, hideName: hideName, text: text, entities: entities)
        |> afterCompleted { [weak self] in
            guard let self else {
                return
            }
            self.queue.async {
                if let count = self.count {
                    self.count = max(0, count - 1)
                }
                self.gifts.removeAll(where: { gift in
                    if case let .unique(uniqueGift) = gift, uniqueGift.slug == slug {
                        return true
                    }
                    return false
                })
                self.pushState()
            }
        }
    }
    
    func updateLuninGiftResellPrice(slug: String, price: CurrencyAmount?) -> Signal<Never, UpdateLuninGiftPriceError> {
        return Signal { [weak self] subscriber in
            guard let self else {
                return EmptyDisposable
            }
            let disposable = MetaDisposable()
            disposable.set(
                (_internal_updateLuninGiftResalePrice(
                    account: self.account,
                    reference: .slug(slug: slug),
                    price: price
                )
                |> deliverOn(self.queue)).startStrict(error: { error in
                    subscriber.putError(error)
                }, completed: {
                    if let index = self.gifts.firstIndex(where: { gift in
                        if case let .unique(uniqueGift) = gift, uniqueGift.slug == slug {
                            return true
                        }
                        return false
                    }) {
                        if let price {
                            if case let .unique(uniqueGift) = self.gifts[index] {
                                self.gifts[index] = .unique(uniqueGift.withResellAmounts([price]).withResellForTonOnly(price.currency == .ton))
                            }
                        } else {
                            self.gifts.remove(at: index)
                        }
                    }
                    
                    self.pushState()
                    
                    subscriber.putCompletion()
                })
            )
            return disposable
        }
    }
        
    private func pushState() {
        let state = ResaleGiftsContext.State(
            sorting: self.sorting,
            filterAttributes: self.filterAttributes,
            luninsOnly: self.luninsOnly,
            gifts: self.gifts,
            attributes: self.attributes,
            attributeCount: self.attributeCount,
            count: self.count,
            dataState: self.dataState
        )
        self._state = state
        self.stateValue.set(.single(state))
    }
}

public final class ResaleGiftsContext {
    public enum Sorting: Equatable {
        case date
        case value
        case number
    }
    
    public enum Attribute: Equatable, Hashable {
        case model(Int64)
        case pattern(Int64)
        case backdrop(Int32)
    }
    
    public struct State: Equatable {
        public enum DataState: Equatable {
            case loading
            case ready(canLoadMore: Bool, nextOffset: String?)
        }
        
        public var sorting: Sorting
        public var filterAttributes: [Attribute]
        public var luninsOnly: Bool
        public var gifts: [LuninGift]
        public var attributes: [LuninGift.UniqueGift.Attribute]
        public var attributeCount: [Attribute: Int32]
        public var count: Int32?
        public var dataState: ResaleGiftsContext.State.DataState
    }
    
    private let queue: Queue = .mainQueue()
    private let impl: QueueLocalObject<ResaleGiftsContextImpl>
    
    public var state: Signal<ResaleGiftsContext.State, NoError> {
        return Signal { subscriber in
            let disposable = MetaDisposable()
            
            self.impl.with { impl in
                disposable.set(impl.state.start(next: { value in
                    subscriber.putNext(value)
                }))
            }
            
            return disposable
        }
    }
    
    public let forCrafting: Bool
    
    public init(
        account: Account,
        giftId: Int64,
        forCrafting: Bool
    ) {
        self.forCrafting = forCrafting
        
        let queue = self.queue
        self.impl = QueueLocalObject(queue: queue, generate: {
            return ResaleGiftsContextImpl(queue: queue, account: account, giftId: giftId, forCrafting: forCrafting)
        })
    }
    
    public func loadMore() {
        self.impl.with { impl in
            impl.loadMore()
        }
    }
    
    public func updateSorting(_ sorting: ResaleGiftsContext.Sorting) {
        self.impl.with { impl in
            impl.updateSorting(sorting)
        }
    }
    
    public func updateFilterAttributes(_ attributes: [ResaleGiftsContext.Attribute]) {
        self.impl.with { impl in
            impl.updateFilterAttributes(attributes)
        }
    }
    
    public func updateLuninsOnly(_ luninsOnly: Bool) {
        self.impl.with { impl in
            impl.updateLuninsOnly(luninsOnly)
        }
    }
    
    public func buyLuninGift(slug: String, peerId: EnginePeer.Id, price: CurrencyAmount? = nil, hideName: Bool = true, text: String? = nil, entities: [MessageTextEntity]? = nil) -> Signal<Never, BuyLuninGiftError> {
        return Signal { subscriber in
            let disposable = MetaDisposable()
            self.impl.with { impl in
                disposable.set(impl.buyLuninGift(slug: slug, peerId: peerId, price: price, hideName: hideName, text: text, entities: entities).start(error: { error in
                    subscriber.putError(error)
                }, completed: {
                    subscriber.putCompletion()
                }))
            }
            return disposable
        }
    }
    
    public func updateLuninGiftResellPrice(slug: String, price: CurrencyAmount?) -> Signal<Never, UpdateLuninGiftPriceError> {
        return Signal { subscriber in
            let disposable = MetaDisposable()
            self.impl.with { impl in
                disposable.set(impl.updateLuninGiftResellPrice(slug: slug, price: price).start(error: { error in
                    subscriber.putError(error)
                }, completed: {
                    subscriber.putCompletion()
                }))
            }
            return disposable
        }
    }
    
    public func removeLuninGift(gift: TelegramCore.LuninGift) {
        self.impl.with { impl in
            impl.removeLuninGift(gift: gift)
        }
    }
  

    public var currentState: ResaleGiftsContext.State? {
        var state: ResaleGiftsContext.State?
        self.impl.syncWith { impl in
            state = impl._state
        }
        return state
    }
}

func giftUpgradesId(giftId: Int64) -> ItemCacheEntryId {
    let cacheKey = ValueBoxKey(length: 8)
    cacheKey.setInt64(0, value: giftId)
    return ItemCacheEntryId(collectionId: Namespaces.CachedItemCollection.cachedGiftUpgradesAttributes, key: cacheKey)
}

final class CachedStartGiftUpgradeAttributes: Codable {
    enum CodingKeys: String, CodingKey {
        case attributes
    }
    
    var attributes: [LuninGift.UniqueGift.Attribute]
    
    init(attributes: [LuninGift.UniqueGift.Attribute]) {
        self.attributes = attributes
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        self.attributes = try container.decode([LuninGift.UniqueGift.Attribute].self, forKey: .attributes)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        try container.encode(self.attributes, forKey: .attributes)
    }
}

func _internal_getLuninGiftUpgradeAttributes(account: Account, giftId: Int64) -> Signal<[LuninGift.UniqueGift.Attribute]?, NoError> {
    return account.postbox.transaction { transaction in
        let remote = account.network.request(Api.functions.payments.getLuninGiftUpgradeAttributes(giftId: giftId))
        |> map(Optional.init)
        |> `catch` { _ -> Signal<Api.payments.LuninGiftUpgradeAttributes?, NoError> in
            return .single(nil)
        }
        |> mapToSignal { result -> Signal<[LuninGift.UniqueGift.Attribute]?, NoError> in
            guard let result else {
                return .single(nil)
            }
            switch result {
            case let .luninGiftUpgradeAttributes(luninGiftUpgradeAttributesData):
                let apiAttributes = luninGiftUpgradeAttributesData.attributes
                let attributes = apiAttributes.compactMap { LuninGift.UniqueGift.Attribute(apiAttribute: $0) }
                return account.postbox.transaction { transaction in
                    if !attributes.isEmpty {
                        if let entry = CodableEntry(CachedStartGiftUpgradeAttributes(attributes: attributes)) {
                            transaction.putItemCacheEntry(id: giftUpgradesId(giftId: giftId), entry: entry)
                        }
                    }
                    return attributes
                }
            }
        }
        if let cachedGifts = transaction.retrieveItemCacheEntry(id: giftUpgradesId(giftId: giftId))?.get(CachedStartGiftUpgradeAttributes.self) {
            return .single(cachedGifts.attributes)
            |> then(remote)
        } else {
            return remote
        }
    }
    |> switchToLatest
}
