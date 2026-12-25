import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import AccountContext

/// What a business can set up. Upstream's page for it sells a subscription, which this app does not have.
public func phnoBusinessController(context: AccountContext) -> ViewController {
    return PhnoBusinessScreen(context: context).controller()
}

private final class PhnoBusinessScreen {
    private let context: AccountContext
    private let openDisposable = MetaDisposable()
    private weak var viewController: ViewController?
    
    init(context: AccountContext) {
        self.context = context
    }
    
    deinit {
        self.openDisposable.dispose()
    }
    
    func controller() -> ViewController {
        let controller = phnoFormController(context: self.context, state: self.context.engine.data.subscribe(PhnogramEngine.EngineData.Item.Configuration.App()), disposable: EmptyDisposable, form: { presentationData, appConfiguration in
            return self.form(strings: presentationData.strings, appConfiguration: appConfiguration)
        })
        self.viewController = controller
        return controller
    }
    
    // MARK: Form
    
    private func form(strings: PresentationStrings, appConfiguration: AppConfiguration) -> PhnoForm {
        var form = PhnoForm(title: strings.Settings_Business)
        form.sections.append([
            self.row("location", strings.Business_Location, { self.openLocation() }),
            self.row("hours", strings.Business_OpeningHours, { self.openHours() }),
            self.row("intro", strings.Business_Intro, { self.openIntro() }),
            self.row("links", strings.Business_Links, { self.openLinks() }),
            PhnoRow("about", .note(strings.PhnoBusiness_About))
        ])
        let plan = appConfiguration.data?["phno_plan"] as? [String: Any]
        let hasPlan = (plan?["active_until"] as? Double ?? 0.0) > Date().timeIntervalSince1970
        form.sections.append([
            self.row("replies", strings.Business_QuickReplies, { self.openQuickReplies() }),
            self.row("greeting", strings.Business_GreetingMessages, { self.openAutomaticMessage(isAway: false, hasPlan: hasPlan) }),
            self.row("away", strings.Business_AwayMessages, { self.openAutomaticMessage(isAway: true, hasPlan: hasPlan) }),
            self.row("chatbots", strings.Business_ChatbotsItem, { self.openChatbots() }),
            PhnoRow("plan", .note(strings.PhnoBusiness_NeedPlan))
        ])
        var customers = [self.row("lists", strings.PhnoBroadcast_Title, { self.push(phnoBroadcastListsController(context: self.context)) })]
        if appConfiguration.data?["phno_api_layer"] as? Double ?? 0 >= PhnoApiLayer.business {
            customers.append(self.row("campaigns", strings.PhnoCampaign_Title, { self.push(phnoCampaignsController(context: self.context)) }))
            customers.append(self.row("chips", strings.PhnoChips_Title, { self.push(phnoQuickButtonsController(context: self.context)) }))
        }
        form.sections.append(customers)
        return form
    }
    
    private func row(_ id: String, _ title: String, _ action: @escaping () -> Void) -> PhnoRow {
        return PhnoRow(id, .disclosure(title: title, label: "", isDetail: false, icon: nil), action: action)
    }
    
    // MARK: Opening
    
    private func push(_ controller: ViewController) {
        self.viewController?.push(controller)
    }
    
    /// Opens the screen once its data is there. A second tap replaces the first.
    private func open<T>(_ data: Signal<T, NoError>, _ screen: @escaping (T) -> ViewController) {
        self.openDisposable.set((data
        |> take(1)
        |> deliverOnMainQueue).start(next: { [weak self] value in
            self?.push(screen(value))
        }))
    }
    
    private func openLocation() {
        let context = self.context
        self.open(context.engine.data.get(PhnogramEngine.EngineData.Item.Peer.BusinessLocation(id: context.account.peerId)), { value in
            return context.sharedContext.makeBusinessLocationSetupScreen(context: context, initialValue: value, completion: { _ in })
        })
    }
    
    private func openHours() {
        let context = self.context
        self.open(context.engine.data.get(PhnogramEngine.EngineData.Item.Peer.BusinessHours(id: context.account.peerId)), { value in
            return context.sharedContext.makeBusinessHoursSetupScreen(context: context, initialValue: value, completion: { _ in })
        })
    }
    
    private func openIntro() {
        let context = self.context
        self.open(context.sharedContext.makeBusinessIntroSetupScreenInitialData(context: context), { data in
            return context.sharedContext.makeBusinessIntroSetupScreen(context: context, initialData: data)
        })
    }
    
    private func openLinks() {
        let context = self.context
        self.open(context.sharedContext.makeBusinessLinksSetupScreenInitialData(context: context), { data in
            return context.sharedContext.makeBusinessLinksSetupScreen(context: context, initialData: data)
        })
    }
    
    private func openQuickReplies() {
        let context = self.context
        self.open(context.sharedContext.makeQuickReplySetupScreenInitialData(context: context), { data in
            return context.sharedContext.makeQuickReplySetupScreen(context: context, initialData: data)
        })
    }
    
    private func openAutomaticMessage(isAway: Bool, hasPlan: Bool) {
        let context = self.context
        guard hasPlan else {
            let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
            self.viewController?.present(phnoTextAlert(context: context, text: strings.PhnoBusiness_NeedPlan), in: .window(.root))
            return
        }
        self.open(context.sharedContext.makeAutomaticBusinessMessageSetupScreenInitialData(context: context), { data in
            return context.sharedContext.makeAutomaticBusinessMessageSetupScreen(context: context, initialData: data, isAwayMode: isAway)
        })
    }
    
    private func openChatbots() {
        let context = self.context
        self.open(context.sharedContext.makeChatbotSetupScreenInitialData(context: context), { data in
            return context.sharedContext.makeChatbotSetupScreen(context: context, initialData: data)
        })
    }
}
