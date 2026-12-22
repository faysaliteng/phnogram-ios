import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import AccountContext
import ComponentFlow
import AlertComponent
import AlertInputFieldComponent

/// Asks for the 2-step password and orders the copy of the account's data with it.
func phnoDataPasswordController(context: AccountContext, failed: @escaping (PhnoDataExportError) -> Void, completed: @escaping () -> Void) -> ViewController {
    let presentationData = context.sharedContext.currentPresentationData.with { $0 }
    let strings = presentationData.strings
    
    let inputState = AlertInputFieldComponent.ExternalState()
    let isInProgress = ValuePromise<Bool>(false)
    let isEnabled: Signal<Bool, NoError> = combineLatest(inputState.valueSignal, isInProgress.get())
    |> map { value, isInProgress in
        return !value.isEmpty && !isInProgress
    }
    
    var applyImpl: (() -> Void)?
    let content: [AnyComponentWithIdentity<AlertComponentEnvironment>] = [
        AnyComponentWithIdentity(id: "title", component: AnyComponent(
            AlertTitleComponent(title: strings.PhnoData_Request)
        )),
        AnyComponentWithIdentity(id: "text", component: AnyComponent(
            AlertTextComponent(content: .plain(strings.PhnoData_PasswordText))
        )),
        AnyComponentWithIdentity(id: "input", component: AnyComponent(
            AlertInputFieldComponent(
                context: context,
                placeholder: strings.LoginPassword_PasswordPlaceholder,
                isSecureTextEntry: true,
                autocapitalizationType: .none,
                autocorrectionType: .no,
                isInitiallyFocused: true,
                externalState: inputState,
                returnKeyAction: {
                    applyImpl?()
                }
            )
        ))
    ]
    
    let disposable = MetaDisposable()
    let controller = AlertScreen(
        configuration: AlertScreen.Configuration(allowInputInset: true),
        content: content,
        actions: [
            .init(title: strings.Common_Cancel),
            .init(title: strings.Common_Done, type: .default, action: {
                applyImpl?()
            }, autoDismiss: false, isEnabled: isEnabled, progress: isInProgress.get())
        ],
        updatedPresentationData: (initial: presentationData, signal: context.sharedContext.presentationData)
    )
    controller.dismissed = { _ in
        disposable.dispose()
    }
    
    var isChecking = false
    applyImpl = { [weak controller] in
        let password = inputState.value
        guard !isChecking, !password.isEmpty else {
            return
        }
        isChecking = true
        isInProgress.set(true)
        disposable.set((context.engine.privacy.phnoOrderDataExport(password: password)
        |> deliverOnMainQueue).start(error: { error in
            isChecking = false
            isInProgress.set(false)
            if error == .invalidPassword {
                inputState.animateError()
            } else {
                controller?.dismiss(completion: nil)
                failed(error)
            }
        }, completed: {
            controller?.dismiss(completion: nil)
            completed()
        }))
    }
    return controller
}
