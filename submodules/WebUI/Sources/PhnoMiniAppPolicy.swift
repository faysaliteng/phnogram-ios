import Foundation

/// Phnogram: Apple's guideline 4.7.2 lets a Mini App reach the phone only with Apple's permission. Until we have it a Mini
/// App gets its buttons, colours and popups; everything here gets the answer of a phone that does not have the feature.
/// A page can still keep things in its own web storage and with its bot.
/// Setting the emoji status asks each time and stays; the lasting access to it does not.
/// With the permission, set this to true and ask on every use: guideline 4.7.3 does not allow a remembered "yes".
let phnoMiniAppsUsePhoneFeatures = false

/// The answer to a Mini App's request for a phone feature. Nil when the request is not one.
func phnoPhoneFeatureRefusal(eventName: String, requestId: String?) -> (name: String, data: [String: Any])? {
    var request: [String: Any] = [:]
    if let requestId {
        request["req_id"] = requestId
    }
    let unsupported = request.merging(["error": "UNSUPPORTED"], uniquingKeysWith: { _, new in new })
    
    switch eventName {
    case "web_app_check_location":
        return ("location_checked", ["available": false])
    case "web_app_request_location", "web_app_open_location_settings":
        return ("location_requested", ["available": false])
    case "web_app_biometry_get_info", "web_app_biometry_request_access", "web_app_biometry_open_settings":
        return ("biometry_info_received", ["available": false])
    case "web_app_biometry_request_auth":
        return ("biometry_auth_requested", ["status": "failed"])
    case "web_app_biometry_update_token":
        return ("biometry_token_updated", ["status": "failed"])
    case "web_app_start_accelerometer":
        return ("accelerometer_failed", unsupported)
    case "web_app_start_device_orientation":
        return ("device_orientation_failed", unsupported)
    case "web_app_start_gyroscope":
        return ("gyroscope_failed", unsupported)
    case "web_app_open_scan_qr_popup":
        return ("scan_qr_popup_closed", [:])
    case "web_app_read_text_from_clipboard":
        return ("clipboard_text_received", request)
    case "web_app_request_emoji_status_access":
        return ("emoji_status_access_requested", ["status": "cancelled"])
    case "web_app_secure_storage_save_key", "web_app_secure_storage_get_key", "web_app_secure_storage_restore_key", "web_app_secure_storage_clear":
        return ("secure_storage_failed", unsupported)
    case "web_app_device_storage_save_key", "web_app_device_storage_get_key", "web_app_device_storage_clear":
        return ("device_storage_failed", unsupported)
    default:
        return nil
    }
}
