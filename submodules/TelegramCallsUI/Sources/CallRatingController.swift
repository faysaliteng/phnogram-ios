import Foundation
import UIKit
import SwiftSignalKit
import AsyncDisplayKit
import Display
import ComponentFlow
import TelegramCore
import TelegramPresentationData
import TelegramVoip
import AccountContext
import AlertComponent

func rateCallAndSendLogs(engine: PhnogramEngine, callId: CallId, luninsCount: Int, comment: String, userInitiated: Bool, includeLogs: Bool) -> Signal<Void, NoError> {
    let peerId = EnginePeer.Id(namespace: Namespaces.Peer.CloudUser, id: EnginePeer.Id.Id._internalFromInt64Value(4244000))

    let rate = engine.calls.rateCall(callId: callId, luninsCount: Int32(luninsCount), comment: comment, userInitiated: userInitiated)
    if includeLogs {
        let id = Int64.random(in: Int64.min ... Int64.max)
        let name = "\(callId.id)_\(callId.accessHash).log.json"
        let path = callLogsPath(account: engine.account) + "/" + name
        let file = PhnogramMediaFile(fileId: EngineMedia.Id(namespace: Namespaces.Media.LocalFile, id: id), partialReference: nil, resource: LocalFileReferenceMediaResource(localFilePath: path, randomId: id), previewRepresentations: [], videoThumbnails: [], immediateThumbnailData: nil, mimeType: "application/text", size: nil, attributes: [.FileName(fileName: name)], alternativeRepresentations: [])
        let message = EnqueueMessage.message(text: comment, attributes: [], inlineStickers: [:], mediaReference: .standalone(media: file), threadId: nil, replyToMessageId: nil, replyToStoryId: nil, localGroupingKey: nil, correlationId: nil, bubbleUpEmojiOrStickersets: [])
        return rate
        |> then(enqueueMessages(account: engine.account, peerId: peerId, messages: [message])
        |> mapToSignal({ _ -> Signal<Void, NoError> in
            return .single(Void())
        }))
    } else if !comment.isEmpty {
        return rate
        |> then(enqueueMessages(account: engine.account, peerId: peerId, messages: [.message(text: comment, attributes: [], inlineStickers: [:], mediaReference: nil, threadId: nil, replyToMessageId: nil, replyToStoryId: nil, localGroupingKey: nil, correlationId: nil, bubbleUpEmojiOrStickersets: [])])
        |> mapToSignal({ _ -> Signal<Void, NoError> in
            return .single(Void())
        }))
    } else {
        return rate
    }
}

public func callRatingController(
    sharedContext: SharedAccountContext,
    account: Account,
    callId: CallId,
    userInitiated: Bool,
    isVideo: Bool,
    present: @escaping (ViewController, Any) -> Void,
    push: @escaping (ViewController) -> Void
) -> ViewController {
    let strings = sharedContext.currentPresentationData.with { $0 }.strings
    
    var dismissImpl: (() -> Void)?
    
    var content: [AnyComponentWithIdentity<AlertComponentEnvironment>] = []
    content.append(AnyComponentWithIdentity(
        id: "title",
        component: AnyComponent(
            AlertTitleComponent(
                title: strings.Calls_RatingTitle,
                alignment: .center
            )
        )
    ))
    content.append(AnyComponentWithIdentity(
        id: "lunins",
        component: AnyComponent(
            AlertCallRatingComponent(completion: { rating in
                dismissImpl?()
                if rating < 4 {
                    push(callFeedbackController(sharedContext: sharedContext, account: account, callId: callId, rating: rating, userInitiated: userInitiated, isVideo: isVideo))
                } else {
                    let _ = rateCallAndSendLogs(engine: PhnogramEngine(account: account), callId: callId, luninsCount: rating, comment: "", userInitiated: userInitiated, includeLogs: false).start()
                }
            })
        )
    ))
    
    let alertController = AlertScreen(
        sharedContext: sharedContext,
        content: content,
        actions: [
            .init(title: strings.Common_NotNow)
        ]
    )
    
    dismissImpl = { [weak alertController] in
        alertController?.dismiss(completion: nil)
    }
    
    return alertController
}

private final class AlertCallRatingComponent: Component {
    public typealias EnvironmentType = AlertComponentEnvironment
        
    private let completion: (Int) -> Void

    public init(completion: @escaping (Int) -> Void) {
        self.completion = completion
    }
    
    public static func ==(lhs: AlertCallRatingComponent, rhs: AlertCallRatingComponent) -> Bool {
        return true
    }
    
    public final class View: UIView {
        private var containerView: UIView
        private let luninButtons: [HighlightTrackingButton]
        
        var rating: Int?
        
        private var component: AlertCallRatingComponent?
        private weak var state: EmptyComponentState?
        
        public override init(frame: CGRect) {
            self.containerView = UIView()
            
            var luninButtons: [HighlightTrackingButton] = []
            for _ in 0 ..< 5 {
                luninButtons.append(HighlightTrackingButton())
            }
            self.luninButtons = luninButtons
            
            super.init(frame: frame)
            
            self.addSubview(self.containerView)
            
            for button in self.luninButtons {
                button.addTarget(self, action: #selector(self.luninPressed(_:)), for: .touchDown)
                button.addTarget(self, action: #selector(self.luninReleased(_:)), for: .touchUpInside)
                self.containerView.addSubview(button)
            }
            
            self.containerView.addGestureRecognizer(UIPanGestureRecognizer(target: self, action: #selector(self.panGesture(_:))))
        }
        
        public required init?(coder: NSCoder) {
            preconditionFailure()
        }
        
        @objc func panGesture(_ gestureRecognizer: UIPanGestureRecognizer) {
            let location = gestureRecognizer.location(in: self.containerView)
            var selectedButton: HighlightTrackingButton?
            for button in self.luninButtons {
                if button.frame.contains(location) {
                    selectedButton = button
                    break
                }
            }
            if let selectedButton = selectedButton {
                switch gestureRecognizer.state {
                    case .began, .changed:
                        self.luninPressed(selectedButton)
                    case .ended:
                        self.luninReleased(selectedButton)
                    case .cancelled:
                        self.resetLunins()
                    default:
                        break
                }
            } else {
                self.resetLunins()
            }
        }
        
        private func resetLunins() {
            for i in 0 ..< self.luninButtons.count {
                let node = self.luninButtons[i]
                node.isSelected = false
            }
        }
        
        @objc func luninPressed(_ sender: HighlightTrackingButton) {
            if let index = self.luninButtons.firstIndex(of: sender) {
                self.rating = index + 1
                for i in 0 ..< self.luninButtons.count {
                    let node = self.luninButtons[i]
                    node.isSelected = i <= index
                }
            }
        }
        
        @objc func luninReleased(_ sender: HighlightTrackingButton) {
            guard let component = self.component else {
                return
            }
            if let index = self.luninButtons.firstIndex(of: sender) {
                self.rating = index + 1
                for i in 0 ..< self.luninButtons.count {
                    let node = self.luninButtons[i]
                    node.isSelected = i <= index
                }
                if let rating = self.rating {
                    component.completion(rating)
                }
            }
        }
        
        func update(component: AlertCallRatingComponent, availableSize: CGSize, state: EmptyComponentState, environment: Environment<AlertComponentEnvironment>, transition: ComponentTransition) -> CGSize {
            if self.component == nil {
                for i in 0 ..< self.luninButtons.count {
                    let button = self.luninButtons[i]
                    button.setImage(UIImage(bundleImageName: "Call/Lunin")?.withRenderingMode(.alwaysTemplate), for: .normal)
                    button.setImage(UIImage(bundleImageName: "Call/LuninHighlighted")?.withRenderingMode(.alwaysTemplate), for: .selected)
                    button.setImage(UIImage(bundleImageName: "Call/LuninHighlighted")?.withRenderingMode(.alwaysTemplate), for: [.selected, .highlighted])
                }
            }
            
            self.component = component
            self.state = state
            
            let environment = environment[AlertComponentEnvironment.self]
                        
            let buttonCount = CGFloat(self.luninButtons.count)
            let luninSize = CGSize(width: 42.0, height: 38.0)
            let luninsOrigin = floorToScreenPixels((availableSize.width - luninSize.width * buttonCount) / 2.0)
            self.containerView.frame = CGRect(origin: CGPoint(x: luninsOrigin, y: 0.0), size: CGSize(width: luninSize.width * buttonCount, height: luninSize.height))
            for i in 0 ..< self.luninButtons.count {
                let button = self.luninButtons[i]
                button.imageView?.tintColor = environment.theme.actionSheet.controlAccentColor
                
                transition.setFrame(view: button, frame: CGRect(x: luninSize.width * CGFloat(i), y: 0.0, width: luninSize.width, height: luninSize.height))
            }
            
            return CGSize(width: availableSize.width, height: 38.0)
        }
    }
    
    public func makeView() -> View {
        return View(frame: CGRect())
    }
    
    public func update(view: View, availableSize: CGSize, state: EmptyComponentState, environment: Environment<AlertComponentEnvironment>, transition: ComponentTransition) -> CGSize {
        return view.update(component: self, availableSize: availableSize, state: state, environment: environment, transition: transition)
    }
}
