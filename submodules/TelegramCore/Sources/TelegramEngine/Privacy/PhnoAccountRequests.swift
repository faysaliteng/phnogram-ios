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
    /// One copy a week.
    case tooSoon
    /// The account has a 2-step password and this is not it.
    case invalidPassword
    case generic
}

/// What the person asked the server to do without. Kept on the server, so that it holds on every device.
public struct PhnoLinkSettings: Equatable {
    public var arePreviewsOff: Bool
    public var areSuggestionsPersonal: Bool
}

public enum PhnoSettingError {
    case generic
}

/// The first Phnogram API layer with `orderDataExport`.
public let phnoDataExportApiLayer: Double = 21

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

/// The password is only needed when the account has one; the server says so with `invalidPassword`.
func _internal_phnoOrderDataExport(account: Account, password: String?) -> Signal<Never, PhnoDataExportError> {
    let network = account.network
    let check: Signal<Api.InputCheckPasswordSRP?, PhnoDataExportError>
    if let password {
        check = _internal_twoStepAuthData(network)
        |> mapError { error -> PhnoDataExportError in
            return error.errorDescription.hasPrefix("FLOOD_WAIT") ? .tooSoon : .generic
        }
        |> mapToSignal { authData -> Signal<Api.InputCheckPasswordSRP?, PhnoDataExportError> in
            guard let derivation = authData.currentPasswordDerivation, let srpSessionData = authData.srpSessionData else {
                return .single(nil)
            }
            guard let result = passwordKDF(encryptionProvider: network.encryptionProvider, keychain: network.context.keychain, password: password, derivation: derivation, srpSessionData: srpSessionData) else {
                return .fail(.generic)
            }
            return .single(.inputCheckPasswordSRP(.init(srpId: result.id, A: Buffer(data: result.A), M1: Buffer(data: result.M1))))
        }
    } else {
        check = .single(nil)
    }
    return check
    |> mapToSignal { password -> Signal<Never, PhnoDataExportError> in
        return network.request(Api.functions.phno.orderDataExport(flags: password == nil ? 0 : 1 << 0, password: password), automaticFloodWait: false)
        |> mapError { error -> PhnoDataExportError in
            if error.errorDescription.hasPrefix("FLOOD_WAIT") {
                return .tooSoon
            } else if error.errorDescription == "PASSWORD_HASH_INVALID" {
                return .invalidPassword
            }
            return .generic
        }
        |> ignoreValues
    }
}

/// nil when the server does not say.
func _internal_phnoLinkSettings(account: Account) -> Signal<PhnoLinkSettings?, NoError> {
    return combineLatest(
        account.network.request(Api.functions.phno.getLinkPreviewsDisabled()),
        account.network.request(Api.functions.phno.getPersonalChannelRecommendations())
    )
    |> map { previewsOff, personal -> PhnoLinkSettings? in
        return PhnoLinkSettings(arePreviewsOff: previewsOff.isTrue, areSuggestionsPersonal: personal.isTrue)
    }
    |> `catch` { _ -> Signal<PhnoLinkSettings?, NoError> in
        return .single(nil)
    }
}

func _internal_phnoSetLinkPreviewsOff(account: Account, isOff: Bool) -> Signal<Never, PhnoSettingError> {
    return account.network.request(Api.functions.phno.setLinkPreviewsDisabled(disabled: isOff ? .boolTrue : .boolFalse))
    |> mapError { _ -> PhnoSettingError in
        return .generic
    }
    |> ignoreValues
}

func _internal_phnoSetPersonalSuggestions(account: Account, isOn: Bool) -> Signal<Never, PhnoSettingError> {
    return account.network.request(Api.functions.phno.setPersonalChannelRecommendations(enabled: isOn ? .boolTrue : .boolFalse))
    |> mapError { _ -> PhnoSettingError in
        return .generic
    }
    |> ignoreValues
}

private extension Api.Bool {
    var isTrue: Bool {
        if case .boolTrue = self {
            return true
        }
        return false
    }
}
