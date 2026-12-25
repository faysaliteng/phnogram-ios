import Foundation
import Postbox
import SwiftSignalKit
import MtProtoKit
internal import TelegramApi

/// Why the server refused, in its own words ("PRICE_CHANGED"). `phnoErrorText` turns it into text for people.
public struct PhnoError: Error, Equatable {
    public static let generic = PhnoError(code: "")
    
    public let code: String
    
    public init(code: String) {
        self.code = code
    }
    
    /// The thing is gone or not for the current user. Anything else, such as too many requests, may pass.
    var isFinal: Bool {
        return self.code.isEmpty || self.code.hasSuffix("_INVALID") || self.code.hasSuffix("_FORBIDDEN") || self.code == "USER_NOT_PARTICIPANT"
    }
}

public extension PhnogramEngine {
    /// Phnogram's own features: shops, orders, payment requests, split payments and events.
    final class Phno {
        let account: Account
        
        init(account: Account) {
            self.account = account
        }
    }
    
    var phno: Phno {
        return Phno(account: self.account)
    }
}

extension PhnogramEngine.Phno {
    func request<T>(_ data: (FunctionDescription, Buffer, DeserializeFunctionResponse<T>)) -> Signal<T, PhnoError> {
        return self.account.network.request(data, automaticFloodWait: false)
        |> mapError { error -> PhnoError in
            return PhnoError(code: error.errorDescription)
        }
    }
    
    /// For requests that answer with updates.
    func requestUpdates(_ data: (FunctionDescription, Buffer, DeserializeFunctionResponse<Api.Updates>)) -> Signal<Never, PhnoError> {
        let stateManager = self.account.stateManager
        return self.request(data)
        |> mapToSignal { updates -> Signal<Never, PhnoError> in
            stateManager.addUpdates(updates)
            return .complete()
        }
    }
    
    func inputPeer(_ peerId: PeerId) -> Signal<Api.InputPeer, PhnoError> {
        return self.input(peerId, convert: { apiInputPeer($0) })
    }
    
    func inputUser(_ peerId: PeerId) -> Signal<Api.InputUser, PhnoError> {
        return self.input(peerId, convert: { apiInputUser($0) })
    }
    
    func inputChannel(_ peerId: PeerId) -> Signal<Api.InputChannel, PhnoError> {
        return self.input(peerId, convert: { apiInputChannel($0) })
    }
    
    private func input<T>(_ peerId: PeerId, convert: @escaping (Peer) -> T?) -> Signal<T, PhnoError> {
        return self.account.postbox.transaction { transaction -> T? in
            return transaction.getPeer(peerId).flatMap(convert)
        }
        |> castError(PhnoError.self)
        |> mapToSignal { input -> Signal<T, PhnoError> in
            guard let input else {
                return .fail(.generic)
            }
            return .single(input)
        }
    }
    
    static func newRandomId() -> Int64 {
        return Int64.random(in: Int64.min ... Int64.max)
    }
}

func phnoUserId(_ id: Int64) -> PeerId {
    return PeerId(namespace: Namespaces.Peer.CloudUser, id: PeerId.Id._internalFromInt64Value(id))
}
