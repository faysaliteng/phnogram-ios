import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import AccountContext

private let codeLength = 8
/// Room for the dash or space that people type between the characters.
private let maxCodeLength = 12

private struct PhnoLinkDeviceState: Equatable {
    var code = ""
    var isBusy = false
    
    var canLink: Bool {
        return !self.isBusy && self.code.filter { $0.isASCII && ($0.isLetter || $0.isNumber) }.count == codeLength
    }
}

/// Links a device by the code below its QR code.
func phnoLinkDeviceController(context: AccountContext, activeSessionsContext: ActiveSessionsContext) -> ViewController {
    let state = PhnoFormState(PhnoLinkDeviceState())
    let disposable = MetaDisposable()
    weak var viewController: ViewController?
    
    let link: () -> Void = {
        guard state.current.canLink else {
            return
        }
        let code = state.current.code
        state.update { $0.isBusy = true }
        disposable.set((context.engine.phno.acceptLoginCode(code, activeSessionsContext: activeSessionsContext)
        |> deliverOnMainQueue).start(error: { error in
            state.update { $0.isBusy = false }
            let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
            let text: String
            if error.code.hasPrefix("FLOOD_WAIT") {
                text = strings.PhnoLinkDevice_TooMany
            } else if error.code.hasPrefix("AUTH_") {
                text = strings.PhnoLinkDevice_Invalid
            } else {
                text = phnoErrorText(error, strings: strings)
            }
            viewController?.present(phnoTextAlert(context: context, text: text), in: .window(.root))
        }, completed: {
            let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
            context.sharedContext.presentGlobalController(phnoTextAlert(context: context, text: strings.PhnoLinkDevice_Done), nil)
            viewController?.dismiss()
        }))
    }
    
    let controller = phnoFormController(context: context, state: state.signal, disposable: disposable, form: { presentationData, value in
        let strings = presentationData.strings
        var form = PhnoForm(title: strings.PhnoLinkDevice_Title)
        form.sections = [
            [
                PhnoRow("code", .input(title: "", text: value.code, placeholder: strings.PhnoLinkDevice_Code, type: .regular(capitalization: false, autocorrection: false), maxLength: maxCodeLength), action: link, textUpdated: { text in
                    state.update { $0.code = text.uppercased() }
                }),
                PhnoRow("hint", .note(strings.PhnoLinkDevice_Hint))
            ],
            [PhnoRow("link", .button(title: strings.PhnoLinkDevice_Button, kind: value.canLink ? .generic : .disabled), action: link)]
        ]
        return form
    })
    viewController = controller
    return controller
}
