import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import ItemListUI
import PresentationDataUtils
import AccountContext

/// Asks the other person to pay, or splits an amount between members of a group. The money goes over the asker's own payment link,
/// outside this app; Phnogram only keeps the count.
public func phnoPaymentRequestController(context: AccountContext, peerId: EnginePeer.Id) -> ViewController {
    return PhnoPaymentRequestScreen(context: context, peerId: peerId).controller()
}

/// The server takes no more shares in one split payment.
let phnoMaxSplitShares = 50

private struct PhnoPaymentRequestState: Equatable {
    var amount = ""
    /// Nil until it is typed, so that what the shop suggests can still arrive.
    var currency: String?
    var link: String?
    var suggestedCurrency = "USD"
    var suggestedLink = ""
    var note = ""
    /// Nil while the group's list is loading.
    var members: [EnginePeer]?
    /// Not the ticked ones: who arrives in the list later is ticked too.
    var leftOutIds = Set<EnginePeer.Id>()
    var isSending = false
    
    var pickedIds: [EnginePeer.Id] {
        return (self.members ?? []).map({ $0.id }).filter({ !self.leftOutIds.contains($0) })
    }
}

private final class PhnoPaymentRequestScreen {
    private let context: AccountContext
    private let peerId: EnginePeer.Id
    private let isSplit: Bool
    private let state = PhnoFormState(PhnoPaymentRequestState())
    private let suggestionDisposable = MetaDisposable()
    private let membersDisposable = MetaDisposable()
    private let sendDisposable = MetaDisposable()
    private weak var viewController: ViewController?
    
    init(context: AccountContext, peerId: EnginePeer.Id) {
        self.context = context
        self.peerId = peerId
        self.isSplit = peerId.namespace != Namespaces.Peer.CloudUser
        self.suggestionDisposable.set((context.engine.phno.catalog(sellerId: context.account.peerId)
        |> deliverOnMainQueue).start(next: { [weak self] catalog in
            self?.state.update { state in
                state.suggestedCurrency = catalog.products.first?.currency ?? state.suggestedCurrency
                state.suggestedLink = catalog.paymentMethods.compactMap(phnoFirstWebLink).first ?? ""
            }
        }))
        if self.isSplit {
            self.loadMembers()
        }
    }
    
    deinit {
        self.suggestionDisposable.dispose()
        self.membersDisposable.dispose()
        self.sendDisposable.dispose()
    }
    
    func controller() -> ViewController {
        let controller = phnoFormController(context: self.context, state: self.state.signal, disposable: EmptyDisposable, form: { presentationData, state in
            return self.form(strings: presentationData.strings, state: state)
        })
        self.viewController = controller
        return controller
    }
    
    private func loadMembers() {
        self.membersDisposable.set((phnoGroupMembers(context: self.context, peerId: self.peerId)
        |> deliverOnMainQueue).start(next: { [weak self] members in
            self?.state.update { $0.members = members }
        }))
    }
    
    // MARK: Form
    
    private func form(strings: PresentationStrings, state: PhnoPaymentRequestState) -> PhnoForm {
        var form = PhnoForm(title: self.isSplit ? strings.PhnoSplit_New : strings.PhnoPayRequest_New)
        form.sections.append([
            PhnoRow("amount", .input(title: self.isSplit ? strings.PhnoSplit_Total : strings.PhnoPayRequest_Amount, text: state.amount, placeholder: "12.50", type: .decimal, maxLength: 15), textUpdated: { [weak self] text in
                self?.state.update { $0.amount = text }
            }),
            PhnoRow("currency", .input(title: strings.PhnoProduct_Currency, text: state.currency ?? state.suggestedCurrency, placeholder: "USD", type: .regular(capitalization: true, autocorrection: false), maxLength: 3), textUpdated: { [weak self] text in
                self?.state.update { $0.currency = text }
            }),
            PhnoRow("link", .input(title: "", text: state.link ?? state.suggestedLink, placeholder: self.isSplit ? strings.PhnoSplit_Link : strings.PhnoPayRequest_Link, type: .regular(capitalization: false, autocorrection: false), maxLength: 512), textUpdated: { [weak self] text in
                self?.state.update { $0.link = text }
            }),
            PhnoRow("note", .input(title: "", text: state.note, placeholder: strings.PhnoPayRequest_Note, type: .regular(capitalization: true, autocorrection: true), maxLength: self.isSplit ? 255 : 512), textUpdated: { [weak self] text in
                self?.state.update { $0.note = text }
            })
        ])
        form.sections.append([PhnoRow("send", .button(title: strings.PhnoPayRequest_Send, kind: state.isSending ? .disabled : .generic), action: { [weak self] in
            self?.send()
        })])
        if self.isSplit {
            form.sections.append(self.memberRows(strings: strings, state: state))
        }
        return form
    }
    
    private func memberRows(strings: PresentationStrings, state: PhnoPaymentRequestState) -> [PhnoRow] {
        guard let members = state.members else {
            return [PhnoRow("membersLoading", .note(strings.Channel_NotificationLoading))]
        }
        guard !members.isEmpty else {
            return [PhnoRow("nobody", .note(strings.PhnoSplit_PickMembers))]
        }
        let isAnyPicked = !state.pickedIds.isEmpty
        return [PhnoRow("all", .button(title: isAnyPicked ? strings.Contacts_DeselectAll : strings.Contacts_SelectAll, kind: .generic), action: { [weak self] in
            self?.state.update { state in
                state.leftOutIds = isAnyPicked ? Set((state.members ?? []).map { $0.id }) : Set()
            }
        })] + members.map { member in
            let id = member.id
            return PhnoRow("member-\(id.toInt64())", .person(member, label: "", isChecked: !state.leftOutIds.contains(id)), action: { [weak self] in
                self?.state.update { state in
                    if state.leftOutIds.remove(id) == nil {
                        state.leftOutIds.insert(id)
                    }
                }
            })
        }
    }
    
    // MARK: Sending
    
    private func send() {
        let state = self.state.current
        let strings = self.context.sharedContext.currentPresentationData.with { $0 }.strings
        guard !state.isSending else {
            return
        }
        let currency = (state.currency ?? state.suggestedCurrency).trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let link = (state.link ?? state.suggestedLink).trimmingCharacters(in: .whitespacesAndNewlines)
        let note = state.note.trimmingCharacters(in: .whitespacesAndNewlines)
        guard PhnoMoney.isValidCurrency(currency), let amount = PhnoMoney.parse(state.amount, currency: currency), amount > 0 else {
            self.presentAlert(strings.PhnoProduct_PriceInvalid)
            return
        }
        guard phnoIsWebLink(link) || (self.isSplit && link.isEmpty) else {
            self.presentAlert(strings.PhnoProduct_LinkInvalid)
            return
        }
        let phno = self.context.engine.phno
        guard self.isSplit else {
            self.run(phno.sendPaymentRequest(peerId: self.peerId, amount: amount, currency: currency, link: link, note: note))
            return
        }
        let pickedIds = state.pickedIds
        guard pickedIds.count <= phnoMaxSplitShares else {
            self.presentAlert(strings.PhnoSplit_TooMany("\(phnoMaxSplitShares)").string)
            return
        }
        let amounts = PhnoMoney.split(amount, count: pickedIds.count, currency: currency)
        // The last share is the smallest.
        guard let smallest = amounts.last, smallest > 0 else {
            self.presentAlert(strings.PhnoSplit_PickMembers)
            return
        }
        let shares: [(userId: EnginePeer.Id, amount: Int64)] = zip(pickedIds, amounts).map { (userId: $0.0, amount: $0.1) }
        self.run(phno.sendSplitPayment(peerId: self.peerId, currency: currency, link: link, note: note, shares: shares))
    }
    
    private func run(_ request: Signal<Never, PhnoError>) {
        self.state.update { $0.isSending = true }
        let context = self.context
        self.sendDisposable.set((request
        |> deliverOnMainQueue).start(error: { [weak self] error in
            guard let self else {
                return
            }
            self.state.update { $0.isSending = false }
            let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
            if self.isSplit && error.code == "USER_NOT_PARTICIPANT" {
                self.loadMembers()
                self.presentAlert(strings.PhnoSplit_MemberLeft)
            } else {
                self.presentAlert(phnoErrorText(error, strings: strings))
            }
        }, completed: { [weak self] in
            self?.viewController?.dismiss()
        }))
    }
    
    private func presentAlert(_ text: String) {
        self.viewController?.present(phnoTextAlert(context: self.context, text: text), in: .window(.root))
    }
}

private func phnoFirstWebLink(_ text: String) -> String? {
    return text.range(of: "https?://\\S+", options: .regularExpression).map { String(text[$0]) }
}

// MARK: Members

private let membersPageSize: Int32 = 200
// shortcut: lists the first 1000 people of a group; add a search field if larger groups split payments
private let maxListedMembers: Int32 = 1000

/// Everyone in the group who can pay a share: no bots, no deleted accounts, not the current user. A longer list comes in parts.
private func phnoGroupMembers(context: AccountContext, peerId: EnginePeer.Id) -> Signal<[EnginePeer], NoError> {
    let accountPeerId = context.account.peerId
    let everyone = peerId.namespace == Namespaces.Peer.CloudChannel ? phnoChannelMembers(context: context, peerId: peerId) : phnoBasicGroupMembers(context: context, peerId: peerId)
    return everyone
    |> map { peers -> [EnginePeer] in
        return peers.filter { peer in
            guard case let .user(user) = peer else {
                return false
            }
            return user.id != accountPeerId && user.botInfo == nil && !user.isDeleted
        }
    }
}

private func phnoChannelMembers(context: AccountContext, peerId: EnginePeer.Id, offset: Int32 = 0, known: [EnginePeer] = []) -> Signal<[EnginePeer], NoError> {
    return context.engine.peers.channelMembers(peerId: peerId, offset: offset, limit: membersPageSize)
    |> take(1)
    |> mapToSignal { participants -> Signal<[EnginePeer], NoError> in
        let page = participants ?? []
        let knownIds = Set(known.map { $0.id })
        let members = known + page.map({ $0.peer }).filter({ !knownIds.contains($0.id) })
        let nextOffset = offset + Int32(page.count)
        guard !page.isEmpty, nextOffset < maxListedMembers else {
            return .single(members)
        }
        return .single(members) |> then(phnoChannelMembers(context: context, peerId: peerId, offset: nextOffset, known: members))
    }
}

/// The list kept on the phone can be missing or old, so it is asked for anew and followed.
private func phnoBasicGroupMembers(context: AccountContext, peerId: EnginePeer.Id) -> Signal<[EnginePeer], NoError> {
    let stored = context.engine.data.subscribe(PhnogramEngine.EngineData.Item.Peer.LegacyGroupParticipants(id: peerId))
    |> mapToSignal { participants -> Signal<[EnginePeer], NoError> in
        guard let ids = participants.knownValue?.map({ $0.peerId }) else {
            return .complete()
        }
        return context.engine.data.get(EngineDataMap(Set(ids).map(PhnogramEngine.EngineData.Item.Peer.Peer.init(id:))))
        |> map { peers -> [EnginePeer] in
            return ids.compactMap { id -> EnginePeer? in
                return peers[id].flatMap { $0 }
            }
        }
    }
    return Signal { subscriber in
        let updateDisposable = context.engine.peers.fetchAndUpdateCachedPeerData(peerId: peerId).start()
        let storedDisposable = stored.start(next: { members in
            subscriber.putNext(members)
        })
        return ActionDisposable {
            updateDisposable.dispose()
            storedDisposable.dispose()
        }
    }
}
