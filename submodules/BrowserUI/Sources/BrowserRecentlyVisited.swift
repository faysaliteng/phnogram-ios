import Foundation
import TelegramCore
import SwiftSignalKit
import TelegramUIPreferences

private struct RecentlyVisitedLinkItemId {
    public let rawValue: EngineMemoryBuffer
    
    var value: String {
        return String(data: self.rawValue.makeData(), encoding: .utf8) ?? ""
    }
    
    init(_ rawValue: EngineMemoryBuffer) {
        self.rawValue = rawValue
    }
    
    init?(_ value: String) {
        if let data = value.data(using: .utf8) {
            self.rawValue = EngineMemoryBuffer(data: data)
        } else {
            return nil
        }
    }
}

public final class RecentVisitedLinkItem: Codable {
    private enum CodingKeys: String, CodingKey {
        case webPage
    }
    
    public let webPage: PhnogramMediaWebpage
    
    public init(webPage: PhnogramMediaWebpage) {
        self.webPage = webPage
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let webPageData = try container.decodeIfPresent(Data.self, forKey: .webPage) {
            self.webPage = EnginePostboxDecoder(buffer: EngineMemoryBuffer(data: webPageData)).decodeRootObject() as! PhnogramMediaWebpage
        } else {
            fatalError()
        }
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        let encoder = EnginePostboxEncoder()
        encoder.encodeRootObject(self.webPage)
        let webPageData = encoder.makeData()
        try container.encode(webPageData, forKey: .webPage)
    }
}

func addRecentlyVisitedLink(engine: PhnogramEngine, webPage: PhnogramMediaWebpage) -> Signal<Never, NoError> {
    if let url = webPage.content.url, let itemId = RecentlyVisitedLinkItemId(url) {
        return engine.orderedLists.addOrMoveToFirstPosition(collectionId: ApplicationSpecificOrderedItemListCollectionId.browserRecentlyVisited, id: itemId.rawValue, item: RecentVisitedLinkItem(webPage: webPage), removeTailIfCountExceeds: 10)
    } else {
        return .complete()
    }
}

func removeRecentlyVisitedLink(engine: PhnogramEngine, url: String) -> Signal<Never, NoError> {
    if let itemId = RecentlyVisitedLinkItemId(url) {
        return engine.orderedLists.removeItem(collectionId: ApplicationSpecificOrderedItemListCollectionId.browserRecentlyVisited, id: itemId.rawValue)
    } else {
        return .complete()
    }
}

func clearRecentlyVisitedLinks(engine: PhnogramEngine) -> Signal<Never, NoError> {
    return engine.orderedLists.clear(collectionId: ApplicationSpecificOrderedItemListCollectionId.browserRecentlyVisited)
}

func recentlyVisitedLinks(engine: PhnogramEngine) -> Signal<[PhnogramMediaWebpage], NoError> {
    return engine.data.subscribe(PhnogramEngine.EngineData.Item.OrderedLists.ListItems(collectionId: ApplicationSpecificOrderedItemListCollectionId.browserRecentlyVisited))
    |> map { items -> [PhnogramMediaWebpage] in
        var result: [PhnogramMediaWebpage] = []
        for item in items {
            if let link = item.contents.get(RecentVisitedLinkItem.self) {
                result.append(link.webPage)
            }
        }
        return result
    }
}
