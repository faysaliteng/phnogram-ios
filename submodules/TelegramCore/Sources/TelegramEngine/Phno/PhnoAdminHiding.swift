import Foundation
import Postbox
import SwiftSignalKit
import MtProtoKit
internal import TelegramApi

/// Whether the current user is hidden as an admin of a supergroup or channel.
public struct PhnoAdminHiding: Equatable {
    public var isHidden: Bool
    /// Members still see them as an ordinary member, because of messages under their own name.
    public var isListed: Bool
    /// The owner lets no other admin hide.
    public var isForbidden: Bool
}

public extension PhnogramEngine.Phno {
    func adminHiding(peerId: EnginePeer.Id) -> Signal<PhnoAdminHiding, PhnoError> {
        return self.inputChannel(peerId)
        |> mapToSignal { channel -> Signal<PhnoAdminHiding, PhnoError> in
            return self.request(Api.functions.phno.getAdminHiding(channel: channel))
            |> map { result -> PhnoAdminHiding in
                switch result {
                case let .adminHiding(data):
                    return PhnoAdminHiding(isHidden: (data.flags & (1 << 0)) != 0, isListed: (data.flags & (1 << 1)) != 0, isForbidden: (data.flags & (1 << 2)) != 0)
                }
            }
        }
    }
    
    func setAdminHidden(peerId: EnginePeer.Id, isHidden: Bool) -> Signal<Never, PhnoError> {
        return self.inputChannel(peerId)
        |> mapToSignal { channel -> Signal<Never, PhnoError> in
            return self.requestUpdates(Api.functions.phno.setAdminHidden(channel: channel, hidden: isHidden ? .boolTrue : .boolFalse))
        }
    }
    
    /// For the owner. Who is hidden already stays hidden.
    func setAdminHidingAllowed(peerId: EnginePeer.Id, isAllowed: Bool) -> Signal<Never, PhnoError> {
        return self.inputChannel(peerId)
        |> mapToSignal { channel -> Signal<Never, PhnoError> in
            return self.requestUpdates(Api.functions.phno.setAdminHidingAllowed(channel: channel, allowed: isAllowed ? .boolTrue : .boolFalse))
        }
    }
}
