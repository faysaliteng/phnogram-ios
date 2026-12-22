import Foundation
import MtProtoKit
import SwiftSignalKit

/// Why something with Stars was refused, wherever in the app it was asked for.
public enum PhnoNotice {
    /// Purchases of a test version are not real, so none is started.
    case testVersion
    /// The country rules allow no Stars for this. Nothing was charged.
    case starsClosedInCountry
    
    /// Shows the text. Set once at launch; called on the main queue.
    public static var show: ((PhnoNotice) -> Void)?
    
    public func post() {
        Queue.mainQueue().async {
            PhnoNotice.show?(self)
        }
    }
    
    static func post(for error: MTRpcError) {
        if error.errorDescription == "STARS_COUNTRY_CLOSED" {
            PhnoNotice.starsClosedInCountry.post()
        }
    }
}
