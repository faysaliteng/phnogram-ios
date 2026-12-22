import Foundation
import UIKit
import Display
import TelegramCore
import SwiftSignalKit
import AppBundle
import PersistentStringHash

private let randomColors = [UIColor(rgb: 0xe56cd5), UIColor(rgb: 0xf89440), UIColor(rgb: 0x9986ff), UIColor(rgb: 0x44b3f5), UIColor(rgb: 0x6dc139), UIColor(rgb: 0xff5d5a), UIColor(rgb: 0xf87aad), UIColor(rgb: 0x6e82b3), UIColor(rgb: 0xf5ba21)]

private let venueColors: [String: UIColor] = [
    "building/medical": UIColor(rgb: 0x43b3f4), // light blue?
    "building/gym": UIColor(rgb: 0x43b3f4), // light blue?
    "arts_entertainment": UIColor(rgb: 0xaf52de), // purple
    "travel/bedandbreakfast": UIColor(rgb: 0x9987ff),
    "travel/hotel": UIColor(rgb: 0x9987ff),
    "travel/hostel": UIColor(rgb: 0x9987ff),
    "travel/resort": UIColor(rgb: 0x9987ff),
    "building": UIColor(rgb: 0x6e81b2),
    "education": UIColor(rgb: 0xa57348),
    "event": UIColor(rgb: 0x959595),
    "food": UIColor(rgb: 0xff9500), // orange
    "education/cafeteria": UIColor(rgb: 0xff9500), // orange
    "nightlife": UIColor(rgb: 0xaf52de), // purple
    "travel/hotel_bar": UIColor(rgb: 0xaf52de), // purple
    "parks_outdoors": UIColor(rgb: 0x6cc138), // green
    "shops": UIColor(rgb: 0xffb300),
    "travel": UIColor(rgb: 0x1c9fff),
    "work": UIColor(rgb: 0xad7854),
    "home": UIColor(rgb: 0x00aeef)
]

public func venueIconColor(type: String) -> UIColor {
    if type.isEmpty {
        return UIColor(rgb: 0x008df2)
    }
    if let color = venueColors[type] {
        return color
    }
    let generalType = type.components(separatedBy: "/").first ?? type
    if let color = venueColors[generalType] {
        return color
    }
    
    let index = Int(abs(Int32(bitPattern: UInt32(clamping: type.persistentHashValue))) % Int32(randomColors.count))
    return randomColors[index]
}

public struct VenueIconArguments: TransformImageCustomArguments {
    let defaultBackgroundColor: UIColor
    let defaultForegroundColor: UIColor
    
    public init(defaultBackgroundColor: UIColor, defaultForegroundColor: UIColor) {
        self.defaultBackgroundColor = defaultBackgroundColor
        self.defaultForegroundColor = defaultForegroundColor
    }
    
    public func serialized() -> NSArray {
        let array = NSMutableArray()
        array.add(self.defaultBackgroundColor)
        array.add(self.defaultForegroundColor)
        return array
    }
}

public func venueIcon(engine: TelegramEngine, type: String, flag: String? = nil, background: Bool) -> Signal<(TransformImageArguments) -> DrawingContext?, NoError> {
    // Phnogram: only the app's own icons; upstream loads one per type from another company's server.
    return .single({ arguments in
        guard let context = DrawingContext(size: arguments.drawingSize, clear: true) else {
            return nil
        }
        
        let backgroundColor: UIColor
        let foregroundColor: UIColor
        if type.isEmpty || type == "building/default", let customArguments = arguments.custom as? VenueIconArguments {
            backgroundColor = customArguments.defaultBackgroundColor
            foregroundColor = customArguments.defaultForegroundColor
        } else {
            backgroundColor = venueIconColor(type: type)
            foregroundColor = UIColor.white
        }
            
        context.withFlippedContext { c in
            if background {
                c.setFillColor(backgroundColor.cgColor)
                c.fillEllipse(in: CGRect(origin: CGPoint(), size: arguments.drawingRect.size))
            }
            let boundsSize = CGSize(width: arguments.drawingRect.size.width - 4.0 * 2.0, height: arguments.drawingRect.size.height - 4.0 * 2.0)
            if let flag {
                let attributedString = NSAttributedString(string: flag, attributes: [NSAttributedString.Key.font: Font.regular(22.0), NSAttributedString.Key.foregroundColor: UIColor.white])
                
                let line = CTLineCreateWithAttributedString(attributedString)
                let lineBounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
                
                let bounds = CGRect(origin: .zero, size: boundsSize)
                let lineOrigin = CGPoint(x: floorToScreenPixels((bounds.size.width - lineBounds.size.width) / 2.0), y: floorToScreenPixels((bounds.size.height - lineBounds.size.height) / 2.0))
                
                c.translateBy(x: lineOrigin.x + 3.0, y: lineOrigin.y + 7.0)
                CTLineDraw(line, c)
            } else {
                let image: UIImage?
                switch type {
                    case "home":
                        image = UIImage(bundleImageName: "Location/HomeIcon")
                    case "work":
                        image = UIImage(bundleImageName: "Location/WorkIcon")
                    default:
                        image = UIImage(bundleImageName: "Chat/Message/LocationPinForeground")
                }
                if let image = image, let pinImage = generateTintedImage(image: image, color: foregroundColor), let cgImage = pinImage.cgImage {
                    let fittedSize = image.size.aspectFitted(boundsSize)
                    c.draw(cgImage, in: CGRect(origin: CGPoint(x: floor((arguments.drawingRect.width - fittedSize.width) / 2.0), y: floor((arguments.drawingRect.height - fittedSize.height) / 2.0)), size: fittedSize))
                }
            }
        }
                    
        return context
    })
}
