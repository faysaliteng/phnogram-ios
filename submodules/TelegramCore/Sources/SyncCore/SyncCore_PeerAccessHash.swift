import Foundation
import FlatBuffers
import FlatSerialization

public enum PhnogramPeerAccessHash: Hashable {
    case personal(Int64)
    case genericPublic(Int64)
    
    public var value: Int64 {
        switch self {
        case let .personal(personal):
            return personal
        case let .genericPublic(genericPublic):
            return genericPublic
        }
    }
    
    public init(flatBuffersObject: TelegramCore_PhnogramPeerAccessHash) throws {
        switch flatBuffersObject.valueType {
        case .phnogrampeeraccesshashPersonal:
            guard let personal = flatBuffersObject.value(type: TelegramCore_PhnogramPeerAccessHash_Personal.self) else {
                throw FlatBuffersError.missingRequiredField()
            }
            self = .personal(personal.accessHash)
        case .phnogrampeeraccesshashGenericpublic:
            guard let genericPublic = flatBuffersObject.value(type: TelegramCore_PhnogramPeerAccessHash_GenericPublic.self) else {
                throw FlatBuffersError.missingRequiredField()
            }
            self = .genericPublic(genericPublic.accessHash)
        case .none_:
            throw FlatBuffersError.missingRequiredField()
        }
    }
    
    public func encodeToFlatBuffers(builder: inout FlatBufferBuilder) -> Offset {
        let valueType: TelegramCore_PhnogramPeerAccessHash_Value
        let valueOffset: Offset
        
        switch self {
        case let .personal(accessHash):
            valueType = .phnogrampeeraccesshashPersonal
            let start = TelegramCore_PhnogramPeerAccessHash_Personal.startPhnogramPeerAccessHash_Personal(&builder)
            TelegramCore_PhnogramPeerAccessHash_Personal.add(accessHash: accessHash, &builder)
            valueOffset = TelegramCore_PhnogramPeerAccessHash_Personal.endPhnogramPeerAccessHash_Personal(&builder, start: start)
        case let .genericPublic(accessHash):
            valueType = .phnogrampeeraccesshashGenericpublic
            let start = TelegramCore_PhnogramPeerAccessHash_GenericPublic.startPhnogramPeerAccessHash_GenericPublic(&builder)
            TelegramCore_PhnogramPeerAccessHash_GenericPublic.add(accessHash: accessHash, &builder)
            valueOffset = TelegramCore_PhnogramPeerAccessHash_GenericPublic.endPhnogramPeerAccessHash_GenericPublic(&builder, start: start)
        }
        
        let start = TelegramCore_PhnogramPeerAccessHash.startPhnogramPeerAccessHash(&builder)
        TelegramCore_PhnogramPeerAccessHash.add(valueType: valueType, &builder)
        TelegramCore_PhnogramPeerAccessHash.add(value: valueOffset, &builder)
        return TelegramCore_PhnogramPeerAccessHash.endPhnogramPeerAccessHash(&builder, start: start)
    }
}
