import Foundation
import SwiftSignalKit
import MtProtoKit
internal import TelegramApi

/// The server changes what protects an account only after the 2-step password was entered on this device in the last minutes.
public enum PhnoPasswordProof {
    /// Asks for the password and tells whether the server accepted it. Set once at launch; called on the main queue.
    public static var ask: ((@escaping (Bool) -> Void) -> Void)?
    
    /// The error of a request the person was already told about, or gave up.
    static let explainedError = "PHNO_EXPLAINED"
    
    static func isExplained(_ error: MTRpcError) -> Bool {
        return error.errorDescription == PhnoPasswordProof.explainedError || error.errorDescription == "FRESH_CHANGE_PHONE_FORBIDDEN"
    }
}

extension Network {
    /// The request; when the server wants the password first, the person enters it and the request is sent once more.
    func requestWithPasswordProof<T>(_ data: (FunctionDescription, Buffer, DeserializeFunctionResponse<T>)) -> Signal<T, MTRpcError> {
        let request: Signal<T, MTRpcError> = self.request(data, automaticFloodWait: false)
        return request
        |> `catch` { error -> Signal<T, MTRpcError> in
            if error.errorDescription.hasPrefix("SESSION_TOO_FRESH_") {
                PhnoNotice.sessionTooFresh.post()
                return .fail(MTRpcError(errorCode: 400, errorDescription: PhnoPasswordProof.explainedError))
            }
            guard error.errorDescription == "PASSWORD_PROOF_NEEDED" || error.errorDescription == "LOGIN_EMAIL_PASSWORD_NEEDED" else {
                return .fail(error)
            }
            let isProven = Signal<Bool, NoError> { subscriber in
                let finish: (Bool) -> Void = { value in
                    subscriber.putNext(value)
                    subscriber.putCompletion()
                }
                Queue.mainQueue().async {
                    if let ask = PhnoPasswordProof.ask {
                        ask(finish)
                    } else {
                        finish(false)
                    }
                }
                return EmptyDisposable
            }
            return isProven
            |> castError(MTRpcError.self)
            |> mapToSignal { isProven -> Signal<T, MTRpcError> in
                if isProven {
                    return request
                }
                return .fail(MTRpcError(errorCode: 400, errorDescription: PhnoPasswordProof.explainedError))
            }
        }
    }
}
