import Foundation

private var phnogramApiLogger: (String) -> Void = { _ in }

public func setPhnogramApiLogger(_ f: @escaping (String) -> Void) {
    phnogramApiLogger = f
}

func phnogramApiLog(_ what: @autoclosure () -> String) {
    phnogramApiLogger(what())
}
