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
}
