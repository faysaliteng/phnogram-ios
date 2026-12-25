import Foundation
import Postbox
import SwiftSignalKit
import MtProtoKit
internal import TelegramApi

public struct PhnoEvent: Equatable {
    public enum Response: Int32 {
        case noAnswer = 0
        case going = 1
        case maybe = 2
        case declined = 3
    }
    
    public let id: Int64
    public let title: String
    public let description: String
    public let startDate: Int32
    public let endDate: Int32?
    public let place: String?
    public let callLink: String?
    public let myResponse: Response
    public let goingIds: [EnginePeer.Id]
    public let maybeIds: [EnginePeer.Id]
    public let declinedIds: [EnginePeer.Id]
    
    init(apiEvent: Api.phno.Event) {
        switch apiEvent {
        case let .event(data):
            self.id = data.id
            self.title = data.title
            self.description = data.description
            self.startDate = data.startDate
            self.endDate = data.endDate
            self.place = data.place
            self.callLink = data.callLink
            self.myResponse = Response(rawValue: data.myResponse) ?? .noAnswer
            self.goingIds = data.going.map(phnoUserId)
            self.maybeIds = data.maybe.map(phnoUserId)
            self.declinedIds = data.declined.map(phnoUserId)
        }
    }
}

public struct PhnoEventDraft {
    public let title: String
    public let description: String
    public let startDate: Int32
    public let endDate: Int32?
    public let place: String?
    public let callLink: String?
    /// One that `uploadPhoto` answered with.
    public let photo: PhnogramMediaImage?
    
    public init(title: String, description: String, startDate: Int32, endDate: Int32?, place: String?, callLink: String?, photo: PhnogramMediaImage?) {
        self.title = title
        self.description = description
        self.startDate = startDate
        self.endDate = endDate
        self.place = place
        self.callLink = callLink
        self.photo = photo
    }
}

public extension PhnogramEngine.Phno {
    func createEvent(peerId: EnginePeer.Id, draft: PhnoEventDraft) -> Signal<Never, PhnoError> {
        var flags: Int32 = 0
        if draft.endDate != nil {
            flags |= 1 << 0
        }
        if draft.place != nil {
            flags |= 1 << 1
        }
        if draft.callLink != nil {
            flags |= 1 << 2
        }
        var photo: Api.InputMedia?
        if let inputPhoto = draft.photo.flatMap(phnoInputPhoto) {
            flags |= 1 << 3
            photo = .inputMediaPhoto(.init(flags: 0, id: inputPhoto, ttlSeconds: nil, video: nil))
        }
        return self.inputPeer(peerId)
        |> mapToSignal { inputPeer -> Signal<Never, PhnoError> in
            return self.requestUpdates(Api.functions.phno.createEvent(flags: flags, peer: inputPeer, title: draft.title, description: draft.description, startDate: draft.startDate, endDate: draft.endDate, place: draft.place, callLink: draft.callLink, photo: photo, randomId: PhnogramEngine.Phno.newRandomId()))
        }
    }
    
    func event(id: Int64) -> Signal<PhnoEvent, PhnoError> {
        return self.request(Api.functions.phno.getEvent(id: id))
        |> map { result -> PhnoEvent in
            return PhnoEvent(apiEvent: result)
        }
    }
    
    /// `.noAnswer` takes the answer back.
    func respondToEvent(id: Int64, response: PhnoEvent.Response) -> Signal<PhnoEvent, PhnoError> {
        let account = self.account
        return self.request(Api.functions.phno.respondEvent(id: id, response: response.rawValue))
        |> map { result -> PhnoEvent in
            let event = PhnoEvent(apiEvent: result)
            phnoCardAnswers.set(account: account, card: PhnoCard(kind: .event, id: event.id), state: .event(event))
            return event
        }
    }
}
