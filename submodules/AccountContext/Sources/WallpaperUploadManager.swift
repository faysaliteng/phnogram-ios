import Foundation
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData

public enum WallpaperUploadManagerStatus {
    case none
    case uploading(PhnogramWallpaper, Float)
    case uploaded(PhnogramWallpaper, PhnogramWallpaper)
    
    public var wallpaper: PhnogramWallpaper? {
        switch self {
        case let .uploading(wallpaper, _), let .uploaded(wallpaper, _):
            return wallpaper
        default:
            return nil
        }
    }
}

public protocol WallpaperUploadManager: AnyObject {
    func stateSignal() -> Signal<WallpaperUploadManagerStatus, NoError>
    func presentationDataUpdated(_ presentationData: PresentationData)
}
