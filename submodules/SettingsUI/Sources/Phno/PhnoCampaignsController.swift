import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import TelegramStringFormatting
import AccountContext

/// The offers that the current user sent to many customers.
func phnoCampaignsController(context: AccountContext) -> ViewController {
    return PhnoCampaignsScreen(context: context).controller()
}

private struct PhnoCampaignsState: Equatable {
    var campaigns: [PhnoCampaign]?
    var error: PhnoError?
}

private final class PhnoCampaignsScreen {
    private let context: AccountContext
    private let state = PhnoFormState(PhnoCampaignsState())
    private let loadDisposable = MetaDisposable()
    private weak var viewController: ViewController?
    
    init(context: AccountContext) {
        self.context = context
    }
    
    deinit {
        self.loadDisposable.dispose()
    }
    
    func controller() -> ViewController {
        let controller = phnoFormController(context: self.context, state: self.state.signal, disposable: EmptyDisposable, form: { presentationData, state in
            return self.form(strings: presentationData.strings, state: state)
        })
        // Also after one was sent or deleted on the next screen.
        controller.didAppear = { [weak self] _ in
            self?.load()
        }
        self.viewController = controller
        return controller
    }
    
    private func load() {
        self.loadDisposable.set((self.context.engine.phno.campaigns()
        |> deliverOnMainQueue).start(next: { [weak self] campaigns in
            self?.state.update { state in
                state.campaigns = campaigns
                state.error = nil
            }
        }, error: { [weak self] error in
            self?.state.update { $0.error = error }
        }))
    }
    
    private func form(strings: PresentationStrings, state: PhnoCampaignsState) -> PhnoForm {
        var form = PhnoForm(title: strings.PhnoCampaign_Title)
        guard let campaigns = state.campaigns else {
            form.isLoading = state.error == nil
            form.emptyText = state.error.flatMap { phnoErrorText($0, strings: strings) }
            return form
        }
        form.sections.append([
            PhnoRow("new", .button(title: strings.PhnoCampaign_New, kind: .generic), action: {
                self.viewController?.push(PhnoCampaignCreateScreen(context: self.context).controller())
            }),
            PhnoRow("hint", .note(strings.PhnoCampaign_Hint))
        ])
        if !campaigns.isEmpty {
            form.sections.append(campaigns.map { campaign in
                let summary = strings.PhnoCampaign_Summary("\(campaign.sentCount)", "\(campaign.readCount)", "\(campaign.repliedCount)").string
                return PhnoRow("campaign\(campaign.id)", .disclosure(title: campaign.title, label: summary, isDetail: true, icon: nil), action: {
                    self.viewController?.push(PhnoCampaignInsightsScreen(context: self.context, campaign: campaign).controller())
                })
            })
        }
        return form
    }
}

// MARK: What became of one

private struct PhnoCampaignInsightsState: Equatable {
    var insights: PhnoCampaignInsights?
    var error: PhnoError?
    var isDeleting = false
}

private final class PhnoCampaignInsightsScreen {
    private let context: AccountContext
    private let campaign: PhnoCampaign
    private let state = PhnoFormState(PhnoCampaignInsightsState())
    private let loadDisposable = MetaDisposable()
    private weak var viewController: ViewController?
    
    init(context: AccountContext, campaign: PhnoCampaign) {
        self.context = context
        self.campaign = campaign
    }
    
    deinit {
        self.loadDisposable.dispose()
    }
    
    func controller() -> ViewController {
        let controller = phnoFormController(context: self.context, state: self.state.signal, disposable: EmptyDisposable, form: { presentationData, state in
            return self.form(presentationData: presentationData, state: state)
        })
        controller.didAppear = { [weak self] _ in
            self?.load()
        }
        self.viewController = controller
        return controller
    }
    
    private func load() {
        self.loadDisposable.set((self.context.engine.phno.campaignInsights(id: self.campaign.id)
        |> deliverOnMainQueue).start(next: { [weak self] insights in
            self?.state.update { state in
                state.insights = insights
                state.error = nil
            }
        }, error: { [weak self] error in
            self?.state.update { $0.error = error }
        }))
    }
    
    private func form(presentationData: PresentationData, state: PhnoCampaignInsightsState) -> PhnoForm {
        let strings = presentationData.strings
        var form = PhnoForm(title: self.campaign.title)
        guard let insights = state.insights else {
            form.isLoading = state.error == nil
            form.emptyText = state.error.flatMap { phnoErrorText($0, strings: strings) }
            return form
        }
        let campaign = insights.campaign
        let date = stringForMediumDate(timestamp: campaign.date, strings: strings, dateTimeFormat: presentationData.dateTimeFormat)
        form.sections.append((campaign.message.isEmpty ? [] : [PhnoRow("message", .text(campaign.message))]) + [PhnoRow("date", .note(date))])
        let counts: [(id: String, title: String, count: Int32)] = [
            ("sent", strings.PhnoCampaign_Sent, campaign.sentCount),
            ("delivered", strings.PhnoCampaign_Delivered, campaign.deliveredCount),
            ("read", strings.PhnoCampaign_Read, campaign.readCount),
            ("replied", strings.PhnoCampaign_Replied, campaign.repliedCount),
            ("stopped", strings.PhnoCampaign_Stopped, campaign.stoppedCount),
            ("skipped", strings.PhnoCampaign_Skipped, campaign.skippedCount)
        ]
        form.sections.append(counts.map { item in
            return PhnoRow(item.id, .value(title: item.title, label: "\(item.count)"))
        })
        if !insights.recipients.isEmpty {
            form.sections.append([PhnoRow("recipients", .header(strings.PhnoCampaign_SentTo.uppercased()))] + insights.recipients.map { recipient in
                return PhnoRow("peer\(recipient.peer.id.toInt64())", .person(recipient.peer, label: self.title(recipient.status, strings: strings), isChecked: nil))
            })
        }
        form.sections.append([PhnoRow("delete", .button(title: strings.Common_Delete, kind: state.isDeleting ? .disabled : .destructive), action: {
            self.confirmDelete()
        })])
        return form
    }
    
    private func title(_ status: PhnoCampaignRecipient.Status, strings: PresentationStrings) -> String {
        switch status {
        case .sent:
            return strings.PhnoCampaign_Sent
        case .delivered:
            return strings.PhnoCampaign_Delivered
        case .read:
            return strings.PhnoCampaign_Read
        case .replied:
            return strings.PhnoCampaign_Replied
        case .stopped:
            return strings.PhnoCampaign_Stopped
        }
    }
    
    private func confirmDelete() {
        let strings = self.context.sharedContext.currentPresentationData.with { $0 }.strings
        self.viewController?.present(phnoActionSheet(context: self.context, title: strings.PhnoCampaign_DeleteConfirm, items: [
            (strings.Common_Delete, true, { self.delete() })
        ]), in: .window(.root))
    }
    
    private func delete() {
        guard !self.state.current.isDeleting else {
            return
        }
        let context = self.context
        self.state.update { $0.isDeleting = true }
        let _ = (context.engine.phno.deleteCampaign(id: self.campaign.id)
        |> deliverOnMainQueue).startStandalone(error: { [weak self] error in
            self?.state.update { $0.isDeleting = false }
            context.sharedContext.presentGlobalController(phnoErrorAlert(context: context, error: error), nil)
        }, completed: { [weak self] in
            self?.viewController?.dismiss()
        })
    }
}
