import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import PresentationDataUtils
import AccountContext
import ComponentFlow
import AlertComponent
import AlertInputFieldComponent

/// Asks for the 2-step password and orders the copy of the account's data with it.
func phnoDataPasswordController(context: AccountContext, failed: @escaping (PhnoDataExportError) -> Void, completed: @escaping () -> Void) -> ViewController {
    let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
    return passwordController(context: context, title: strings.PhnoData_Request, text: strings.PhnoData_PasswordText, check: { password in
        return context.engine.privacy.phnoOrderDataExport(password: password)
    }, cancelled: {}, failed: failed, completed: completed)
}

/// Asks for the 2-step password before a change that needs it. `completion` is called once.
public func phnoPasswordProofController(context: AccountContext, completion: @escaping (Bool) -> Void) -> ViewController {
    let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
    return passwordController(context: context, title: strings.OwnershipTransfer_EnterPassword, text: strings.OwnershipTransfer_EnterPasswordText, check: { password in
        return context.engine.auth.requestTwoStepVerifiationSettings(password: password)
        |> mapError { error -> PhnoDataExportError in
            switch error {
            case .limitExceeded:
                return .tooSoon
            case .invalidPassword:
                return .invalidPassword
            case .generic:
                return .generic
            }
        }
        |> ignoreValues
    }, cancelled: {
        completion(false)
    }, failed: { error in
        completion(false)
        let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
        context.sharedContext.presentGlobalController(textAlertController(
            context: context,
            title: nil,
            text: error == .tooSoon ? strings.LoginPassword_FloodError : strings.Login_UnknownError,
            actions: [TextAlertAction(type: .defaultAction, title: strings.Common_OK, action: {})]
        ), nil)
    }, completed: {
        completion(true)
    })
}

private func passwordController(
    context: AccountContext,
    title: String,
    text: String,
    check: @escaping (String) -> Signal<Never, PhnoDataExportError>,
    cancelled: @escaping () -> Void,
    failed: @escaping (PhnoDataExportError) -> Void,
    completed: @escaping () -> Void
) -> ViewController {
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
            AlertTitleComponent(title: title)
        )),
        AnyComponentWithIdentity(id: "text", component: AnyComponent(
            AlertTextComponent(content: .plain(text))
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
    var isFinished = false
    controller.dismissed = { _ in
        disposable.dispose()
        if !isFinished {
            isFinished = true
            cancelled()
        }
    }
    
    var isChecking = false
    applyImpl = { [weak controller] in
        let password = inputState.value
        guard !isChecking, !password.isEmpty else {
            return
        }
        isChecking = true
        isInProgress.set(true)
        disposable.set((check(password)
        |> deliverOnMainQueue).start(error: { error in
            isChecking = false
            isInProgress.set(false)
            if error == .invalidPassword {
                inputState.animateError()
            } else {
                isFinished = true
                controller?.dismiss(completion: nil)
                failed(error)
            }
        }, completed: {
            isFinished = true
            controller?.dismiss(completion: nil)
            completed()
        }))
    }
    return controller
}
