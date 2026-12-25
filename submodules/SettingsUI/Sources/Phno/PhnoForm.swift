import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import ItemListUI
import ItemListPeerItem
import PresentationDataUtils
import AccountContext
import TextFormat

/// One line of the shop, order and event screens. The closures are not compared, so they must read what can change (a price, a
/// quantity) from the screen's state and not capture it.
struct PhnoRow {
    enum Content: Equatable {
        case header(String)
        case note(String)
        /// Text to read, links in it can be opened.
        case text(String)
        case value(title: String, label: String)
        case disclosure(title: String, label: String, isDetail: Bool, icon: UIImage?)
        case button(title: String, kind: ItemListActionKind)
        case check(title: String, isChecked: Bool)
        case toggle(title: String, value: Bool)
        case input(title: String, text: String, placeholder: String, type: ItemListSingleLineInputItemType, maxLength: Int)
        case multilineInput(text: String, placeholder: String, maxLength: Int)
        case person(EnginePeer, label: String, isChecked: Bool?)
        case photo(UIImage)
        /// Wheels for a day and a time, in the time zone of the phone.
        case date(Int32)
    }
    
    let id: String
    let content: Content
    var action: (() -> Void)?
    var textUpdated: ((String) -> Void)?
    var valueUpdated: ((Bool) -> Void)?
    var dateUpdated: ((Int32) -> Void)?
    /// Called when the row comes into view, more than once.
    var appeared: (() -> Void)?
    
    init(_ id: String, _ content: Content, action: (() -> Void)? = nil, textUpdated: ((String) -> Void)? = nil, valueUpdated: ((Bool) -> Void)? = nil, dateUpdated: ((Int32) -> Void)? = nil, appeared: (() -> Void)? = nil) {
        self.id = id
        self.content = content
        self.action = action
        self.textUpdated = textUpdated
        self.valueUpdated = valueUpdated
        self.dateUpdated = dateUpdated
        self.appeared = appeared
    }
}

struct PhnoForm {
    var title: String
    var sections: [[PhnoRow]] = []
    var doneButton: ItemListNavigationButton?
    var isLoading = false
    /// Shown instead of the sections, such as "No products yet."
    var emptyText: String?
}

/// The state of one screen: read it anywhere, change it on the main thread.
final class PhnoFormState<State: Equatable> {
    private let value: Atomic<State>
    private let promise: ValuePromise<State>
    
    init(_ state: State) {
        self.value = Atomic(value: state)
        self.promise = ValuePromise(state, ignoreRepeated: true)
    }
    
    var current: State {
        return self.value.with { $0 }
    }
    
    var signal: Signal<State, NoError> {
        return self.promise.get()
    }
    
    func update(_ change: (inout State) -> Void) {
        self.promise.set(self.value.modify { current in
            var updated = current
            change(&updated)
            return updated
        })
    }
}

/// "Save" or "Send", with a spinner while the server is asked.
func phnoDoneButton(title: String, isBusy: Bool, isEnabled: Bool = true, action: @escaping () -> Void) -> ItemListNavigationButton {
    return ItemListNavigationButton(content: .text(title), style: isBusy ? .activity : .bold, enabled: isEnabled && !isBusy, action: action)
}

/// The screen for a form. `disposable` is disposed together with the screen.
func phnoFormController<State>(context: AccountContext, state: Signal<State, NoError>, disposable: Disposable, form makeForm: @escaping (PresentationData, State) -> PhnoForm) -> ItemListController {
    let signal = combineLatest(queue: .mainQueue(), context.sharedContext.presentationData, state)
    |> map { presentationData, state -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let form = makeForm(presentationData, state)
        let itemListData = ItemListPresentationData(presentationData)
        var entries: [PhnoRowEntry] = []
        var emptyStateItem: ItemListControllerEmptyStateItem?
        if form.isLoading {
            emptyStateItem = ItemListLoadingIndicatorEmptyStateItem(theme: presentationData.theme)
        } else if let emptyText = form.emptyText {
            emptyStateItem = ItemListTextEmptyStateItem(text: emptyText)
        } else {
            for (section, rows) in form.sections.enumerated() {
                for row in rows {
                    entries.append(PhnoRowEntry(row: row, index: entries.count, section: ItemListSectionId(section)))
                }
            }
        }
        let controllerState = ItemListControllerState(presentationData: itemListData, title: .text(form.title), leftNavigationButton: nil, rightNavigationButton: form.doneButton, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back))
        return (controllerState, (ItemListNodeState(presentationData: itemListData, entries: entries, style: .blocks, emptyStateItem: emptyStateItem), context))
    }
    |> afterDisposed {
        disposable.dispose()
    }
    let controller = ItemListController(context: context, state: signal)
    controller.visibleEntriesUpdated = { entries in
        for entry in entries {
            (entry as? PhnoRowEntry)?.row.appeared?()
        }
    }
    return controller
}

private struct PhnoRowEntry: ItemListNodeEntry {
    let row: PhnoRow
    let index: Int
    let section: ItemListSectionId
    
    var stableId: String {
        return self.row.id
    }
    
    static func ==(lhs: PhnoRowEntry, rhs: PhnoRowEntry) -> Bool {
        return lhs.row.id == rhs.row.id && lhs.row.content == rhs.row.content && lhs.index == rhs.index && lhs.section == rhs.section
    }
    
    static func <(lhs: PhnoRowEntry, rhs: PhnoRowEntry) -> Bool {
        return lhs.index < rhs.index
    }
    
    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let context = arguments as! AccountContext
        let row = self.row
        switch row.content {
        case let .header(text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .note(text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        case let .text(text):
            return ItemListMultilineTextItem(presentationData: presentationData, text: text, enabledEntityTypes: [.allUrl], sectionId: self.section, style: .blocks, action: row.action, linkItemAction: { type, item in
                if case .tap = type, case let .url(url, _) = item {
                    phnoOpenLink(context: context, url: url)
                }
            })
        case let .value(title, label):
            return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, title: title, label: label, sectionId: self.section, style: .blocks, disclosureStyle: .none, action: nil)
        case let .disclosure(title, label, isDetail, icon):
            return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, icon: icon, title: title, label: label, labelStyle: isDetail ? .multilineDetailText : .text, sectionId: self.section, style: .blocks, action: row.action)
        case let .button(title, kind):
            return ItemListActionItem(presentationData: presentationData, systemStyle: .glass, title: title, kind: kind, alignment: .natural, sectionId: self.section, style: .blocks, action: {
                row.action?()
            })
        case let .check(title, isChecked):
            return ItemListCheckboxItem(presentationData: presentationData, systemStyle: .glass, title: title, style: .left, checked: isChecked, zeroSeparatorInsets: false, sectionId: self.section, action: {
                row.action?()
            })
        case let .toggle(title, value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: title, value: value, sectionId: self.section, style: .blocks, updated: { value in
                row.valueUpdated?(value)
            })
        case let .input(title, text, placeholder, type, maxLength):
            let titleString = NSAttributedString(string: title, font: Font.regular(presentationData.fontSize.itemListBaseFontSize), textColor: presentationData.theme.list.itemPrimaryTextColor)
            return ItemListSingleLineInputItem(presentationData: presentationData, systemStyle: .glass, title: titleString, text: text, placeholder: placeholder, type: type, spacing: title.isEmpty ? 0.0 : 16.0, maxLength: maxLength, sectionId: self.section, textUpdated: { text in
                row.textUpdated?(text)
            }, action: {
                row.action?()
            })
        case let .multilineInput(text, placeholder, maxLength):
            return ItemListMultilineInputItem(presentationData: presentationData, systemStyle: .glass, text: text, placeholder: placeholder, maxLength: ItemListMultilineInputItemTextLimit(value: maxLength, display: false), sectionId: self.section, style: .blocks, textUpdated: { text in
                row.textUpdated?(text)
            })
        case let .person(peer, label, isChecked):
            return ItemListPeerItem(presentationData: presentationData, systemStyle: .glass, dateTimeFormat: presentationData.dateTimeFormat, nameDisplayOrder: presentationData.nameDisplayOrder, context: context, peer: peer, presence: nil, text: label.isEmpty ? .none : .text(label, .secondary), label: .none, editing: ItemListPeerItemEditing(editable: false, editing: false, revealed: false), switchValue: isChecked.flatMap { ItemListPeerItemSwitch(value: $0, style: .check) }, enabled: true, selectable: row.action != nil, sectionId: self.section, action: row.action, setPeerIdWithRevealedOptions: { _, _ in }, removePeer: { _ in })
        case let .photo(image):
            return PhnoPhotoItem(image: image, sectionId: self.section)
        case let .date(timestamp):
            return PhnoDateItem(timestamp: timestamp, isDark: presentationData.theme.overallDarkAppearance, sectionId: self.section, updated: { timestamp in
                row.dateUpdated?(timestamp)
            })
        }
    }
}
