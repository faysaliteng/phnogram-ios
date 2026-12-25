import Foundation
import Postbox
import SwiftSignalKit
import MtProtoKit
internal import TelegramApi

/// Limits of the server.
public let phnoMaxBusinessChips = 3
public let phnoMaxBroadcastListPeople = 256

/// People who get the same message one by one, each in the private chat.
public struct PhnoBroadcastList: Equatable {
    public let id: Int64
    public let title: String
    public let userIds: [EnginePeer.Id]
    
    init(apiList: Api.phno.BroadcastList) {
        switch apiList {
        case let .broadcastList(data):
            self.id = data.id
            self.title = data.title
            self.userIds = data.users.map(phnoUserId)
        }
    }
}

/// A button above the message field in the customers' chats with a business.
public struct PhnoBusinessChip: Equatable {
    public enum Action: Equatable {
        case catalog
        case link(String)
        case message(String)
    }
    
    public let text: String
    public let action: Action
    
    public init(text: String, action: Action) {
        self.text = text
        self.action = action
    }
    
    /// Nil for a kind of button this app does not know.
    init?(apiChip: Api.phno.BusinessChip) {
        switch apiChip {
        case let .businessChip(data):
            self.text = data.text
            if (data.flags & (1 << 0)) != 0 {
                self.action = .catalog
            } else if let url = data.url {
                self.action = .link(url)
            } else if let message = data.message {
                self.action = .message(message)
            } else {
                return nil
            }
        }
    }
    
    var apiChip: Api.phno.BusinessChip {
        switch self.action {
        case .catalog:
            return .businessChip(.init(flags: 1 << 0, text: self.text, url: nil, message: nil))
        case let .link(url):
            return .businessChip(.init(flags: 1 << 1, text: self.text, url: url, message: nil))
        case let .message(message):
            return .businessChip(.init(flags: 1 << 2, text: self.text, url: nil, message: message))
        }
    }
}

/// An offer sent to many customers, and what became of it.
public struct PhnoCampaign: Equatable {
    public let id: Int64
    public let title: String
    public let message: String
    public let date: Int32
    public let sentCount: Int32
    public let deliveredCount: Int32
    public let readCount: Int32
    public let repliedCount: Int32
    public let stoppedCount: Int32
    public let skippedCount: Int32
    
    init(apiCampaign: Api.phno.Campaign) {
        switch apiCampaign {
        case let .campaign(data):
            self.id = data.id
            self.title = data.title
            self.message = data.message
            self.date = data.date
            self.sentCount = data.total
            self.deliveredCount = data.delivered
            self.readCount = data.read
            self.repliedCount = data.replied
            self.stoppedCount = data.stopped
            self.skippedCount = data.skipped
        }
    }
}

public struct PhnoCampaignRecipient: Equatable {
    public enum Status {
        case sent
        case delivered
        case read
        case replied
        case stopped
    }
    
    public let peer: EnginePeer
    public let status: Status
}

public struct PhnoCampaignInsights: Equatable {
    public let campaign: PhnoCampaign
    /// Without the people whose chats are hidden.
    public let recipients: [PhnoCampaignRecipient]
}

public enum PhnoCampaignAudience: Hashable {
    case list(Int64)
    case folder(Int32)
}

/// Whether the current user gets the offers of a business.
public struct PhnoOffers: Equatable {
    public let businessId: EnginePeer.Id
    public let isStopped: Bool
}

/// The buttons that were read since the app was started, so that a chat does not jump each time it is opened.
private struct PhnoChipsKey: Hashable {
    let accountPeerId: PeerId
    let userId: PeerId
}

private let knownChips = Atomic<[PhnoChipsKey: [PhnoBusinessChip]]>(value: [:])

public extension PhnogramEngine.Phno {
    // MARK: Broadcast lists
    
    func broadcastLists() -> Signal<[PhnoBroadcastList], PhnoError> {
        return self.request(Api.functions.phno.getBroadcastLists())
        |> map { result -> [PhnoBroadcastList] in
            return result.map(PhnoBroadcastList.init(apiList:))
        }
    }
    
    /// `id` is nil for a new list. Who is on the list already may stay on it without an access hash.
    func saveBroadcastList(id: Int64?, title: String, userIds: [EnginePeer.Id]) -> Signal<PhnoBroadcastList, PhnoError> {
        return self.account.postbox.transaction { transaction -> [Api.InputUser] in
            return userIds.map { userId -> Api.InputUser in
                return transaction.getPeer(userId).flatMap(apiInputUser) ?? .inputUser(.init(userId: userId.id._internalGetInt64Value(), accessHash: 0))
            }
        }
        |> castError(PhnoError.self)
        |> mapToSignal { inputUsers -> Signal<PhnoBroadcastList, PhnoError> in
            return self.request(Api.functions.phno.saveBroadcastList(flags: id == nil ? 0 : 1 << 0, id: id, title: title, users: inputUsers))
            |> map { result -> PhnoBroadcastList in
                return PhnoBroadcastList(apiList: result)
            }
        }
    }
    
    func deleteBroadcastList(id: Int64) -> Signal<Never, PhnoError> {
        return self.request(Api.functions.phno.deleteBroadcastList(id: id))
        |> ignoreValues
    }
    
    /// Answers with the number of people who got the message: only those who saved the sender's number.
    func sendBroadcast(listId: Int64, text: String, randomId: Int64) -> Signal<Int, PhnoError> {
        let account = self.account
        return self.request(Api.functions.phno.sendBroadcast(listId: listId, message: text, randomId: randomId))
        |> map { updates -> Int in
            account.stateManager.addUpdates(updates)
            return Set(updates.messageIds.map { $0.peerId }).count
        }
    }
    
    // MARK: Offer campaigns
    
    func campaigns() -> Signal<[PhnoCampaign], PhnoError> {
        return self.request(Api.functions.phno.getCampaigns())
        |> map { result -> [PhnoCampaign] in
            return result.map(PhnoCampaign.init(apiCampaign:))
        }
    }
    
    /// `photo` is one that `uploadPhoto` answered with. With the same `randomId` the server sends nothing twice.
    func sendCampaign(audience: PhnoCampaignAudience, title: String, message: String, photo: PhnogramMediaImage?, randomId: Int64) -> Signal<PhnoCampaign, PhnoError> {
        var flags: Int32 = 0
        var listId: Int64?
        var filterId: Int32?
        switch audience {
        case let .list(id):
            flags |= 1 << 0
            listId = id
        case let .folder(id):
            flags |= 1 << 1
            filterId = id
        }
        var media: Api.InputMedia?
        if let inputPhoto = photo.flatMap(phnoInputPhoto) {
            flags |= 1 << 2
            media = .inputMediaPhoto(.init(flags: 0, id: inputPhoto, ttlSeconds: nil, video: nil))
        }
        return self.request(Api.functions.phno.sendCampaign(flags: flags, listId: listId, filterId: filterId, title: title, message: message, media: media, randomId: randomId))
        |> map { result -> PhnoCampaign in
            return PhnoCampaign(apiCampaign: result)
        }
    }
    
    func campaignInsights(id: Int64) -> Signal<PhnoCampaignInsights, PhnoError> {
        let account = self.account
        return self.request(Api.functions.phno.getCampaignInsights(id: id))
        |> mapToSignal { result -> Signal<PhnoCampaignInsights, PhnoError> in
            switch result {
            case let .campaignInsights(data):
                return account.postbox.transaction { transaction -> PhnoCampaignInsights in
                    updatePeers(transaction: transaction, accountPeerId: account.peerId, peers: AccumulatedPeers(users: data.users))
                    let hiddenChats = phnoHiddenChats(transaction: transaction)
                    let recipients = data.recipients.compactMap { item -> PhnoCampaignRecipient? in
                        switch item {
                        case let .campaignRecipient(recipient):
                            let peerId = phnoUserId(recipient.userId)
                            guard !hiddenChats.contains(peerId), let peer = transaction.getPeer(peerId) else {
                                return nil
                            }
                            return PhnoCampaignRecipient(peer: EnginePeer(peer), status: phnoRecipientStatus(flags: recipient.flags))
                        }
                    }
                    return PhnoCampaignInsights(campaign: PhnoCampaign(apiCampaign: data.campaign), recipients: recipients)
                }
                |> castError(PhnoError.self)
            }
        }
    }
    
    func deleteCampaign(id: Int64) -> Signal<Never, PhnoError> {
        return self.request(Api.functions.phno.deleteCampaign(id: id))
        |> ignoreValues
    }
    
    // MARK: Offers of other businesses
    
    func offers(businessId: EnginePeer.Id) -> Signal<PhnoOffers, PhnoError> {
        // The business sees its own offers too, and the server has no answer for those.
        guard businessId != self.account.peerId else {
            return .single(PhnoOffers(businessId: businessId, isStopped: false))
        }
        return self.inputUser(businessId)
        |> mapToSignal { inputUser -> Signal<PhnoOffers, PhnoError> in
            return self.request(Api.functions.phno.getOffersStopped(userId: inputUser))
            |> map { result -> PhnoOffers in
                if case .boolTrue = result {
                    return PhnoOffers(businessId: businessId, isStopped: true)
                }
                return PhnoOffers(businessId: businessId, isStopped: false)
            }
        }
    }
    
    func setOffersStopped(businessId: EnginePeer.Id, isStopped: Bool) -> Signal<Never, PhnoError> {
        let account = self.account
        return self.inputUser(businessId)
        |> mapToSignal { inputUser -> Signal<Never, PhnoError> in
            return self.request(Api.functions.phno.setOffersStopped(userId: inputUser, stopped: isStopped ? .boolTrue : .boolFalse))
            |> ignoreValues
        }
        |> beforeCompleted {
            phnoCardAnswers.set(account: account, card: PhnoCard(kind: .offers, id: businessId.id._internalGetInt64Value()), state: .offers(PhnoOffers(businessId: businessId, isStopped: isStopped)))
        }
    }
    
    // MARK: Quick buttons
    
    /// First the buttons that are known already, then the current ones.
    func businessChips(userId: EnginePeer.Id) -> Signal<[PhnoBusinessChip], PhnoError> {
        let key = PhnoChipsKey(accountPeerId: self.account.peerId, userId: userId)
        guard let known = knownChips.with({ $0[key] }) else {
            return self.currentBusinessChips(userId: userId)
        }
        return .single(known) |> then(self.currentBusinessChips(userId: userId))
    }
    
    func currentBusinessChips(userId: EnginePeer.Id) -> Signal<[PhnoBusinessChip], PhnoError> {
        let key = PhnoChipsKey(accountPeerId: self.account.peerId, userId: userId)
        return self.inputUser(userId)
        |> mapToSignal { inputUser -> Signal<[PhnoBusinessChip], PhnoError> in
            return self.request(Api.functions.phno.getBusinessChips(userId: inputUser))
            |> map { result -> [PhnoBusinessChip] in
                let chips = result.compactMap(PhnoBusinessChip.init(apiChip:))
                let _ = knownChips.modify { current in
                    var current = current
                    current[key] = chips
                    return current
                }
                return chips
            }
        }
    }
    
    func setBusinessChips(_ chips: [PhnoBusinessChip]) -> Signal<Never, PhnoError> {
        return self.request(Api.functions.phno.setBusinessChips(chips: chips.map { $0.apiChip }))
        |> ignoreValues
    }
}

/// The furthest thing that happened. The flags are delivered, read, replied and stopped.
private func phnoRecipientStatus(flags: Int32) -> PhnoCampaignRecipient.Status {
    if (flags & (1 << 3)) != 0 {
        return .stopped
    } else if (flags & (1 << 2)) != 0 {
        return .replied
    } else if (flags & (1 << 1)) != 0 {
        return .read
    } else if (flags & (1 << 0)) != 0 {
        return .delivered
    }
    return .sent
}
