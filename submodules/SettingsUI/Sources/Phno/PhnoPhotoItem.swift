import Foundation
import UIKit
import Display
import AsyncDisplayKit
import SwiftSignalKit
import TelegramCore
import ItemListUI
import AccountContext
import PhotoResources

/// A small square of a photo, for a row of a list.
func phnoThumbnailImage(context: AccountContext, photo: PhnogramMediaImage) -> Signal<UIImage?, NoError> {
    let size = CGSize(width: 40.0, height: 40.0)
    let dimensions = largestRepresentationForPhoto(photo)?.dimensions.cgSize ?? size
    return mediaGridMessagePhoto(account: context.account, userLocation: .other, photoReference: .standalone(media: photo))
    |> map { generate -> UIImage? in
        let arguments = TransformImageArguments(corners: ImageCorners(radius: 8.0), imageSize: dimensions.aspectFilled(size), boundingSize: size, intrinsicInsets: UIEdgeInsets())
        return generate(arguments)?.generateImage()
    }
}

/// The whole photo, for a screen about one product or event.
func phnoPhotoImage(context: AccountContext, photo: PhnogramMediaImage) -> Signal<UIImage?, NoError> {
    let reference = ImageMediaReference.standalone(media: photo)
    let maxSize = CGSize(width: 360.0, height: 320.0)
    let size = (largestRepresentationForPhoto(photo)?.dimensions.cgSize ?? maxSize).aspectFitted(maxSize)
    let image = chatMessagePhoto(postbox: context.account.postbox, userLocation: .other, photoReference: reference)
    |> map { generate -> UIImage? in
        let arguments = TransformImageArguments(corners: ImageCorners(radius: 12.0), imageSize: size, boundingSize: size, intrinsicInsets: UIEdgeInsets())
        return generate(arguments)?.generateImage()
    }
    return Signal { subscriber in
        let imageDisposable = image.start(next: { image in
            subscriber.putNext(image)
        })
        let fetchDisposable = chatMessagePhotoInteractiveFetched(context: context, userLocation: .other, photoReference: reference, displayAtSize: nil, storeToDownloadsPeerId: nil).start()
        return ActionDisposable {
            imageDisposable.dispose()
            fetchDisposable.dispose()
        }
    }
}

/// A photo as wide as the list, above what it belongs to.
final class PhnoPhotoItem: ListViewItem, ItemListItem {
    let image: UIImage
    let sectionId: ItemListSectionId
    let isAlwaysPlain: Bool = true
    
    init(image: UIImage, sectionId: ItemListSectionId) {
        self.image = image
        self.sectionId = sectionId
    }
    
    func nodeConfiguredForParams(async: @escaping (@escaping () -> Void) -> Void, params: ListViewItemLayoutParams, synchronousLoads: Bool, neighbors: ListViewItemNeighbors, completion: @escaping (ListViewItemNode, @escaping () -> (Signal<Void, NoError>?, (ListViewItemApply) -> Void)) -> Void) {
        async {
            let node = PhnoPhotoItemNode()
            let layout = self.layout(params: params)
            node.contentSize = layout.contentSize
            node.insets = layout.insets
            Queue.mainQueue().async {
                completion(node, {
                    return (nil, { _ in node.apply(item: self, params: params) })
                })
            }
        }
    }
    
    func updateNode(async: @escaping (@escaping () -> Void) -> Void, node: @escaping () -> ListViewItemNode, params: ListViewItemLayoutParams, neighbors: ListViewItemNeighbors, animation: ListViewItemUpdateAnimation, completion: @escaping (ListViewItemNodeLayout, @escaping (ListViewItemApply) -> Void) -> Void) {
        Queue.mainQueue().async {
            guard let node = node() as? PhnoPhotoItemNode else {
                assertionFailure()
                return
            }
            completion(self.layout(params: params), { _ in node.apply(item: self, params: params) })
        }
    }
    
    private func layout(params: ListViewItemLayoutParams) -> ListViewItemNodeLayout {
        return ListViewItemNodeLayout(contentSize: CGSize(width: params.width, height: PhnoPhotoItemNode.imageFrame(image: self.image, params: params).maxY), insets: UIEdgeInsets())
    }
}

private final class PhnoPhotoItemNode: ListViewItemNode {
    private let imageNode: ASImageNode
    
    static func imageFrame(image: UIImage, params: ListViewItemLayoutParams) -> CGRect {
        let inset: CGFloat = 16.0
        let width = max(1.0, params.width - params.leftInset - params.rightInset - inset * 2.0)
        let size = image.size.aspectFitted(CGSize(width: width, height: image.size.height))
        return CGRect(origin: CGPoint(x: params.leftInset + inset + floor((width - size.width) / 2.0), y: 8.0), size: size)
    }
    
    init() {
        self.imageNode = ASImageNode()
        self.imageNode.displaysAsynchronously = false
        self.imageNode.isUserInteractionEnabled = false
        
        super.init(layerBacked: false)
        
        self.addSubnode(self.imageNode)
    }
    
    func apply(item: PhnoPhotoItem, params: ListViewItemLayoutParams) {
        self.imageNode.image = item.image
        self.imageNode.frame = PhnoPhotoItemNode.imageFrame(image: item.image, params: params)
    }
}
