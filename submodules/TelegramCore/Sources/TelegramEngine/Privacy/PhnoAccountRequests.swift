import Foundation
import Postbox
import SwiftSignalKit
import MtProtoKit
internal import TelegramApi

/// The only thing the server learns about a person's age. The values are the server's words.
public enum PhnoAgeRange: String {
    case under13 = "under13"
    case from13To15 = "13_15"
    case from16To17 = "16_17"
    case adult = "18plus"
    
    /// nil when the bounds do not say which range it is, for example 10 to 15.
    public init?(lowerBound: Int?, upperBound: Int?) {
        let lowerBound = lowerBound ?? 0
        if lowerBound >= 18 {
            self = .adult
        } else if lowerBound >= 16 {
            self = .from16To17
        } else if lowerBound >= 13 {
            self = .from13To15
        } else if let upperBound, upperBound <= 13 {
            self = .under13
        } else {
            return nil
        }
    }
}

public enum PhnoDataExportError {
    /// One copy a day.
    case tooSoon
    case generic
}

/// The first Phnogram API layer with `requestDataExport`.
public let phnoDataExportApiLayer: Double = 17

/// Works before there is an account; the server then refuses one to a child under 13.
func _internal_phnoSetAgeRange(network: Network, range: PhnoAgeRange) -> Signal<Void, NoError> {
    // A parent's consent is never claimed: Apple's answer does not say that it was given for this app.
    return network.request(Api.functions.phno.setAgeRange(flags: 0, range: range.rawValue), automaticFloodWait: false)
    |> map { _ -> Void in
    }
    |> `catch` { _ -> Signal<Void, NoError> in
        return .single(Void())
    }
}

func _internal_phnoRequestDataExport(account: Account) -> Signal<Never, PhnoDataExportError> {
    return account.network.request(Api.functions.phno.requestDataExport(), automaticFloodWait: false)
    |> mapError { error -> PhnoDataExportError in
        return error.errorDescription.hasPrefix("FLOOD_WAIT") ? .tooSoon : .generic
    }
    |> ignoreValues
}
