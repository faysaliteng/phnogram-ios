import Foundation
import SwiftSignalKit
import TelegramCore
import AccountContext
import SettingsUI

extension PeerInfoScreenNode {
    /// Asks once per profile whether there is anything to buy here.
    func phnoLoadShop() {
        let apiLayer = self.context.currentAppConfiguration.with { $0 }.data?["phno_api_layer"] as? Double ?? 0
        guard apiLayer >= PhnoApiLayer.shop, !self.isSettings, !self.peerId.isPhnoAnonymousAlias else {
            return
        }
        self.phnoShopDisposable = (self.context.engine.phno.catalog(sellerId: self.peerId)
        |> deliverOnMainQueue).startStrict(next: { [weak self] catalog in
            guard let self, self.phnoShopProductCount != catalog.products.count else {
                return
            }
            self.phnoShopProductCount = catalog.products.count
            if let (layout, navigationHeight) = self.validLayout {
                self.containerLayoutUpdated(layout: layout, navigationHeight: navigationHeight, transition: .immediate)
            }
        })
    }
    
    func phnoOpenShop() {
        self.controller?.push(phnoShopController(context: self.context, sellerId: self.peerId))
    }
}
