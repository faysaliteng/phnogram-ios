#if targetEnvironment(simulator)
import Foundation
import Postbox
import SwiftSignalKit

/// Signs a made-up person in on this device only, so that pictures of a signed-in app need no server.
public func phnoSignInMadeUpAccount(accountManager: AccountManager<PhnogramAccountManagerTypes>, account: UnauthorizedAccount) -> Signal<Void, NoError> {
    return account.postbox.transaction { transaction -> Void in
        let user = PhnogramUser(id: PeerId(namespace: Namespaces.Peer.CloudUser, id: PeerId.Id._internalFromInt64Value(1000)), accessHash: nil, firstName: "Alex", lastName: "Example", username: "example", phone: "12025550123", photo: [], botInfo: nil, restrictionInfo: nil, flags: [], emojiStatus: nil, usernames: [], storiesHidden: nil, nameColor: nil, backgroundEmojiId: nil, profileColor: nil, profileBackgroundEmojiId: nil, subscriberCount: nil, verificationIconFileId: nil)
        updatePeersCustom(transaction: transaction, peers: [user], update: { _, updated in
            return updated
        })
        initializedAppSettingsAfterLogin(transaction: transaction, appVersion: account.networkArguments.appVersion, syncContacts: false)
        transaction.setState(AuthorizedAccountState(isTestingEnvironment: account.testingEnvironment, masterDatacenterId: account.masterDatacenterId, peerId: user.id, state: nil, invalidatedChannels: []))
    }
    |> mapToSignal { _ -> Signal<Void, NoError> in
        return accountManager.transaction { transaction -> Void in
            switchToAuthorizedAccount(transaction: transaction, account: account, isSupportUser: false)
        }
    }
}

/// Languages come from the server, so the right-to-left picture brings the few Arabic texts of the phone number screen itself.
/// The app shows them from its next start.
public func phnoUseArabicPhoneScreen(accountManager: AccountManager<PhnogramAccountManagerTypes>) -> Signal<Void, NoError> {
    let texts: [(String, String)] = [
        ("Login.PhoneTitle", "هاتفك"),
        ("Login.PhoneAndCountryHelp", "يرجى تأكيد رمز بلدك\nوإدخال رقم هاتفك."),
        ("Login.PhonePlaceholder", "رقم هاتفك"),
        ("Login.SelectCountry", "البلد"),
        ("Login.Continue", "متابعة"),
        ("Privacy.ContactsSync", "مزامنة جهات الاتصال"),
        ("PhnoLogin.LegalLinks", "اقرأ قبل التسجيل: [شروط الخدمة](https://phnogram.com/terms.html) و[سياسة الخصوصية](https://phnogram.com/privacy.html).")
    ]
    return accountManager.transaction { transaction -> Void in
        let localization = Localization(version: 1, entries: texts.map { .string(key: $0.0, value: $0.1) })
        transaction.updateSharedData(SharedDataKeys.localizationSettings, { _ in
            return PreferencesEntry(LocalizationSettings(primaryComponent: LocalizationComponent(languageCode: "ar", localizedName: "العربية", localization: localization, customPluralizationCode: nil), secondaryComponent: nil))
        })
    }
}
#endif
