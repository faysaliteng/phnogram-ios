import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import AccountContext

/// The system's photo picker, which needs no access to the photo library. Keep a reference while it is open.
final class PhnoPhotoPicker: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    private let picked: (UIImage) -> Void
    
    init(picked: @escaping (UIImage) -> Void) {
        self.picked = picked
        super.init()
    }
    
    func present(context: AccountContext) {
        let picker = UIImagePickerController()
        picker.sourceType = .photoLibrary
        picker.delegate = self
        context.sharedContext.mainWindow?.presentNative(picker)
    }
    
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
        picker.dismiss(animated: true, completion: nil)
        if let image = info[.originalImage] as? UIImage {
            self.picked(image)
        }
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true, completion: nil)
    }
}

/// The upright picture, no larger than `maxSide` on either side. See-through parts become white if it is opaque.
func phnoScaledImage(_ image: UIImage, maxSide: CGFloat, isOpaque: Bool = true) -> UIImage {
    let pixels = CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
    let factor = min(1.0, maxSide / max(pixels.width, pixels.height, 1.0))
    let size = CGSize(width: max(1.0, floor(pixels.width * factor)), height: max(1.0, floor(pixels.height * factor)))
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1.0
    format.opaque = isOpaque
    return UIGraphicsImageRenderer(size: size, format: format).image { context in
        if isOpaque {
            UIColor.white.setFill()
            context.fill(CGRect(origin: CGPoint(), size: size))
        }
        image.draw(in: CGRect(origin: CGPoint(), size: size))
    }
}

/// Sends a picked picture to the server, which answers with the photo to put into a product or an event.
func phnoUploadImage(context: AccountContext, image: UIImage) -> Signal<PhnogramMediaImage, PhnoError> {
    let scaled = phnoScaledImage(image, maxSide: 1280.0)
    guard let data = scaled.jpegData(compressionQuality: 0.85) else {
        return .fail(.generic)
    }
    return context.engine.phno.uploadPhoto(jpegData: data, dimensions: PixelDimensions(width: Int32(scaled.size.width), height: Int32(scaled.size.height)))
}
