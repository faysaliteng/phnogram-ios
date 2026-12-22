import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import TelegramUIPreferences
import ItemListUI
import PresentationDataUtils
import AccountContext
import AlertUI
import PresentationDataUtils
import TelegramNotices
import UndoUI
import ComponentFlow
import AlertComponent
import AlertCheckComponent

private final class DataPrivacyControllerArguments {
    let account: Account
    let clearPaymentInfo: () -> Void
    let updateSecretChatLinkPreviews: (Bool) -> Void
    let deleteContacts: () -> Void
    let updateSyncContacts: (Bool) -> Void
    let updateSuggestFrequentContacts: (Bool) -> Void
    let deleteCloudDrafts: () -> Void
    let openBotListSettings: () -> Void
    let requestData: () -> Void
    let updateLinkSettings: (PhnoLinkSettings) -> Void
    
    init(account: Account, clearPaymentInfo: @escaping () -> Void, updateSecretChatLinkPreviews: @escaping (Bool) -> Void, deleteContacts: @escaping () -> Void, updateSyncContacts: @escaping (Bool) -> Void, updateSuggestFrequentContacts: @escaping (Bool) -> Void, deleteCloudDrafts: @escaping () -> Void, openBotListSettings: @escaping () -> Void, requestData: @escaping () -> Void, updateLinkSettings: @escaping (PhnoLinkSettings) -> Void) {
        self.account = account
        self.clearPaymentInfo = clearPaymentInfo
        self.updateSecretChatLinkPreviews = updateSecretChatLinkPreviews
        self.deleteContacts = deleteContacts
        self.updateSyncContacts = updateSyncContacts
        self.updateSuggestFrequentContacts = updateSuggestFrequentContacts
        self.deleteCloudDrafts = deleteCloudDrafts
        self.openBotListSettings = openBotListSettings
        self.requestData = requestData
        self.updateLinkSettings = updateLinkSettings
    }
}

private enum DataPrivacySection: Int32 {
    case contacts
    case frequentContacts
    case chats
    case payments
    case secretChats
    case bots
    case phnoLinks
    case phnoData
}

public enum DataPrivacyEntryTag: ItemListItemTag, Equatable {
    case deleteSynced
    case syncContacts
    case suggestContacts
    case deleteCloudDrafts
    case clearPaymentInfo
    case linkPreviews
    
    public func isEqual(to other: ItemListItemTag) -> Bool {
        if let other = other as? DataPrivacyEntryTag, self == other {
            return true
        } else {
            return false
        }
    }
}

private enum DataPrivacyEntry: ItemListNodeEntry {
    case contactsHeader(PresentationTheme, String)
    case deleteContacts(PresentationTheme, String, Bool)
    case syncContacts(PresentationTheme, String, Bool)
    case syncContactsInfo(PresentationTheme, String)
    
    case frequentContacts(PresentationTheme, String, Bool)
    case frequentContactsInfo(PresentationTheme, String)
    
    case chatsHeader(PresentationTheme, String)
    case deleteCloudDrafts(PresentationTheme, String, Bool)
    
    case paymentHeader(PresentationTheme, String)
    case clearPaymentInfo(PresentationTheme, String, Bool)
    case paymentInfo(PresentationTheme, String)
    
    case secretChatLinkPreviewsHeader(PresentationTheme, String)
    case secretChatLinkPreviews(PresentationTheme, String, Bool)
    case secretChatLinkPreviewsInfo(PresentationTheme, String)
    
    case botList
    
    case phnoLinksHeader(String)
    case phnoLinkPreviewsOff(String, PhnoLinkSettings)
    case phnoPersonalSuggestions(String, PhnoLinkSettings)
    case phnoLinksInfo(String)
    
    case phnoDataHeader(String)
    case phnoData(String, Bool)
    case phnoDataInfo(String)
    
    var section: ItemListSectionId {
        switch self {
        case .contactsHeader, .deleteContacts, .syncContacts, .syncContactsInfo:
            return DataPrivacySection.contacts.rawValue
        case .frequentContacts, .frequentContactsInfo:
            return DataPrivacySection.frequentContacts.rawValue
        case .chatsHeader, .deleteCloudDrafts:
            return DataPrivacySection.chats.rawValue
        case .paymentHeader, .clearPaymentInfo, .paymentInfo:
            return DataPrivacySection.payments.rawValue
        case .secretChatLinkPreviewsHeader, .secretChatLinkPreviews, .secretChatLinkPreviewsInfo:
            return DataPrivacySection.secretChats.rawValue
        case .botList:
            return DataPrivacySection.bots.rawValue
        case .phnoLinksHeader, .phnoLinkPreviewsOff, .phnoPersonalSuggestions, .phnoLinksInfo:
            return DataPrivacySection.phnoLinks.rawValue
        case .phnoDataHeader, .phnoData, .phnoDataInfo:
            return DataPrivacySection.phnoData.rawValue
        }
    }
    
    var stableId: Int32 {
        switch self {
        case .contactsHeader:
            return 0
        case .deleteContacts:
            return 1
        case .syncContacts:
            return 2
        case .syncContactsInfo:
            return 3
            
        case .frequentContacts:
            return 4
        case .frequentContactsInfo:
            return 5
            
        case .chatsHeader:
            return 6
        case .deleteCloudDrafts:
            return 7
            
        case .paymentHeader:
            return 8
        case .clearPaymentInfo:
            return 9
        case .paymentInfo:
            return 10
            
        case .secretChatLinkPreviewsHeader:
            return 11
        case .secretChatLinkPreviews:
            return 12
        case .secretChatLinkPreviewsInfo:
            return 13
            
        case .botList:
            return 14
            
        case .phnoLinksHeader:
            return 15
        case .phnoLinkPreviewsOff:
            return 16
        case .phnoPersonalSuggestions:
            return 17
        case .phnoLinksInfo:
            return 18
            
        case .phnoDataHeader:
            return 19
        case .phnoData:
            return 20
        case .phnoDataInfo:
            return 21
        }
    }
    
    static func ==(lhs: DataPrivacyEntry, rhs: DataPrivacyEntry) -> Bool {
        switch lhs {
        case let .contactsHeader(lhsTheme, lhsText):
            if case let .contactsHeader(rhsTheme, rhsText) = rhs, lhsTheme === rhsTheme, lhsText == rhsText {
                return true
            } else {
                return false
            }
        case let .deleteContacts(lhsTheme, lhsText, lhsEnabled):
            if case let .deleteContacts(rhsTheme, rhsText, rhsEnabled) = rhs, lhsTheme === rhsTheme, lhsText == rhsText, lhsEnabled == rhsEnabled {
                return true
            } else {
                return false
            }
        case let .syncContacts(lhsTheme, lhsText, lhsEnabled):
            if case let .syncContacts(rhsTheme, rhsText, rhsEnabled) = rhs, lhsTheme === rhsTheme, lhsText == rhsText, lhsEnabled == rhsEnabled {
                return true
            } else {
                return false
            }
        case let .syncContactsInfo(lhsTheme, lhsText):
            if case let .syncContactsInfo(rhsTheme, rhsText) = rhs, lhsTheme === rhsTheme, lhsText == rhsText {
                return true
            } else {
                return false
            }
        case let .frequentContacts(lhsTheme, lhsText, lhsEnabled):
            if case let .frequentContacts(rhsTheme, rhsText, rhsEnabled) = rhs, lhsTheme === rhsTheme, lhsText == rhsText, lhsEnabled == rhsEnabled {
                return true
            } else {
                return false
            }
        case let .frequentContactsInfo(lhsTheme, lhsText):
            if case let .frequentContactsInfo(rhsTheme, rhsText) = rhs, lhsTheme === rhsTheme, lhsText == rhsText {
                return true
            } else {
                return false
            }
        case let .chatsHeader(lhsTheme, lhsText):
            if case let .chatsHeader(rhsTheme, rhsText) = rhs, lhsTheme === rhsTheme, lhsText == rhsText {
                return true
            } else {
                return false
            }
        case let .deleteCloudDrafts(lhsTheme, lhsText, lhsEnabled):
            if case let .deleteCloudDrafts(rhsTheme, rhsText, rhsEnabled) = rhs, lhsTheme === rhsTheme, lhsText == rhsText, lhsEnabled == rhsEnabled {
                return true
            } else {
                return false
            }
        case let .paymentHeader(lhsTheme, lhsText):
            if case let .paymentHeader(rhsTheme, rhsText) = rhs, lhsTheme === rhsTheme, lhsText == rhsText {
                return true
            } else {
                return false
            }
        case let .clearPaymentInfo(lhsTheme, lhsText, lhsEnabled):
            if case let .clearPaymentInfo(rhsTheme, rhsText, rhsEnabled) = rhs, lhsTheme === rhsTheme, lhsText == rhsText, lhsEnabled == rhsEnabled {
                return true
            } else {
                return false
            }
        case let .paymentInfo(lhsTheme, lhsText):
            if case let .paymentInfo(rhsTheme, rhsText) = rhs, lhsTheme === rhsTheme, lhsText == rhsText {
                return true
            } else {
                return false
            }
        case let .secretChatLinkPreviewsHeader(lhsTheme, lhsText):
            if case let .secretChatLinkPreviewsHeader(rhsTheme, rhsText) = rhs, lhsTheme === rhsTheme, lhsText == rhsText {
                return true
            } else {
                return false
            }
        case let .secretChatLinkPreviews(lhsTheme, lhsText, lhsEnabled):
            if case let .secretChatLinkPreviews(rhsTheme, rhsText, rhsEnabled) = rhs, lhsTheme === rhsTheme, lhsText == rhsText, lhsEnabled == rhsEnabled {
                return true
            } else {
                return false
            }
        case let .secretChatLinkPreviewsInfo(lhsTheme, lhsText):
            if case let .secretChatLinkPreviewsInfo(rhsTheme, rhsText) = rhs, lhsTheme === rhsTheme, lhsText == rhsText {
                return true
            } else {
                return false
            }
        case .botList:
            if case .botList = rhs {
                return true
            } else {
                return false
            }
        case let .phnoLinksHeader(text):
            if case .phnoLinksHeader(text) = rhs {
                return true
            } else {
                return false
            }
        case let .phnoLinkPreviewsOff(text, settings):
            if case .phnoLinkPreviewsOff(text, settings) = rhs {
                return true
            } else {
                return false
            }
        case let .phnoPersonalSuggestions(text, settings):
            if case .phnoPersonalSuggestions(text, settings) = rhs {
                return true
            } else {
                return false
            }
        case let .phnoLinksInfo(text):
            if case .phnoLinksInfo(text) = rhs {
                return true
            } else {
                return false
            }
        case let .phnoDataHeader(text):
            if case .phnoDataHeader(text) = rhs {
                return true
            } else {
                return false
            }
        case let .phnoData(text, enabled):
            if case .phnoData(text, enabled) = rhs {
                return true
            } else {
                return false
            }
        case let .phnoDataInfo(text):
            if case .phnoDataInfo(text) = rhs {
                return true
            } else {
                return false
            }
        }
    }
    
    static func <(lhs: DataPrivacyEntry, rhs: DataPrivacyEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }
    
    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! DataPrivacyControllerArguments
        switch self {
        case let .contactsHeader(_, text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .deleteContacts(_, text, value):
            return ItemListActionItem(presentationData: presentationData, systemStyle: .glass, title: text, kind: value ? .generic : .disabled, alignment: .natural, sectionId: self.section, style: .blocks, action: {
                arguments.deleteContacts()
            }, tag: DataPrivacyEntryTag.deleteSynced)
        case let .syncContacts(_, text, value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: text, value: value, sectionId: self.section, style: .blocks, updated: { updatedValue in
                arguments.updateSyncContacts(updatedValue)
            }, tag: DataPrivacyEntryTag.syncContacts)
        case let .syncContactsInfo(_, text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        case let .frequentContacts(_, text, value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: text, value: value, enableInteractiveChanges: !value, sectionId: self.section, style: .blocks, updated: { updatedValue in
                arguments.updateSuggestFrequentContacts(updatedValue)
            }, tag: DataPrivacyEntryTag.suggestContacts)
        case let .frequentContactsInfo(_, text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        case let .chatsHeader(_, text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .deleteCloudDrafts(_, text, value):
            return ItemListActionItem(presentationData: presentationData, systemStyle: .glass, title: text, kind: value ? .generic : .disabled, alignment: .natural, sectionId: self.section, style: .blocks, action: {
                arguments.deleteCloudDrafts()
            }, tag: DataPrivacyEntryTag.deleteCloudDrafts)
        case let .paymentHeader(_, text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .clearPaymentInfo(_, text, enabled):
            return ItemListActionItem(presentationData: presentationData, systemStyle: .glass, title: text, kind: enabled ? .generic : .disabled, alignment: .natural, sectionId: self.section, style: .blocks, action: {
                arguments.clearPaymentInfo()
            }, tag: DataPrivacyEntryTag.clearPaymentInfo)
        case let .paymentInfo(_, text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        case let .secretChatLinkPreviewsHeader(_, text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .secretChatLinkPreviews(_, text, value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: text, value: value, sectionId: self.section, style: .blocks, updated: { updatedValue in
                arguments.updateSecretChatLinkPreviews(updatedValue)
            }, tag: DataPrivacyEntryTag.linkPreviews)
        case let .secretChatLinkPreviewsInfo(_, text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        case .botList:
            return ItemListDisclosureItem(
                presentationData: presentationData,
                systemStyle: .glass,
                title: presentationData.strings.Settings_BotListSettings,
                label: "",
                sectionId: self.section,
                style: .blocks,
                action: {
                    arguments.openBotListSettings()
                }
            )
        case let .phnoLinksHeader(text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .phnoLinkPreviewsOff(text, settings):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: text, value: settings.arePreviewsOff, sectionId: self.section, style: .blocks, updated: { value in
                var settings = settings
                settings.arePreviewsOff = value
                arguments.updateLinkSettings(settings)
            })
        case let .phnoPersonalSuggestions(text, settings):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: text, value: settings.areSuggestionsPersonal, sectionId: self.section, style: .blocks, updated: { value in
                var settings = settings
                settings.areSuggestionsPersonal = value
                arguments.updateLinkSettings(settings)
            })
        case let .phnoLinksInfo(text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        case let .phnoDataHeader(text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .phnoData(text, enabled):
            return ItemListActionItem(presentationData: presentationData, systemStyle: .glass, title: text, kind: enabled ? .generic : .disabled, alignment: .natural, sectionId: self.section, style: .blocks, action: {
                arguments.requestData()
            })
        case let .phnoDataInfo(text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        }
    }
}

private struct DataPrivacyControllerState: Equatable {
    var clearingPaymentInfo: Bool = false
    var deletingContacts: Bool = false
    var updatedSuggestFrequentContacts: Bool? = nil
    var deletingCloudDrafts: Bool = false
    var requestingData: Bool = false
    /// nil, and hidden, until the server says it.
    var linkSettings: PhnoLinkSettings? = nil
}

private func dataPrivacyControllerEntries(presentationData: PresentationData, state: DataPrivacyControllerState, secretChatLinkPreviews: Bool?, synchronizeDeviceContacts: Bool, frequentContacts: Bool, hasBotSettings: Bool, hasDataExport: Bool) -> [DataPrivacyEntry] {
    var entries: [DataPrivacyEntry] = []
    
    entries.append(.contactsHeader(presentationData.theme, presentationData.strings.Privacy_ContactsTitle))
    entries.append(.deleteContacts(presentationData.theme, presentationData.strings.Privacy_ContactsReset, !state.deletingContacts))
    entries.append(.syncContacts(presentationData.theme, presentationData.strings.Privacy_ContactsSync, synchronizeDeviceContacts))
    entries.append(.syncContactsInfo(presentationData.theme, presentationData.strings.Privacy_ContactsSyncHelp))
    
    entries.append(.frequentContacts(presentationData.theme, presentationData.strings.Privacy_TopPeers, frequentContacts))
    entries.append(.frequentContactsInfo(presentationData.theme, presentationData.strings.Privacy_TopPeersHelp))
    
    entries.append(.chatsHeader(presentationData.theme, presentationData.strings.Privacy_ChatsTitle))
    entries.append(.deleteCloudDrafts(presentationData.theme, presentationData.strings.Privacy_DeleteDrafts, !state.deletingCloudDrafts))
    entries.append(.paymentHeader(presentationData.theme, presentationData.strings.Privacy_PaymentsTitle))
    entries.append(.clearPaymentInfo(presentationData.theme, presentationData.strings.Privacy_PaymentsClearInfo, !state.clearingPaymentInfo))
    entries.append(.paymentInfo(presentationData.theme, presentationData.strings.Privacy_PaymentsClearInfoHelp))
    
    entries.append(.secretChatLinkPreviewsHeader(presentationData.theme, presentationData.strings.Privacy_SecretChatsTitle))
    entries.append(.secretChatLinkPreviews(presentationData.theme, presentationData.strings.Privacy_SecretChatsLinkPreviews, secretChatLinkPreviews ?? true))
    entries.append(.secretChatLinkPreviewsInfo(presentationData.theme, presentationData.strings.Privacy_SecretChatsLinkPreviewsHelp))
    
    if hasBotSettings {
        entries.append(.botList)
    }
    
    if let linkSettings = state.linkSettings {
        entries.append(.phnoLinksHeader(presentationData.strings.PhnoLinks_Title))
        entries.append(.phnoLinkPreviewsOff(presentationData.strings.PhnoLinks_PreviewsOff, linkSettings))
        entries.append(.phnoPersonalSuggestions(presentationData.strings.PhnoLinks_PersonalSuggestions, linkSettings))
        entries.append(.phnoLinksInfo(presentationData.strings.PhnoLinks_Info))
    }
    
    if hasDataExport {
        entries.append(.phnoDataHeader(presentationData.strings.PhnoData_Title))
        entries.append(.phnoData(presentationData.strings.PhnoData_Request, !state.requestingData))
        entries.append(.phnoDataInfo(presentationData.strings.PhnoData_Info))
    }
    
    return entries
}

public func dataPrivacyController(context: AccountContext, focusOnItemTag: DataPrivacyEntryTag? = nil) -> ViewController {
    let statePromise = ValuePromise(DataPrivacyControllerState(), ignoreRepeated: true)
    let stateValue = Atomic(value: DataPrivacyControllerState())
    let updateState: ((DataPrivacyControllerState) -> DataPrivacyControllerState) -> Void = { f in
        statePromise.set(stateValue.modify { f($0) })
    }
    
    var presentControllerImpl: ((ViewController) -> Void)?
    var pushControllerImpl: ((ViewController) -> Void)?
    
    let actionsDisposable = DisposableSet()
    
    let currentInfoDisposable = MetaDisposable()
    actionsDisposable.add(currentInfoDisposable)
    
    let clearPaymentInfoDisposable = MetaDisposable()
    actionsDisposable.add(clearPaymentInfoDisposable)
    
    let setLinkSettings: (PhnoLinkSettings?) -> Void = { settings in
        updateState { state in
            var state = state
            state.linkSettings = settings
            return state
        }
    }
    
    let arguments = DataPrivacyControllerArguments(account: context.account, clearPaymentInfo: {
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        let paymentInfoState = AlertCheckComponent.ExternalState()
        let shippingInfoState = AlertCheckComponent.ExternalState()
        
        var content: [AnyComponentWithIdentity<AlertComponentEnvironment>] = []
        content.append(AnyComponentWithIdentity(
            id: "paymentInfo",
            component: AnyComponent(
                AlertCheckComponent(title: presentationData.strings.Privacy_PaymentsClear_PaymentInfo, alignment: .default, initialValue: true, externalState: paymentInfoState)
            )
        ))
        content.append(AnyComponentWithIdentity(
            id: "shippingInfo",
            component: AnyComponent(
                AlertCheckComponent(title: presentationData.strings.Privacy_PaymentsClear_ShippingInfo, alignment: .default, initialValue: true, externalState: shippingInfoState)
            )
        ))
        
        let clearIsEnabled: Signal<Bool, NoError> = combineLatest(paymentInfoState.valueSignal, shippingInfoState.valueSignal)
        |> map { paymentInfo, shippingInfo -> Bool in
            return paymentInfo || shippingInfo
        }
        
        let performClear: () -> Void = {
            let values = [paymentInfoState.value, shippingInfoState.value]
            if !values[0] && !values[1] {
                return
            }
            var clear = false
            updateState { state in
                var state = state
                if !state.clearingPaymentInfo {
                    clear = true
                    state.clearingPaymentInfo = true
                }
                return state
            }
            if clear {
                var info = BotPaymentInfo()
                if values[0] {
                    info.insert(.paymentInfo)
                }
                if values[1] {
                    info.insert(.shippingInfo)
                }
                
                clearPaymentInfoDisposable.set((context.engine.payments.clearBotPaymentInfo(info: info)
                    |> deliverOnMainQueue).start(completed: {
                        updateState { state in
                            var state = state
                            state.clearingPaymentInfo = false
                            return state
                        }
                        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
                        let text: String?
                        if info.contains([.paymentInfo, .shippingInfo]) {
                            text = presentationData.strings.Privacy_PaymentsClear_AllInfoCleared
                        } else if info.contains(.paymentInfo) {
                            text = presentationData.strings.Privacy_PaymentsClear_PaymentInfoCleared
                        } else if info.contains(.shippingInfo) {
                            text = presentationData.strings.Privacy_PaymentsClear_ShippingInfoCleared
                        } else {
                            text = nil
                        }
                        if let text = text {
                            presentControllerImpl?(UndoOverlayController(presentationData: presentationData, content: .succeed(text: text, timeout: nil, customUndoText: nil), elevatedLayout: false, action: { _ in return false }))
                        }
                    }))
            }
        }
        
        let controller = AlertScreen(
            configuration: AlertScreen.Configuration(actionAlignment: .vertical),
            content: content,
            actions: [
                .init(title: presentationData.strings.Cache_ClearNone, type: .defaultDestructive, action: {
                    performClear()
                }, isEnabled: clearIsEnabled),
                .init(title: presentationData.strings.Common_Cancel)
            ],
            updatedPresentationData: (presentationData, context.sharedContext.presentationData)
        )
        presentControllerImpl?(controller)
    }, updateSecretChatLinkPreviews: { value in
        let _ = ApplicationSpecificNotice.setSecretChatLinkPreviews(accountManager: context.sharedContext.accountManager, value: value).start()
    }, deleteContacts: {
        var canBegin = false
        updateState { state in
            if !state.deletingContacts {
                canBegin = true
            }
            return state
        }
        if canBegin {
            let presentationData = context.sharedContext.currentPresentationData.with { $0 }
            presentControllerImpl?(textAlertController(context: context, title: nil, text: presentationData.strings.Privacy_ContactsResetConfirmation, actions: [TextAlertAction(type: .genericAction, title: presentationData.strings.Common_Cancel, action: {}), TextAlertAction(type: .defaultDestructiveAction, title: presentationData.strings.Common_Delete, action: {
                var begin = false
                updateState { state in
                    var state = state
                    if !state.deletingContacts {
                        state.deletingContacts = true
                        begin = true
                    }
                    return state
                }
                
                if !begin {
                    return
                }
                
                let _ = context.engine.contacts.updateIsContactSynchronizationEnabled(isContactSynchronizationEnabled: false).start()
                
                actionsDisposable.add((context.engine.contacts.deleteAllContacts()
                |> deliverOnMainQueue).start(completed: {
                    updateState { state in
                        var state = state
                        state.deletingContacts = false
                        return state
                    }
                    let presentationData = context.sharedContext.currentPresentationData.with { $0 }
                    presentControllerImpl?(UndoOverlayController(presentationData: presentationData, content: .succeed(text: presentationData.strings.Privacy_ContactsReset_ContactsDeleted, timeout: nil, customUndoText: nil), elevatedLayout: false, action: { _ in return false }))
                }))
            })]))
        }
    }, updateSyncContacts: { value in
        let _ = context.engine.contacts.updateIsContactSynchronizationEnabled(isContactSynchronizationEnabled: value).start()
        if !value {
            let _ = context.engine.contacts.resetSavedContacts().start()
        }
    }, updateSuggestFrequentContacts: { value in
        let apply: () -> Void = {
            updateState { state in
                var state = state
                state.updatedSuggestFrequentContacts = value
                return state
            }
            let _ = context.engine.peers.updateRecentPeersEnabled(enabled: value).start()
        }
        if !value {
            let presentationData = context.sharedContext.currentPresentationData.with { $0 }
            presentControllerImpl?(textAlertController(context: context, title: nil, text: presentationData.strings.Privacy_TopPeersWarning, actions: [TextAlertAction(type: .genericAction, title: presentationData.strings.Common_Cancel, action: {}), TextAlertAction(type: .defaultAction, title: presentationData.strings.Common_OK, action: {
                apply()
            })]))
        } else {
            apply()
        }
    }, deleteCloudDrafts: {
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        let controller = textAlertController(
            context: context,
            title: presentationData.strings.Privacy_DeleteDrafts,
            text: "",
            actions: [
                TextAlertAction(type: .defaultDestructiveAction, title: presentationData.strings.Privacy_DeleteDrafts, action: {
                    var clear = false
                    updateState { state in
                        var state = state
                        if !state.deletingCloudDrafts {
                            clear = true
                            state.deletingCloudDrafts = true
                        }
                        return state
                    }
                    if clear {
                        clearPaymentInfoDisposable.set((context.engine.messages.clearCloudDraftsInteractively()
                            |> deliverOnMainQueue).start(completed: {
                                updateState { state in
                                    var state = state
                                    state.deletingCloudDrafts = false
                                    return state
                                }
                                let presentationData = context.sharedContext.currentPresentationData.with { $0 }
                                presentControllerImpl?(UndoOverlayController(presentationData: presentationData, content: .succeed(text: presentationData.strings.Privacy_DeleteDrafts_DraftsDeleted, timeout: nil, customUndoText: nil), elevatedLayout: false, action: { _ in return false }))
                            }))
                    }
                }),
                TextAlertAction(type: .genericAction, title: presentationData.strings.Common_Cancel, action: {})
            ],
            actionLayout: .vertical
        )
        presentControllerImpl?(controller)
    }, openBotListSettings: {
        pushControllerImpl?(context.sharedContext.makeBotSettingsScreen(context: context, peerId: nil))
    }, requestData: {
        let setIsRequesting: (Bool) -> Void = { value in
            updateState { state in
                var state = state
                state.requestingData = value
                return state
            }
        }
        setIsRequesting(true)
        let finished: (String) -> Void = { text in
            setIsRequesting(false)
            let presentationData = context.sharedContext.currentPresentationData.with { $0 }
            presentControllerImpl?(textAlertController(context: context, title: nil, text: text, actions: [TextAlertAction(type: .defaultAction, title: presentationData.strings.Common_OK, action: {})]))
        }
        let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
        actionsDisposable.add((context.engine.privacy.phnoOrderDataExport(password: nil)
        |> deliverOnMainQueue).start(error: { error in
            switch error {
            case .tooSoon:
                finished(strings.PhnoData_TooSoon)
            case .invalidPassword:
                setIsRequesting(false)
                presentControllerImpl?(phnoDataPasswordController(context: context, failed: { error in
                    finished(error == .tooSoon ? strings.PhnoData_TooSoon : strings.Login_UnknownError)
                }, completed: {
                    finished(strings.PhnoData_Requested)
                }))
            case .generic:
                finished(strings.Login_UnknownError)
            }
        }, completed: {
            finished(strings.PhnoData_Requested)
        }))
    }, updateLinkSettings: { settings in
        guard let previous = stateValue.with({ $0 }).linkSettings else {
            return
        }
        setLinkSettings(settings)
        let request: Signal<Never, PhnoSettingError>
        if settings.arePreviewsOff != previous.arePreviewsOff {
            request = context.engine.privacy.phnoSetLinkPreviewsOff(settings.arePreviewsOff)
        } else {
            request = context.engine.privacy.phnoSetPersonalSuggestions(settings.areSuggestionsPersonal)
        }
        actionsDisposable.add((request
        |> deliverOnMainQueue).start(error: { _ in
            setLinkSettings(previous)
            let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
            presentControllerImpl?(textAlertController(context: context, title: nil, text: strings.Login_UnknownError, actions: [TextAlertAction(type: .defaultAction, title: strings.Common_OK, action: {})]))
        }))
    })
    
    actionsDisposable.add((context.engine.privacy.phnoLinkSettings()
    |> deliverOnMainQueue).start(next: { settings in
        setLinkSettings(settings)
    }))
    
    actionsDisposable.add(context.engine.peers.managedUpdatedRecentPeers().start())
    
    let hasDataExport = (context.currentAppConfiguration.with { $0 }.data?["phno_api_layer"] as? Double ?? 0) >= phnoDataExportApiLayer
    
    let hasBotSettings = context.engine.peers.botsWithBiometricState()
    |> map { peerIds -> Bool in
        return !peerIds.isEmpty
    }
    |> distinctUntilChanged
    
    let signal = combineLatest(queue: .mainQueue(), context.sharedContext.presentationData, statePromise.get(), context.sharedContext.accountManager.noticeEntry(key: ApplicationSpecificNotice.secretChatLinkPreviewsKey()), context.sharedContext.accountManager.sharedData(keys: [ApplicationSpecificSharedDataKeys.contactSynchronizationSettings]), context.engine.data.subscribe(PhnogramEngine.EngineData.Item.Configuration.ApplicationSpecificPreference(key: PreferencesKeys.contactsSettings)), context.engine.peers.recentPeers(), hasBotSettings)
    |> map { presentationData, state, noticeView, sharedData, preferences, recentPeers, hasBotSettings -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let secretChatLinkPreviews = noticeView.value.flatMap({ ApplicationSpecificNotice.getSecretChatLinkPreviews($0) })

        let settings: ContactsSettings = preferences?.get(ContactsSettings.self) ?? ContactsSettings.defaultSettings
        
        let synchronizeDeviceContacts: Bool = settings.synchronizeContacts
        
        let suggestRecentPeers: Bool
        if let updatedSuggestFrequentContacts = state.updatedSuggestFrequentContacts {
            suggestRecentPeers = updatedSuggestFrequentContacts
        } else {
            switch recentPeers {
                case .peers:
                    suggestRecentPeers = true
                case .disabled:
                    suggestRecentPeers = false
            }
        }
        
        let rightNavigationButton: ItemListNavigationButton? = nil
        
        let controllerState = ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text(presentationData.strings.PrivateDataSettings_Title), leftNavigationButton: nil, rightNavigationButton: rightNavigationButton, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back), animateChanges: false)
        
        let animateChanges = false
        
        let listState = ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: dataPrivacyControllerEntries(presentationData: presentationData, state: state, secretChatLinkPreviews: secretChatLinkPreviews, synchronizeDeviceContacts: synchronizeDeviceContacts, frequentContacts: suggestRecentPeers, hasBotSettings: hasBotSettings, hasDataExport: hasDataExport), style: .blocks, ensureVisibleItemTag: focusOnItemTag, animateChanges: animateChanges)
        
        return (controllerState, (listState, arguments))
    }
    |> afterDisposed {
        actionsDisposable.dispose()
    }
    
    let controller = ItemListController(context: context, state: signal)
    presentControllerImpl = { [weak controller] c in
        controller?.present(c, in: .window(.root))
    }
    pushControllerImpl = { [weak controller] c in
        controller?.push(c)
    }
    
    if let focusOnItemTag {
        var didFocusOnItem = false
        controller.afterTransactionCompleted = { [weak controller] in
            if !didFocusOnItem, let controller {
                controller.forEachItemNode { itemNode in
                    if let itemNode = itemNode as? ItemListItemNode, let tag = itemNode.tag, tag.isEqual(to: focusOnItemTag) {
                        didFocusOnItem = true
                        itemNode.displayHighlight()
                    }
                }
            }
        }
    }
    
    return controller
}
