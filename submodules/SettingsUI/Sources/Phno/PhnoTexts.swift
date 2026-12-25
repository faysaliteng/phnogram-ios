import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import TelegramStringFormatting
import PresentationDataUtils
import AccountContext

/// Words for a refusal of the server.
public func phnoErrorText(_ error: PhnoError, strings: PresentationStrings) -> String {
    switch error.code {
    case "PAYMENT_REMINDER_TOO_SOON":
        return strings.PhnoError_ReminderTooSoon
    case "PAYMENT_REQUEST_CLOSED", "SPLIT_PAYMENT_CLOSED":
        return strings.PhnoError_RequestClosed
    case "ORDER_STATUS_FORBIDDEN":
        return strings.PhnoError_OrderClosed
    case "PRICE_CHANGED":
        return strings.PhnoError_PriceChanged
    case "PRODUCTS_TOO_MUCH":
        return strings.PhnoError_ProductsTooMany
    case "CURRENCY_MISMATCH":
        return strings.PhnoCart_MixedCurrencies
    case "PRODUCT_ID_INVALID":
        return strings.PhnoProduct_Unavailable
    case "ORDER_ID_INVALID":
        return strings.PhnoOrder_Unavailable
    case "PAYMENT_REQUEST_INVALID", "PAYMENT_REQUEST_FORBIDDEN":
        return strings.PhnoPayRequest_Unavailable
    case "SPLIT_PAYMENT_INVALID", "SPLIT_PAYMENT_FORBIDDEN", "USER_NOT_PARTICIPANT":
        return strings.PhnoSplit_Unavailable
    case "EVENT_INVALID":
        return strings.PhnoEvent_Unavailable
    case "ORDER_INVALID":
        return strings.PhnoCart_TooMany("\(PhnoCart.maxProducts)").string
    case "PAYMENT_METHODS_INVALID":
        return strings.PhnoShop_MethodTooLong("\(phnoMaxPaymentMethodLength)").string
    case "NOTE_INVALID", "ORDER_NOTE_INVALID", "MESSAGE_TOO_LONG", "MEDIA_CAPTION_TOO_LONG":
        return strings.PhnoError_TextTooLong
    case "EVENT_DATE_INVALID":
        return strings.PhnoEvent_DateInvalid
    case "USERS_INVALID":
        return strings.PhnoSplit_TooMany("\(phnoMaxSplitShares)").string
    case "CHAT_WRITE_FORBIDDEN", "USER_BANNED_IN_CHANNEL", "CHAT_SEND_PLAIN_FORBIDDEN", "CHAT_ADMIN_REQUIRED", "CHAT_GUEST_SEND_FORBIDDEN":
        return strings.Conversation_RestrictedText
    case "CHAT_SEND_PHOTOS_FORBIDDEN", "CHAT_SEND_MEDIA_FORBIDDEN":
        return strings.Conversation_RestrictedMedia
    case "YOU_BLOCKED_USER":
        return strings.PhnoError_YouBlocked
    case "USER_IS_BLOCKED", "PRIVACY_PREMIUM_REQUIRED", "INPUT_USER_DEACTIVATED":
        return strings.PhnoError_CannotWrite
    case "CODE_INVALID":
        return strings.PhnoChatLock_WrongCode
    case "EMAIL_VERIFY_EXPIRED":
        return strings.Login_CodeExpiredError
    case "EMAIL_NOT_SETUP", "EMAIL_NOT_ALLOWED":
        return strings.PhnoChatLock_NoEmail
    case "PRODUCT_TITLE_INVALID":
        return strings.PhnoProduct_TitleMissing
    case "PRODUCT_PRICE_INVALID", "AMOUNT_INVALID":
        return strings.PhnoProduct_PriceInvalid
    case "TITLE_INVALID":
        return strings.PhnoError_NameMissing
    case "USERS_TOO_MUCH":
        return strings.PhnoBroadcast_PeopleInvalid("\(phnoMaxBroadcastListPeople)").string
    case "BROADCAST_LISTS_TOO_MUCH":
        return strings.PhnoError_ListsTooMany
    case "BROADCAST_LIST_INVALID":
        return strings.PhnoBroadcast_Gone
    case "CAMPAIGN_AUDIENCE_EMPTY":
        return strings.PhnoError_CampaignNobody
    case "CAMPAIGN_AUDIENCE_INVALID", "FILTER_ID_INVALID":
        return strings.PhnoCampaign_AudienceMissing
    case "CAMPAIGNS_TOO_MUCH":
        return strings.PhnoError_CampaignsTooMany
    case "CAMPAIGN_ID_INVALID":
        return strings.PhnoCampaign_Gone
    case "CHIP_INVALID", "CHIPS_TOO_MUCH":
        return strings.PhnoChips_Invalid
    case "PREMIUM_ACCOUNT_REQUIRED":
        return strings.PhnoBusiness_NeedPlan
    case "STICKER_FILE_INVALID":
        return strings.PhnoSticker_MakeFailed
    case "STICKER_EMOJI_INVALID":
        return strings.PhnoSticker_EmojiInvalid
    case "STICKERSET_INVALID":
        return strings.PhnoSticker_PackGone
    case "GROUPCALL_ADMIN_REQUIRED":
        return strings.PhnoError_AdminNeeded
    case "GROUPCALL_INVALID":
        return strings.PhnoCall_Ended
    case "URL_INVALID":
        return strings.PhnoProduct_LinkInvalid
    default:
        return phnoWaitOrPriceText(error, strings: strings) ?? strings.Login_UnknownError
    }
}

/// Refusals that end in a number: seconds to wait, or the price of a message.
private func phnoWaitOrPriceText(_ error: PhnoError, strings: PresentationStrings) -> String? {
    if error.code.hasPrefix("SLOWMODE_WAIT_"), let seconds = Int32(error.code.dropFirst("SLOWMODE_WAIT_".count)) {
        return strings.Chat_SlowmodeTooltip(stringForDuration(seconds)).string
    } else if error.code.hasPrefix("FLOOD_WAIT") {
        return strings.Conversation_SendMessageErrorTooFast
    } else if error.code.hasPrefix("ALLOW_PAYMENT_REQUIRED") {
        return strings.PhnoError_PaidMessages
    } else if let seconds = PhnoChatLockRules.resetWait(errorCode: error.code) {
        return strings.PhnoChatLock_ResetWait(stringForDuration(seconds)).string
    }
    return nil
}

public func phnoErrorAlert(context: AccountContext, error: PhnoError) -> ViewController {
    let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
    return phnoTextAlert(context: context, text: phnoErrorText(error, strings: strings))
}

func phnoTextAlert(context: AccountContext, text: String) -> ViewController {
    let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
    return textAlertController(context: context, title: nil, text: text, actions: [TextAlertAction(type: .defaultAction, title: strings.Common_OK, action: {})])
}

typealias PhnoSheetItem = (title: String, isDestructive: Bool, action: () -> Void)

func phnoActionSheet(context: AccountContext, title: String, items: [PhnoSheetItem]) -> ViewController {
    let presentationData = context.sharedContext.currentPresentationData.with { $0 }
    let sheet = ActionSheetController(presentationData: presentationData)
    let dismiss: () -> Void = { [weak sheet] in
        sheet?.dismissAnimated()
    }
    var sheetItems: [ActionSheetItem] = [ActionSheetTextItem(title: title)]
    for item in items {
        sheetItems.append(ActionSheetButtonItem(title: item.title, color: item.isDestructive ? .destructive : .accent, action: {
            dismiss()
            item.action()
        }))
    }
    sheet.setItemGroups([
        ActionSheetItemGroup(items: sheetItems),
        ActionSheetItemGroup(items: [ActionSheetButtonItem(title: presentationData.strings.Common_Cancel, color: .accent, font: .bold, action: dismiss)])
    ])
    return sheet
}

/// The links the server takes: http or https with something behind it.
func phnoIsWebLink(_ text: String) -> Bool {
    guard let url = URL(string: text), let scheme = url.scheme?.lowercased() else {
        return false
    }
    return (scheme == "https" || scheme == "http") && !(url.host ?? "").isEmpty
}

/// Asks before it opens a link that a seller wrote. Payments happen there, outside this app.
public func phnoOpenLink(context: AccountContext, url: String) {
    guard phnoIsWebLink(url) else {
        return
    }
    let presentationData = context.sharedContext.currentPresentationData.with { $0 }
    let strings = presentationData.strings
    context.sharedContext.presentGlobalController(textAlertController(context: context, title: nil, text: strings.Generic_OpenHiddenLinkAlert(url).string, actions: [
        TextAlertAction(type: .genericAction, title: strings.Common_No, action: {}),
        TextAlertAction(type: .defaultAction, title: strings.Common_Yes, action: {
            context.sharedContext.openExternalUrl(context: context, urlContext: .generic, url: url, forceExternal: true, presentationData: presentationData, navigationController: nil, dismissInput: {})
        })
    ]), nil)
}

func phnoApiLayer(context: AccountContext) -> Double {
    return context.currentAppConfiguration.with { $0 }.data?["phno_api_layer"] as? Double ?? 0
}
