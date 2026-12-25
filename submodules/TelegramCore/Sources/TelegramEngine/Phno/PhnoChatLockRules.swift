import Foundation

/// The rules of the chat lock that need no account; phnogram/chat_lock_test.swift checks them.
public enum PhnoChatLockRules {
    public static let minCodeLength = 4
    
    public enum Step: Equatable {
        /// Nobody knows yet whether another device locked chats.
        case loading
        /// Chats were locked on another device: a code sent to the login email has to prove the owner first.
        case proveOwner
        case newCode
        case enterCode
    }
    
    public static func step(hasCode: Bool, isListKnown: Bool, hasLockedChats: Bool, isOwnerProven: Bool) -> Step {
        if hasCode {
            return .enterCode
        } else if !isListKnown {
            return .loading
        } else if hasLockedChats && !isOwnerProven {
            return .proveOwner
        } else {
            return .newCode
        }
    }
    
    /// A locked group that became a supergroup: the new chat is locked at once, the old one stays, so that a search does not
    /// show its messages. Nil if nothing changes.
    public static func idsAfterUpgrade<Id: Equatable>(_ ids: [Id], from oldId: Id, to newId: Id) -> [Id]? {
        guard ids.contains(oldId), !ids.contains(newId) else {
            return nil
        }
        return ids + [newId]
    }
    
    /// A login email that was added or changed cannot reset the lock for some days: the seconds that are left.
    public static func resetWait(errorCode: String) -> Int32? {
        let prefix = "CHAT_LOCK_RESET_WAIT_"
        guard errorCode.hasPrefix(prefix) else {
            return nil
        }
        return Int32(errorCode.dropFirst(prefix.count))
    }
}
