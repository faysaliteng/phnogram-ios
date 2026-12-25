// Checks the amounts of the shop, with the cases of the Android and web apps. On a Mac:
//
//   swiftc -parse-as-library phnogram/money_test.swift \
//     submodules/TelegramCore/Sources/TelegramEngine/Phno/PhnoMoney.swift -o /tmp/money && /tmp/money

import Foundation

@main
struct MoneyTest {
    static var failures = 0
    
    static func same<T: Equatable>(_ got: T, _ wanted: T, line: Int = #line) {
        if got != wanted {
            self.failures += 1
            print("FAILED in line \(line): got \(got), wanted \(wanted)")
        }
    }
    
    static func main() {
        self.same(PhnoMoney.split(1000, count: 3, currency: "USD"), [334, 333, 333])
        self.same(PhnoMoney.split(900, count: 3, currency: "USD"), [300, 300, 300])
        self.same(PhnoMoney.split(100_000, count: 3, currency: "JPY"), [33_400, 33_300, 33_300])
        self.same(PhnoMoney.split(200, count: 3, currency: "JPY"), [100, 100, 0])
        self.same(PhnoMoney.split(200, count: 0, currency: "USD"), [])
        
        let amounts: [(String, Int64?)] = [("12.5", 1250), ("12,50", 1250), (" 12 ", 1200), ("12.05", 1205), ("0", 0), ("1.234", nil), ("12.", nil), (".5", nil), ("1.2.3", nil), ("-1", nil), ("+1", nil), ("1.+5", nil), ("", nil), ("1234567890123", nil), ("۱۲٫۵", 1250), ("½", nil)]
        for (text, amount) in amounts {
            self.same(PhnoMoney.parse(text, currency: "USD"), amount)
        }
        self.same(PhnoMoney.parse("500", currency: "JPY"), 50_000)
        self.same(PhnoMoney.parse("500.00", currency: "JPY"), 50_000)
        self.same(PhnoMoney.parse("500.50", currency: "JPY"), nil)
        
        self.same(PhnoMoney.text(100_000, currency: "JPY"), "1000 JPY")
        self.same(PhnoMoney.text(1225, currency: "KWD"), "12.250 KWD")
        self.same(PhnoMoney.text(1205, currency: "USD"), "12.05 USD")
        self.same(PhnoMoney.input(1200, currency: "USD"), "12.00")
        self.same(PhnoMoney.isValidCurrency("USD"), true)
        self.same(PhnoMoney.isValidCurrency("usd"), false)
        
        print(self.failures == 0 ? "ok" : "\(self.failures) failed")
        exit(self.failures == 0 ? 0 : 1)
    }
}
