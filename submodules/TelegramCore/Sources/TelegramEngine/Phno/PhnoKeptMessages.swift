import Foundation
import Postbox
import SwiftSignalKit
import MtProtoKit
internal import TelegramApi

/// The messages people keep in a chat whose messages disappear. The server sends a kept message without its timer, so only this
/// list tells that it can be let go again.
final class PhnoKeptMessages {
    static let shared = PhnoKeptMessages()
    
    private struct Key: Hashable {
        let accountPeerId: PeerId
        let peerId: PeerId
    }
    
    private let ids = Atomic<[Key: Set<Int32>]>(value: [:])
    private let timerChanges = ValuePipe<Key>()
    
    func messageIds(accountPeerId: PeerId, peerId: PeerId) -> Set<Int32> {
        return self.ids.with { $0[Key(accountPeerId: accountPeerId, peerId: peerId)] ?? Set() }
    }
    
    func update(accountPeerId: PeerId, peerId: PeerId, _ change: (Set<Int32>) -> Set<Int32>) {
        let key = Key(accountPeerId: accountPeerId, peerId: peerId)
        let _ = self.ids.modify { current in
            var current = current
            current[key] = change(current[key] ?? Set())
            return current
        }
    }
    
    /// An edit took a message's timer away or gave it back: somebody kept the message or let it go.
    func timerChanged(accountPeerId: PeerId, peerId: PeerId) {
        self.timerChanges.putNext(Key(accountPeerId: accountPeerId, peerId: peerId))
    }
    
    func timerChanges(accountPeerId: PeerId, peerId: PeerId) -> Signal<Void, NoError> {
        let key = Key(accountPeerId: accountPeerId, peerId: peerId)
        return self.timerChanges.signal()
        |> filter { $0 == key }
        |> map { _ in Void() }
    }
}

/// What an edit does to the timer of a message. The server starts the timer again when a message is let go, but the edit has
/// only its length: counted from the day of the message it may be over, and the phone would delete the message at once.
func phnoApplyTimerEdit(accountPeerId: PeerId, previous: Message, updated: StoreMessage) -> StoreMessage {
    guard previous.id.peerId.namespace == Namespaces.Peer.CloudUser else {
        return updated
    }
    let hadTimer = previous.attributes.contains(where: { $0 is AutoremoveTimeoutMessageAttribute })
    let timer = updated.attributes.first(where: { $0 is AutoremoveTimeoutMessageAttribute }) as? AutoremoveTimeoutMessageAttribute
    guard hadTimer != (timer != nil) else {
        return updated
    }
    PhnoKeptMessages.shared.timerChanged(accountPeerId: accountPeerId, peerId: previous.id.peerId)
    let now = Int32(CFAbsoluteTimeGetCurrent() + NSTimeIntervalSince1970)
    guard let timer, let beginTime = timer.countdownBeginTime, autoremoveExpiryTimestamp(countdownBeginTime: beginTime, timeout: timer.timeout) <= now else {
        return updated
    }
    return updated.withUpdatedAttributes(updated.attributes.map { attribute in
        return attribute is AutoremoveTimeoutMessageAttribute ? AutoremoveTimeoutMessageAttribute(timeout: timer.timeout, countdownBeginTime: now) : attribute
    })
}

public extension PhnogramEngine.Phno {
    /// The ids known so far. `refreshKeptMessages` reads them from the server.
    func keptMessageIds(peerId: EnginePeer.Id) -> Set<Int32> {
        return PhnoKeptMessages.shared.messageIds(accountPeerId: self.account.peerId, peerId: peerId)
    }
    
    /// Reads the kept messages of a chat now and whenever a message loses its timer or gets it back, until disposed.
    func refreshKeptMessages(peerId: EnginePeer.Id) -> Signal<Never, NoError> {
        let accountPeerId = self.account.peerId
        let load = self.inputPeer(peerId)
        |> mapToSignal { inputPeer -> Signal<[Int32], PhnoError> in
            return self.request(Api.functions.phno.getKeptMessages(peer: inputPeer))
        }
        |> map(Optional.init)
        |> `catch` { _ -> Signal<[Int32]?, NoError> in
            return .single(nil)
        }
        let refreshes: Signal<Void, NoError> = .single(Void())
        |> then(PhnoKeptMessages.shared.timerChanges(accountPeerId: accountPeerId, peerId: peerId))
        return refreshes
        |> mapToSignal { _ -> Signal<Never, NoError> in
            return load
            |> beforeNext { ids in
                if let ids {
                    PhnoKeptMessages.shared.update(accountPeerId: accountPeerId, peerId: peerId, { _ in Set(ids) })
                }
            }
            |> ignoreValues
        }
    }
    
    /// Keeps the messages of one chat, or starts their timers again.
    func setMessagesKept(messageIds: [EngineMessage.Id], isKept: Bool) -> Signal<Never, PhnoError> {
        guard let peerId = messageIds.first?.peerId else {
            return .complete()
        }
        let accountPeerId = self.account.peerId
        return self.inputPeer(peerId)
        |> mapToSignal { inputPeer -> Signal<Never, PhnoError> in
            var result: Signal<Never, PhnoError> = .complete()
            for messageId in messageIds {
                result = result
                |> then(self.requestUpdates(Api.functions.phno.keepMessage(peer: inputPeer, id: messageId.id, keep: isKept ? .boolTrue : .boolFalse)))
                |> afterCompleted {
                    PhnoKeptMessages.shared.update(accountPeerId: accountPeerId, peerId: peerId, { ids in
                        return isKept ? ids.union([messageId.id]) : ids.subtracting([messageId.id])
                    })
                }
            }
            return result
        }
    }
    
    /// The server unpins the message when the time is up.
    func setPinDuration(messageId: EngineMessage.Id, seconds: Int32) -> Signal<Never, PhnoError> {
        let network = self.account.network
        return self.inputPeer(messageId.peerId)
        |> mapToSignal { inputPeer -> Signal<Never, PhnoError> in
            let until = network.getApproximateRemoteTimestamp() + seconds
            return self.request(Api.functions.phno.setPinExpiry(peer: inputPeer, id: messageId.id, until: until))
            |> ignoreValues
        }
    }
}
