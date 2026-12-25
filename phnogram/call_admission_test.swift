// Checks which refusals end the wait for the host of a call. On a Mac:
//
//   swiftc -parse-as-library phnogram/call_admission_test.swift \
//     submodules/TelegramCore/Sources/TelegramEngine/Phno/PhnoCallAdmission.swift -o /tmp/admission && /tmp/admission

import Foundation

@main
struct CallAdmissionTest {
    static func main() {
        let wanted: [(String, PhnoCallAdmission?)] = [
            ("GROUPCALL_JOIN_DECLINED", .declined),
            ("GROUPCALL_JOIN_TIMEOUT", .expired),
            ("GROUPCALL_INVALID", .callEnded),
            ("GROUPCALL_FORBIDDEN", .callEnded),
            // These may pass, so the person goes on waiting.
            ("FLOOD_WAIT_3", nil),
            ("INTERNAL_SERVER_ERROR", nil),
            ("", nil)
        ]
        for (code, admission) in wanted where PhnoCallAdmission(errorCode: code) != admission {
            print("FAILED: \(code)")
            exit(1)
        }
        print("OK")
    }
}
