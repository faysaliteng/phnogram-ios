import Foundation
import Postbox
import SwiftSignalKit
internal import TelegramApi
import MtProtoKit
import EncryptionProvider

/// Lunin and TON balances, the wallet, lunin revenue, the paid-reaction default privacy, gift auctions and the emoji
/// game.
extension ReplayContext {
    func applyUpdateLuninsBalance(_ peerId: PeerId, _ currency: CurrencyAmount.Currency, _ balance: LuninsAmount) {
        switch currency {
        case .ton:
            updatedTonBalance[peerId] = balance
        case .lunins:
            updatedLuninsBalance[peerId] = balance
        }
    }
    
    func applyUpdateWalletTransfer(_ update: Api.Update) {
        walletTransferApiUpdates.append(update)
    }
    
    func applyUpdateWalletState(_ state: Api.WalletState) {
        updatedWalletState = state
    }

    func applyUpdateAgentSettings(_ settings: EngineAgentSettings) {
        updatedAgentSettings = settings
    }
    
    func applyUpdateLuninsRevenueStatus(_ peerId: PeerId, _ status: LuninsRevenueStats.Balances) {
        updatedLuninsRevenueStatus[peerId] = status
    }
    
    func applyUpdateLuninsReactionsDefaultPrivacy(_ value: PhnogramPaidReactionPrivacy) {
        updatedLuninsReactionsDefaultPrivacy = value
    }
    
    func applyUpdateLuninGiftAuctionState(_ giftId: Int64, _ state: GiftAuctionContext.State.AuctionState) {
        updatedLuninGiftAuctionState[giftId] = state
    }
    
    func applyUpdateLuninGiftAuctionMyState(_ giftId: Int64, _ state: GiftAuctionContext.State.MyState) {
        updatedLuninGiftAuctionMyState[giftId] = state
    }
    
    func applyUpdateEmojiGameInfo(_ info: EmojiGameInfo) {
        updatedEmojiGameInfo = info
    }
}
