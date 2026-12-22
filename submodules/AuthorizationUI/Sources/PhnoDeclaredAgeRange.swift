import Foundation
import UIKit
import SwiftSignalKit
import TelegramCore
#if canImport(DeclaredAgeRange)
import DeclaredAgeRange
#endif

/// Asks iOS for the person's age range; iOS shows its own question. nil before iOS 26, when the person does not share it, and
/// in a build without Apple's `declared-age-range` entitlement: the sign-up then goes on as before.
/// shortcut: asked at sign-up only; ask signed-in people too when a law requires it.
func phnoDeclaredAgeRange(in controller: UIViewController) -> Signal<PhnoAgeRange?, NoError> {
    #if canImport(DeclaredAgeRange)
    guard #available(iOS 26.0, *) else {
        return .single(nil)
    }
    return Signal<PhnoAgeRange?, NoError> { subscriber in
        let task = Task { @MainActor in
            var result: PhnoAgeRange?
            do {
                let response = try await AgeRangeService.shared.requestAgeRange(ageGates: 13, 16, 18, in: controller)
                if case let .sharing(range) = response {
                    result = PhnoAgeRange(lowerBound: range.lowerBound, upperBound: range.upperBound)
                }
            } catch {
                Logger.shared.log("PhnoAgeRange", "not available: \(error)")
            }
            subscriber.putNext(result)
            subscriber.putCompletion()
        }
        return ActionDisposable {
            task.cancel()
        }
    }
    |> runOn(Queue.mainQueue())
    #else
    return .single(nil)
    #endif
}
