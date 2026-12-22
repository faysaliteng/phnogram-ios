import Foundation
import Postbox
import SwiftSignalKit
import ManagedFile

/// Asks before a picture or video leaves the device with its metadata. Without an explicit yes it does not.
///
/// shortcut: one question for each file; ask once for a whole album if sending many raw photos becomes common.
public enum PhnoUploadConsent {
    /// Shows the warning and answers exactly once. Set by the app and by the share extension; without it nothing is sent.
    public static var showWarning: ((_ answer: @escaping (Bool) -> Void) -> Void)?
    
    // Used on the main queue only.
    private static var waiting: [(Bool) -> Void] = []
    
    static func ask(_ answer: @escaping (Bool) -> Void) {
        Queue.mainQueue().async {
            guard self.showWarning != nil else {
                answer(false)
                return
            }
            self.waiting.append(answer)
            if self.waiting.count == 1 {
                self.showNext()
            }
        }
    }
    
    private static func showNext() {
        guard let answer = self.waiting.first else {
            return
        }
        self.showWarning?({ isAllowed in
            Queue.mainQueue().async {
                answer(isAllowed)
                self.waiting.removeFirst()
                self.showNext()
            }
        })
    }
}

/// What multipartUpload sends: pictures and videos without their metadata, everything else as it comes. Every upload goes
/// through here, also the ones for secret chats (before they are encrypted) and pictures sent as files.
///
/// shortcut: a video is sent once it is converted completely, not while that goes on; clean it piece by piece if waiting
/// for long videos becomes a problem.
func phnoUploadDataWithoutMetadata(_ signal: Signal<MultipartUploadData, NoError>, failed: @escaping () -> Void) -> Signal<MultipartUploadData, NoError> {
    return Signal { subscriber in
        // Used on this queue only.
        let queue = Queue()
        var isStreamed = false
        var isDone = false
        let file = TempBox.shared.tempFile(fileName: "upload")
        
        let disposable = (signal
        |> deliverOn(queue)).start(next: { data in
            if isDone {
                return
            }
            if !isStreamed {
                isStreamed = PhnoMediaScrub.canStream(head: data.head)
            }
            if isStreamed {
                subscriber.putNext(data)
                return
            }
            guard data.complete else {
                return
            }
            isDone = true
            do {
                subscriber.putNext(try data.withoutMetadata(output: file.path))
            } catch is PhnoMediaScrub.Unreadable {
                PhnoUploadConsent.ask { isAllowed in
                    if isAllowed {
                        subscriber.putNext(data)
                    } else {
                        failed()
                    }
                }
            } catch {
                failed()
            }
        })
        
        return ActionDisposable {
            disposable.dispose()
            TempBox.shared.dispose(file)
        }
    }
}

private extension MultipartUploadData {
    var head: Data {
        switch self {
        case let .data(data):
            return Data(data.prefix(PhnoMediaScrub.headSize))
        case let .resourceData(data):
            guard let file = ManagedFile(queue: nil, path: data.path, mode: .read) else {
                return Data()
            }
            return file.readData(count: Int(min(data.size, Int64(PhnoMediaScrub.headSize))))
        }
    }
    
    func withoutMetadata(output: String) throws -> MultipartUploadData {
        switch self {
        case let .data(data):
            return .data(try PhnoMediaScrub.clean(data))
        case let .resourceData(data):
            guard data.size > 0, try PhnoMediaScrub.clean(path: data.path, output: output) else {
                return self
            }
            guard let size = fileSize(output) else {
                throw CocoaError(.fileReadUnknown)
            }
            return .resourceData(MediaResourceData(path: output, offset: 0, size: size, complete: true))
        }
    }
}
