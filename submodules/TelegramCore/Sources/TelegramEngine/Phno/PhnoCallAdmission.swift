import Foundation

/// How waiting for the host of a call ended.
public enum PhnoCallAdmission {
    case admitted
    case declined
    /// Nobody decided in time.
    case expired
    /// There is no such call any more, or this person was taken out of it.
    case callEnded
    
    /// What a refused check means. Nil keeps the person waiting: anything unknown may pass.
    init?(errorCode: String) {
        switch errorCode {
        case "GROUPCALL_JOIN_DECLINED":
            self = .declined
        case "GROUPCALL_JOIN_TIMEOUT":
            self = .expired
        case "GROUPCALL_INVALID", "GROUPCALL_FORBIDDEN":
            self = .callEnded
        default:
            return nil
        }
    }
}
