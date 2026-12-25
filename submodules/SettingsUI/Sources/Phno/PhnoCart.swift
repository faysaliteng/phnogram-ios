import Foundation
import SwiftSignalKit
import TelegramCore
import AccountContext

/// What the current user is about to order from one seller, kept on this device until the order is sent.
struct PhnoCart: Equatable {
    static let maxQuantity: Int32 = 999
    /// Different products in one order.
    static let maxProducts = 50
    
    struct Line: Equatable, Codable {
        var quantity: Int32
        /// The price the user has seen, to tell when it changes.
        var price: Int64
        var currency: String
    }
    
    /// By product id.
    var lines: [Int64: Line] = [:]
    
    mutating func setQuantity(_ quantity: Int32, product: PhnoProduct) {
        if quantity <= 0 {
            self.lines.removeValue(forKey: product.id)
        } else {
            self.lines[product.id] = Line(quantity: min(PhnoCart.maxQuantity, quantity), price: product.price, currency: product.currency)
        }
    }
    
    /// Takes the seller's present prices and drops what is no longer sold. True if that changed anything.
    mutating func refresh(products: [PhnoProduct]) -> Bool {
        var refreshed = PhnoCart()
        for product in products {
            if let line = self.lines[product.id] {
                refreshed.setQuantity(line.quantity, product: product)
            }
        }
        let isChanged = refreshed != self
        self = refreshed
        return isChanged
    }
    
    var itemCount: Int32 {
        return self.lines.values.reduce(0, { $0 + $1.quantity })
    }
    
    /// Nil when the products have different currencies, which the server refuses.
    var totalText: String? {
        guard let currency = self.lines.values.first?.currency, self.lines.values.allSatisfy({ $0.currency == currency }) else {
            return nil
        }
        return PhnoMoney.text(self.lines.values.reduce(0, { $0 + $1.price * Int64($1.quantity) }), currency: currency)
    }
    
    static func load(context: AccountContext, sellerId: EnginePeer.Id) -> PhnoCart {
        guard let data = UserDefaults.standard.data(forKey: self.storageKey(context: context, sellerId: sellerId)), let lines = try? JSONDecoder().decode([Int64: Line].self, from: data) else {
            return PhnoCart()
        }
        return PhnoCart(lines: lines)
    }
    
    func save(context: AccountContext, sellerId: EnginePeer.Id) {
        let key = PhnoCart.storageKey(context: context, sellerId: sellerId)
        if self.lines.isEmpty {
            UserDefaults.standard.removeObject(forKey: key)
        } else if let data = try? JSONEncoder().encode(self.lines) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
    
    private static func storageKey(context: AccountContext, sellerId: EnginePeer.Id) -> String {
        return "phno-cart-\(context.account.peerId.toInt64())-\(sellerId.toInt64())"
    }
}

/// For the button below a product card.
public func phnoAddToCart(context: AccountContext, product: PhnoProduct) {
    var cart = PhnoCart.load(context: context, sellerId: product.sellerId)
    cart.setQuantity((cart.lines[product.id]?.quantity ?? 0) + 1, product: product)
    cart.save(context: context, sellerId: product.sellerId)
}
