import Foundation
import Postbox
import SwiftSignalKit
import MtProtoKit
internal import TelegramApi

/// Seconds between two questions to the server, on both sides of the waiting room.
private let pollInterval = 3.0
/// Seconds somebody waits before the server drops the request.
private let waitingTimeout: Int32 = 300

/// While it is on, people who join by link wait until a host lets them in.
public struct PhnoCallWaitingRoom: Equatable {
    public var isEnabled: Bool
    public var peers: [EnginePeer]
}

public extension PhnogramEngine.Phno {
    /// Asks until it is decided, first after three seconds. Dispose it to stop waiting.
    func callAdmission(reference: InternalGroupCallReference) -> Signal<PhnoCallAdmission, NoError> {
        let check = self.request(Api.functions.phno.checkGroupCallAdmission(call: reference.apiInputGroupCall))
        |> map { result -> PhnoCallAdmission? in
            if case .boolTrue = result {
                return .admitted
            }
            return nil
        }
        |> `catch` { error -> Signal<PhnoCallAdmission?, NoError> in
            return .single(PhnoCallAdmission(errorCode: error.code))
        }
        |> delay(pollInterval, queue: .concurrentDefaultQueue())
        return check
        |> mapToSignal { admission -> Signal<PhnoCallAdmission, NoError> in
            guard let admission else {
                return .complete()
            }
            return .single(admission)
        }
        |> restart
        |> take(1)
    }
    
    /// Follows the room: now, whenever the call changes, and every three seconds.
    func callWaitingRoom(callId: Int64, reference: InternalGroupCallReference) -> Signal<Result<PhnoCallWaitingRoom, PhnoError>, NoError> {
        let load = self.loadCallWaitingRoom(reference: reference)
        |> map { room -> Result<PhnoCallWaitingRoom, PhnoError> in
            return .success(room)
        }
        |> `catch` { error -> Signal<Result<PhnoCallWaitingRoom, PhnoError>, NoError> in
            return .single(.failure(error))
        }
        let pause = Signal<Result<PhnoCallWaitingRoom, PhnoError>, NoError>.complete()
        |> delay(pollInterval, queue: .concurrentDefaultQueue())
        let repeated = load
        |> then(pause)
        |> restart
        
        let changes = self.account.stateManager.groupCallParticipantUpdates
        |> filter { updates -> Bool in
            return updates.contains(where: { id, update in
                if id == callId, case .call = update {
                    return true
                }
                return false
            })
        }
        |> map { _ -> Void in
            return Void()
        }
        return Signal<Void, NoError>.single(Void())
        |> then(changes)
        |> mapToSignal { _ -> Signal<Result<PhnoCallWaitingRoom, PhnoError>, NoError> in
            return repeated
        }
    }
    
    /// Turning it off lets in everybody who waits.
    func setCallWaitingRoom(reference: InternalGroupCallReference, isEnabled: Bool) -> Signal<Never, PhnoError> {
        return self.requestUpdates(Api.functions.phno.setGroupCallWaitingRoom(call: reference.apiInputGroupCall, enabled: isEnabled ? .boolTrue : .boolFalse, timeout: waitingTimeout))
    }
    
    func resolveCallJoinRequest(reference: InternalGroupCallReference, peerId: EnginePeer.Id, isAdmitted: Bool) -> Signal<Never, PhnoError> {
        return self.inputUser(peerId)
        |> mapToSignal { inputUser -> Signal<Api.Bool, PhnoError> in
            return self.request(Api.functions.phno.resolveGroupCallJoinRequest(call: reference.apiInputGroupCall, userId: inputUser, approve: isAdmitted ? .boolTrue : .boolFalse))
        }
        |> `catch` { error -> Signal<Api.Bool, PhnoError> in
            // Another host was faster, or the time ran out. The list shows it.
            return error.code == "GROUPCALL_JOIN_MISSING" ? .single(.boolTrue) : .fail(error)
        }
        |> ignoreValues
    }
}

private extension PhnogramEngine.Phno {
    func loadCallWaitingRoom(reference: InternalGroupCallReference) -> Signal<PhnoCallWaitingRoom, PhnoError> {
        let account = self.account
        return self.request(Api.functions.phno.getGroupCallJoinRequests(call: reference.apiInputGroupCall))
        |> mapToSignal { result -> Signal<PhnoCallWaitingRoom, PhnoError> in
            switch result {
            case let .groupCallJoinRequests(data):
                var isEnabled = false
                if case .boolTrue = data.enabled {
                    isEnabled = true
                }
                let peerIds = data.requests.map { request -> PeerId in
                    switch request {
                    case let .groupCallJoinRequest(requestData):
                        return phnoUserId(requestData.userId)
                    }
                }
                return account.postbox.transaction { transaction -> PhnoCallWaitingRoom in
                    updatePeers(transaction: transaction, accountPeerId: account.peerId, peers: AccumulatedPeers(users: data.users))
                    return PhnoCallWaitingRoom(isEnabled: isEnabled, peers: peerIds.compactMap { transaction.getPeer($0).flatMap(EnginePeer.init) })
                }
                |> castError(PhnoError.self)
            }
        }
    }
}
