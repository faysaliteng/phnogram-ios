import Foundation
import UIKit
import AsyncDisplayKit
import Display
import TelegramPresentationData
import AccountContext

/// The licence of the app and of the libraries in it. The text is written by phnogram/make_licences.py.
public final class PhnoLicencesController: ViewController {
    private let textView = UITextView()
    private let presentationData: PresentationData
    
    public init(context: AccountContext) {
        self.presentationData = context.sharedContext.currentPresentationData.with { $0 }
        super.init(navigationBarPresentationData: NavigationBarPresentationData(presentationData: self.presentationData))
        
        self.title = self.presentationData.strings.PhnoLicences_Title
        self.statusBar.statusBarStyle = self.presentationData.theme.rootController.statusBarStyle.style
        self.scrollToTop = { [weak self] in
            self?.textView.setContentOffset(.zero, animated: true)
        }
    }
    
    required public init(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override public func loadDisplayNode() {
        self.displayNode = ASDisplayNode()
        self.displayNode.backgroundColor = self.presentationData.theme.list.plainBackgroundColor
        self.textView.backgroundColor = .clear
        self.textView.textColor = self.presentationData.theme.list.itemPrimaryTextColor
        self.textView.font = UIFontMetrics(forTextStyle: .footnote).scaledFont(for: .systemFont(ofSize: 13.0))
        self.textView.isEditable = false
        self.textView.alwaysBounceVertical = true
        self.textView.textContainerInset = UIEdgeInsets(top: 12.0, left: 12.0, bottom: 12.0, right: 12.0)
        self.textView.contentInsetAdjustmentBehavior = .never
        self.textView.text = phnoLicenceNotices
        self.displayNode.view.addSubview(self.textView)
        self.displayNodeDidLoad()
    }
    
    override public func containerLayoutUpdated(_ layout: ContainerViewLayout, transition: ContainedViewLayoutTransition) {
        super.containerLayoutUpdated(layout, transition: transition)
        
        let top = self.navigationLayout(layout: layout).navigationFrame.maxY
        let width = layout.size.width - layout.safeInsets.left - layout.safeInsets.right
        self.textView.frame = CGRect(x: layout.safeInsets.left, y: top, width: width, height: max(0.0, layout.size.height - top - layout.intrinsicInsets.bottom))
    }
}
