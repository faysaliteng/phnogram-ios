import Foundation
import Postbox
import SwiftSignalKit
internal import TelegramApi
import MtProtoKit
#if os(iOS)
import UIKit
#endif
import CoreServices

public enum WebpagePreviewResult: Equatable {
    public struct Result: Equatable {
        public var webpage: PhnogramMediaWebpage
        public var sourceUrl: String
    }
    
    case progress
    case result(Result?)
}
#if os(macOS)
private typealias UIImage = NSImage
#endif


public func webpagePreview(account: Account, urls: [String], webpageId: MediaId? = nil, forPeerId: PeerId? = nil) -> Signal<WebpagePreviewResult, NoError> {
    return webpagePreviewWithProgress(account: account, urls: urls, webpageId: webpageId, forPeerId: forPeerId)
    |> mapToSignal { next -> Signal<WebpagePreviewResult, NoError> in
        if case let .result(result) = next {
            return .single(.result(result))
        } else {
            return .single(.progress)
        }
    }
}

public enum WebpagePreviewWithProgressResult {
    case result(WebpagePreviewResult.Result?)
    case progress(Float)
}

public func webpagePreviewWithProgress(account: Account, urls: [String], webpageId: MediaId? = nil, forPeerId: PeerId? = nil) -> Signal<WebpagePreviewWithProgressResult, NoError> {
    return account.postbox.transaction { transaction -> Signal<WebpagePreviewWithProgressResult, NoError> in
        if let webpageId = webpageId, let webpage = transaction.getMedia(webpageId) as? PhnogramMediaWebpage, let url = webpage.content.url {
            var sourceUrl = url
            if urls.count == 1 {
                sourceUrl = urls[0]
            }
            return .single(.result(WebpagePreviewResult.Result(webpage: webpage, sourceUrl: sourceUrl)))
        } else {
            // Phnogram: every preview comes from our server. For links to a few sites in secret chats, upstream asked those sites from the phone.
            return account.network.requestWithAdditionalInfo(Api.functions.messages.getWebPagePreview(flags: 0, message: urls.joined(separator: " "), entities: nil), info: .progress)
            |> `catch` { _ -> Signal<NetworkRequestResult<Api.messages.WebPagePreview>, NoError> in
                return .single(.result(.webPagePreview(.init(media: .messageMediaEmpty, chats: [], users: []))))
            }
            |> mapToSignal { result -> Signal<WebpagePreviewWithProgressResult, NoError> in
                switch result {
                case .acknowledged:
                    return .complete()
                case let .progress(progress, packetSize):
                    if packetSize > 1024 {
                        return .single(.progress(progress))
                    } else {
                        return .complete()
                    }
                case let .result(result):
                    if case let .webPagePreview(webPagePreviewData) = result, let preCachedResources = webPagePreviewData.media.preCachedResources {
                        for (resource, data) in preCachedResources {
                            account.postbox.mediaBox.storeResourceData(resource.id, data: data)
                        }
                    }
                    switch result {
                    case let .webPagePreview(webPagePreviewData):
                        let (media, chats, users) = (webPagePreviewData.media, webPagePreviewData.chats, webPagePreviewData.users)
                        switch media {
                        case let .messageMediaWebPage(messageMediaWebPageData):
                            let webpage = messageMediaWebPageData.webpage
                            return account.postbox.transaction { transaction -> Signal<WebpagePreviewWithProgressResult, NoError> in
                                let peers = AccumulatedPeers(chats: chats, users: users)
                                updatePeers(transaction: transaction, accountPeerId: account.peerId, peers: peers)
                                
                                if let media = phnogramMediaWebpageFromApiWebpage(webpage), let url = media.content.url {
                                    if case .Loaded = media.content {
                                        return .single(.result(WebpagePreviewResult.Result(webpage: media, sourceUrl: url)))
                                    } else {
                                        return .single(.result(WebpagePreviewResult.Result(webpage: media, sourceUrl: url)))
                                        |> then(
                                            account.stateManager.updatedWebpage(media.webpageId)
                                            |> take(1)
                                            |> map { next -> WebpagePreviewWithProgressResult in
                                                if let next, let url = next.content.url {
                                                    return .result(WebpagePreviewResult.Result(webpage: next, sourceUrl: url))
                                                } else {
                                                    return .result(nil)
                                                }
                                            }
                                        )
                                    }
                                } else {
                                    return .single(.result(nil))
                                }
                            }
                            |> switchToLatest
                        default:
                            return .single(.result(nil))
                        }
                    }
                }
            }
        }
    }
    |> switchToLatest
}

public func actualizedWebpage(account: Account, webpage: PhnogramMediaWebpage) -> Signal<PhnogramMediaWebpage, NoError> {
    if case let .Loaded(content) = webpage.content {
        return account.network.request(Api.functions.messages.getWebPage(url: content.url, hash: content.hash))
        |> map(Optional.init)
        |> `catch` { _ -> Signal<Api.messages.WebPage?, NoError> in
            return .single(nil)
        }
        |> mapToSignal { result -> Signal<PhnogramMediaWebpage, NoError> in
            if let result = result {
                return account.postbox.transaction { transaction -> Signal<PhnogramMediaWebpage, NoError> in
                    switch result {
                    case let .webPage(webPageData):
                        let (apiWebpage, chats, users) = (webPageData.webpage, webPageData.chats, webPageData.users)
                        let parsedPeers = AccumulatedPeers(transaction: transaction, chats: chats, users: users)
                        updatePeers(transaction: transaction, accountPeerId: account.peerId, peers: parsedPeers)

                        if let updatedWebpage = phnogramMediaWebpageFromApiWebpage(apiWebpage), case .Loaded = updatedWebpage.content, updatedWebpage.webpageId == webpage.webpageId {
                            return .single(updatedWebpage)
                        } else if case let .webPageNotModified(webPageNotModifiedData) = apiWebpage, let views = webPageNotModifiedData.cachedPageViews, case let .Loaded(content) = webpage.content {
                            let updatedContent: PhnogramMediaWebpageContent = .Loaded(PhnogramMediaWebpageLoadedContent(
                                url: content.url,
                                displayUrl: content.displayUrl,
                                hash: content.hash,
                                type: content.type,
                                websiteName: content.websiteName,
                                title: content.title,
                                text: content.text,
                                embedUrl: content.embedUrl,
                                embedType: content.embedType,
                                embedSize: content.embedSize,
                                duration: content.duration,
                                author: content.author,
                                isMediaLargeByDefault: content.isMediaLargeByDefault,
                                imageIsVideoCover: content.imageIsVideoCover,
                                image: content.image,
                                file: content.file,
                                story: content.story,
                                attributes: content.attributes,
                                instantPage: (content.instantPage?._parse()).flatMap({ InstantPage(blocks: $0.blocks, rawMedia: $0.rawMedia, isComplete: $0.isComplete, rtl: $0.rtl, url: $0.url, views: views) })
                            ))
                            let updatedWebpage = PhnogramMediaWebpage(webpageId: webpage.webpageId, content: updatedContent)
                            updateMessageMedia(transaction: transaction, id: webpage.webpageId, media: updatedWebpage)
                            return .single(updatedWebpage)
                        }
                    }
                    return .complete()
                }
                |> switchToLatest
            } else {
                return .complete()
            }
        }
    } else {
        return .complete()
    }
}

public func updatedRemoteWebpage(postbox: Postbox, network: Network, accountPeerId: EnginePeer.Id, webPage: WebpageReference) -> Signal<PhnogramMediaWebpage?, NoError> {
    if case let .webPage(id, url) = webPage.content {
        return network.request(Api.functions.messages.getWebPage(url: url, hash: 0))
        |> map(Optional.init)
        |> `catch` { _ -> Signal<Api.messages.WebPage?, NoError> in
            return .single(nil)
        }
        |> mapToSignal { result -> Signal<PhnogramMediaWebpage?, NoError> in
            if let result = result, case let .webPage(webPageData) = result, let updatedWebpage = phnogramMediaWebpageFromApiWebpage(webPageData.webpage), case .Loaded = updatedWebpage.content {
                let (chats, users) = (webPageData.chats, webPageData.users)
                if updatedWebpage.webpageId.id == id {
                    return postbox.transaction { transaction -> PhnogramMediaWebpage? in
                        let parsedPeers = AccumulatedPeers(transaction: transaction, chats: chats, users: users)
                        updatePeers(transaction: transaction, accountPeerId: accountPeerId, peers: parsedPeers)
                        if transaction.getMedia(updatedWebpage.webpageId) != nil {
                            updateMessageMedia(transaction: transaction, id: updatedWebpage.webpageId, media: updatedWebpage)
                        }
                        return updatedWebpage
                    }
                } else if id == 0 {
                    return .single(updatedWebpage)
                } else {
                    return .single(nil)
                }
            } else {
                return .single(nil)
            }
        }
    } else {
        return .single(nil)
    }
}
