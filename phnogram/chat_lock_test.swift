// Checks which step the lock screen starts with, and a locked group that becomes a supergroup. On a Mac:
//
//   swiftc -parse-as-library phnogram/chat_lock_test.swift \
//     submodules/TelegramCore/Sources/TelegramEngine/Phno/PhnoChatLockRules.swift -o /tmp/lock && /tmp/lock

import Foundation

@main
struct ChatLockTest {
    static var failures = 0
    
    static func same<T: Equatable>(_ got: T, _ wanted: T, line: Int = #line) {
        if got != wanted {
            self.failures += 1
            print("FAILED in line \(line): got \(got), wanted \(wanted)")
        }
    }
    
    static func step(hasCode: Bool = false, isListKnown: Bool = true, hasLockedChats: Bool = false, isOwnerProven: Bool = false) -> PhnoChatLockRules.Step {
        return PhnoChatLockRules.step(hasCode: hasCode, isListKnown: isListKnown, hasLockedChats: hasLockedChats, isOwnerProven: isOwnerProven)
    }
    
    static func main() {
        self.same(self.step(), .newCode)
        self.same(self.step(hasCode: true, isListKnown: false), .enterCode)
        // A new device must never set a code of its own before it knows what other devices locked.
        self.same(self.step(isListKnown: false), .loading)
        self.same(self.step(hasLockedChats: true), .proveOwner)
        self.same(self.step(hasLockedChats: true, isOwnerProven: true), .newCode)
        
        self.same(PhnoChatLockRules.idsAfterUpgrade([1, 2], from: 2, to: 3), [1, 2, 3])
        self.same(PhnoChatLockRules.idsAfterUpgrade([1, 2, 3], from: 2, to: 3), nil)
        self.same(PhnoChatLockRules.idsAfterUpgrade([1], from: 2, to: 3), nil)
        
        self.same(PhnoChatLockRules.resetWait(errorCode: "CHAT_LOCK_RESET_WAIT_604800"), 604_800)
        self.same(PhnoChatLockRules.resetWait(errorCode: "CODE_INVALID"), nil)
        
        guard self.failures == 0 else {
            exit(1)
        }
        print("OK")
    }
}
