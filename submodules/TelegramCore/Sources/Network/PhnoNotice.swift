import Foundation
import MtProtoKit
import SwiftSignalKit

/// Why something was refused, wherever in the app it was asked for.
public enum PhnoNotice {
    /// Purchases of a test version are not real, so none is started.
    case testVersion
    /// The country rules allow no Lunin for this. Nothing was charged.
    case luninsClosedInCountry
    /// This app may not sell it.
    case purchaseUnavailable
    /// A Mini App rated above the person's age.
    case ageRestricted
    /// This device signed in less than a day ago, so it may not change how the account is protected.
    case sessionTooFresh
    case tooManyPasskeys
    /// This device has to be confirmed on another one before it may speak for the account.
    case sessionUnconfirmed
    case limitExceeded
    /// The server said no, without a reason a person can act on.
    case failed
    
    /// Shows the text. Set once at launch; called on the main queue.
    public static var show: ((PhnoNotice) -> Void)?
    
    public func post() {
        Queue.mainQueue().async {
            PhnoNotice.show?(self)
        }
    }
    
    static func post(for error: MTRpcError) {
        if error.errorDescription == "LUNINS_COUNTRY_CLOSED" {
            PhnoNotice.luninsClosedInCountry.post()
        } else if error.errorDescription == "PAYMENT_UNAVAILABLE_IN_APP" {
            PhnoNotice.purchaseUnavailable.post()
        } else if error.errorDescription == "FRESH_CHANGE_PHONE_FORBIDDEN" || error.errorDescription == "FRESH_RESET_AUTHORISATION_FORBIDDEN" {
            PhnoNotice.sessionTooFresh.post()
        } else if error.errorDescription == "PASSKEY_LIMIT_REACHED" {
            PhnoNotice.tooManyPasskeys.post()
        }
    }
    
    /// For requests about the account's protection whose screens have no words for a refusal.
    static func postRefusal(_ error: MTRpcError) {
        let description: String = error.errorDescription ?? ""
        switch description {
        case PhnoPasswordProof.explainedError, "FRESH_CHANGE_PHONE_FORBIDDEN", "FRESH_RESET_AUTHORISATION_FORBIDDEN", "PASSKEY_LIMIT_REACHED":
            // Told already.
            break
        case "SESSION_UNCONFIRMED":
            PhnoNotice.sessionUnconfirmed.post()
        case _ where description.hasPrefix("SESSION_TOO_FRESH_"):
            PhnoNotice.sessionTooFresh.post()
        case _ where description.hasPrefix("FLOOD_WAIT"):
            PhnoNotice.limitExceeded.post()
        default:
            PhnoNotice.failed.post()
        }
    }
}
