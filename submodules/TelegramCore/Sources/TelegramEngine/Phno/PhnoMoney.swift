import Foundation

/// Amounts of the shop, payment requests and split bills. They are hundredths in every currency, on the server and in all apps;
/// only the text follows the currency. The same rules as PhnoMoney.java of the Android app and phnoShop.ts of the web app.
public enum PhnoMoney {
    private static let minorUnits: Int64 = 100
    private static let wholeUnitCurrencies: Set<String> = ["BIF", "BYR", "CLP", "CVE", "DJF", "GNF", "ISK", "JPY", "KMF", "KRW", "MGA", "PYG", "RWF", "UGX", "UYI", "VND", "VUV", "XAF", "XOF", "XPF", "XTR"]
    private static let threeDecimalCurrencies: Set<String> = ["BHD", "IQD", "JOD", "KWD", "LYD", "OMR", "TND"]
    
    public static func isValidCurrency(_ currency: String) -> Bool {
        return currency.count == 3 && currency.allSatisfy({ ("A" ... "Z").contains($0) })
    }
    
    /// The smallest amount that exists in the currency, in hundredths: one cent, but one whole yen.
    private static func smallest(currency: String) -> Int64 {
        return self.wholeUnitCurrencies.contains(currency) ? self.minorUnits : 1
    }
    
    public static func text(_ amount: Int64, currency: String) -> String {
        let units = amount / self.minorUnits
        let rest = amount % self.minorUnits
        if rest == 0 && self.wholeUnitCurrencies.contains(currency) {
            return "\(units) \(currency)"
        }
        let decimals = (rest < 10 ? "0" : "") + "\(rest)" + (self.threeDecimalCurrencies.contains(currency) ? "0" : "")
        return "\(units).\(decimals) \(currency)"
    }
    
    /// The text for an input field: `text` without the currency.
    public static func input(_ amount: Int64, currency: String) -> String {
        return String(self.text(amount, currency: currency).dropLast(currency.count + 1))
    }
    
    /// "12.5" -> 1250; nil for anything that is not a non-negative amount with up to two decimals (yen: none).
    // shortcut: a third decimal (KWD, BHD ...) cannot be entered; change what is stored on the server and in all apps to add it
    public static func parse(_ text: String, currency: String) -> Int64? {
        // Keyboards of other scripts write their own digits and decimal mark.
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines).map { character -> Character in
            if character == "," || character == "\u{066b}" {
                return "."
            }
            guard character.isNumber, let digit = character.wholeNumberValue, (0 ... 9).contains(digit) else {
                return character
            }
            return Character("\(digit)")
        }
        let parts = String(normalized).split(separator: ".", omittingEmptySubsequences: false)
        guard let units = parts.first, (1 ... 12).contains(units.count), parts.count <= 2, let unitsValue = Int64(units), !units.hasPrefix("+"), !units.hasPrefix("-") else {
            return nil
        }
        var amount = unitsValue * self.minorUnits
        if parts.count == 2 {
            guard (1 ... 2).contains(parts[1].count), !parts[1].hasPrefix("+"), !parts[1].hasPrefix("-"), let rest = Int64(parts[1]) else {
                return nil
            }
            amount += parts[1].count == 1 ? rest * 10 : rest
        }
        return amount % self.smallest(currency: currency) == 0 ? amount : nil
    }
    
    /// Splits the total into equal shares; the first shares take the leftover cents (or yen).
    public static func split(_ total: Int64, count: Int, currency: String) -> [Int64] {
        guard count > 0 else {
            return []
        }
        let smallest = self.smallest(currency: currency)
        let units = total / smallest
        let base = units / Int64(count)
        let leftover = Int(units % Int64(count))
        return (0 ..< count).map { index in
            return (base + (index < leftover ? 1 : 0)) * smallest
        }
    }
}
