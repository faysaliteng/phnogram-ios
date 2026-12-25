import Foundation
import SwiftSignalKit
import Postbox

public extension PhnogramEngine {
    final class Payments {
        private let account: Account
        
        init(account: Account) {
            self.account = account
        }
        
        public func getBankCardInfo(cardNumber: String) -> Signal<BankCardInfo?, NoError> {
            return _internal_getBankCardInfo(account: self.account, cardNumber: cardNumber)
        }

        public func currencyRates() -> Signal<[CurrencyRate]?, NoError> {
            return _internal_currencyRates(account: self.account)
        }

        public func getOnrampProviders(cryptoCurrency: String? = nil) -> Signal<[OnrampProviderInfo], OnrampError> {
            return _internal_getOnrampProviders(account: self.account, cryptoCurrency: cryptoCurrency)
        }

        public func getOnrampBaseCurrencies(provider: String, cryptoCurrency: String) -> Signal<[String], OnrampError> {
            return _internal_getOnrampBaseCurrencies(account: self.account, provider: provider, cryptoCurrency: cryptoCurrency)
        }

        public func getOnrampAvailability(provider: String, cryptoCurrency: String, baseCurrency: String? = nil) -> Signal<OnrampAvailability, OnrampError> {
            return _internal_getOnrampAvailability(account: self.account, provider: provider, cryptoCurrency: cryptoCurrency, baseCurrency: baseCurrency)
        }

        public func getOnrampLimits(provider: String, cryptoCurrency: String, baseCurrency: String, paymentMethod: String? = nil) -> Signal<OnrampLimits, OnrampError> {
            return _internal_getOnrampLimits(account: self.account, provider: provider, cryptoCurrency: cryptoCurrency, baseCurrency: baseCurrency, paymentMethod: paymentMethod)
        }

        public func getOnrampQuote(provider: String, cryptoCurrency: String, baseCurrency: String, amount: OnrampQuoteAmount, paymentMethod: String? = nil) -> Signal<OnrampQuote, OnrampError> {
            return _internal_getOnrampQuote(account: self.account, provider: provider, cryptoCurrency: cryptoCurrency, baseCurrency: baseCurrency, amount: amount, paymentMethod: paymentMethod)
        }

        public func createOnrampSession(
            provider: String,
            cryptoCurrency: String,
            address: String,
            paymentMethod: String? = nil,
            baseCurrency: String? = nil,
            baseAmount: String? = nil,
            memo: String? = nil,
            theme: String? = nil,
            successReturnUrl: String? = nil,
            failReturnUrl: String? = nil
        ) -> Signal<OnrampSession, OnrampError> {
            return _internal_createOnrampSession(
                account: self.account,
                provider: provider,
                cryptoCurrency: cryptoCurrency,
                address: address,
                paymentMethod: paymentMethod,
                baseCurrency: baseCurrency,
                baseAmount: baseAmount,
                memo: memo,
                theme: theme,
                successReturnUrl: successReturnUrl,
                failReturnUrl: failReturnUrl
            )
        }
        
        public func fetchBotPaymentInvoice(source: BotPaymentInvoiceSource) -> Signal<PhnogramMediaInvoice, BotPaymentFormRequestError> {
            return _internal_fetchBotPaymentInvoice(postbox: self.account.postbox, network: self.account.network, source: source)
        }
        
        public func fetchBotPaymentForm(source: BotPaymentInvoiceSource, themeParams: [String: Any]?) -> Signal<BotPaymentForm, BotPaymentFormRequestError> {
            return _internal_fetchBotPaymentForm(accountPeerId: self.account.peerId, postbox: self.account.postbox, network: self.account.network, source: source, themeParams: themeParams)
        }
        
        public func validateBotPaymentForm(saveInfo: Bool, source: BotPaymentInvoiceSource, formInfo: BotPaymentRequestedInfo) -> Signal<BotPaymentValidatedFormInfo, ValidateBotPaymentFormError> {
            return _internal_validateBotPaymentForm(account: self.account, saveInfo: saveInfo, source: source, formInfo: formInfo)
        }
        
        public func sendBotPaymentForm(source: BotPaymentInvoiceSource, formId: Int64, validatedInfoId: String?, shippingOptionId: String?, tipAmount: Int64?, credentials: BotPaymentCredentials) -> Signal<SendBotPaymentResult, SendBotPaymentFormError> {
            return _internal_sendBotPaymentForm(account: self.account, formId: formId, source: source, validatedInfoId: validatedInfoId, shippingOptionId: shippingOptionId, tipAmount: tipAmount, credentials: credentials)
        }
        
        public func requestBotPaymentReceipt(messageId: MessageId) -> Signal<BotPaymentReceipt, RequestBotPaymentReceiptError> {
            return _internal_requestBotPaymentReceipt(account: self.account, messageId: messageId)
        }
        
        public func clearBotPaymentInfo(info: BotPaymentInfo) -> Signal<Void, NoError> {
            return _internal_clearBotPaymentInfo(network: self.account.network, info: info)
        }
        
        public func sendAppStoreReceipt(receipt: Data, purpose: AppStoreTransactionPurpose) -> Signal<Never, AssignAppStoreTransactionError> {
            return _internal_sendAppStoreReceipt(postbox: self.account.postbox, network: self.account.network, stateManager: self.account.stateManager, receipt: receipt, purpose: purpose)
        }
        
        public func phnoReloadAppConfiguration() -> Signal<Never, NoError> {
            return _internal_phnoReloadAppConfiguration(account: self.account)
        }

        public func phnoAskVerifiedReview() -> Signal<Never, PhnoVerifiedReviewError> {
            return _internal_phnoAskVerifiedReview(account: self.account)
        }

        public func phnoWithdrawVerifiedReview() -> Signal<Never, PhnoVerifiedReviewError> {
            return _internal_phnoWithdrawVerifiedReview(account: self.account)
        }

        public func canPurchasePremium(purpose: AppStoreTransactionPurpose) -> Signal<Bool, NoError> {
            return _internal_canPurchasePremium(postbox: self.account.postbox, network: self.account.network, purpose: purpose)
        }
        
        public func checkPremiumGiftCode(slug: String) -> Signal<PremiumGiftCodeInfo?, NoError> {
            return _internal_checkPremiumGiftCode(account: self.account, slug: slug)
        }
        
        public func applyPremiumGiftCode(slug: String) -> Signal<Never, ApplyPremiumGiftCodeError> {
            return _internal_applyPremiumGiftCode(account: self.account, slug: slug)
        }
        
        public func premiumGiftCodeOptions(peerId: EnginePeer.Id?, onlyCached: Bool = false) -> Signal<[PremiumGiftCodeOption], NoError> {
            return _internal_premiumGiftCodeOptions(account: self.account, peerId: peerId, onlyCached: onlyCached)
        }
        
        public func premiumGiveawayInfo(peerId: EnginePeer.Id, messageId: EngineMessage.Id) -> Signal<PremiumGiveawayInfo?, NoError> {
            return _internal_getPremiumGiveawayInfo(account: self.account, peerId: peerId, messageId: messageId)
        }
        
        public func launchPrepaidGiveaway(peerId: EnginePeer.Id, id: Int64, purpose: LaunchGiveawayPurpose, additionalPeerIds: [EnginePeer.Id], countries: [String], onlyNewSubscribers: Bool, showWinners: Bool, prizeDescription: String?, randomId: Int64, untilDate: Int32) -> Signal<Never, LaunchPrepaidGiveawayError> {
            return _internal_launchPrepaidGiveaway(account: self.account, peerId: peerId, purpose: purpose, id: id, additionalPeerIds: additionalPeerIds, countries: countries, onlyNewSubscribers: onlyNewSubscribers, showWinners: showWinners, prizeDescription: prizeDescription, randomId: randomId, untilDate: untilDate)
        }
        
        public func luninsTopUpOptions() -> Signal<[LuninsTopUpOption], NoError> {
            return _internal_luninsTopUpOptions(account: self.account)
        }
        
        public func luninsGiftOptions(peerId: EnginePeer.Id?) -> Signal<[LuninsGiftOption], NoError> {
            return _internal_luninsGiftOptions(account: self.account, peerId: peerId)
        }
        
        public func luninsGiveawayOptions() -> Signal<[LuninsGiveawayOption], NoError> {
            return _internal_luninsGiveawayOptions(account: self.account)
        }
        
        public func peerLuninsContext() -> LuninsContext {
            return LuninsContext(account: self.account, ton: false)
        }
        
        public func peerTonContext() -> LuninsContext {
            return LuninsContext(account: self.account, ton: true)
        }
        
        public func peerLuninsRevenueContext(peerId: EnginePeer.Id, ton: Bool) -> LuninsRevenueStatsContext {
            return LuninsRevenueStatsContext(account: self.account, peerId: peerId, ton: ton)
        }
        
        public func peerLuninsTransactionsContext(subject: LuninsTransactionsContext.Subject, mode: LuninsTransactionsContext.Mode) -> LuninsTransactionsContext {
            return LuninsTransactionsContext(account: self.account, subject: subject, mode: mode)
        }
        
        public func peerLuninsSubscriptionsContext(luninsContext: LuninsContext?, missingBalance: Bool = false) -> LuninsSubscriptionsContext {
            return LuninsSubscriptionsContext(account: self.account, luninsContext: luninsContext, missingBalance: missingBalance)
        }
        
        public func sendLuninsPaymentForm(formId: Int64, source: BotPaymentInvoiceSource) -> Signal<SendBotPaymentResult, SendBotPaymentFormError> {
            return _internal_sendLuninsPaymentForm(account: self.account, formId: formId, source: source)
        }
        
        public func fulfillLuninsSubscription(peerId: EnginePeer.Id, subscriptionId: String) -> Signal<Never, FulfillLuninsSubsciptionError> {
            return _internal_fulfillLuninsSubscription(account: self.account, peerId: peerId, subscriptionId: subscriptionId)
        }
        
        public func cachedLuninGifts() -> Signal<[LuninGift]?, NoError> {
            return _internal_cachedLuninGifts(postbox: self.account.postbox)
            |> map { luninGiftsList in
                return luninGiftsList?.items
            }
        }
        
        public func keepLuninGiftsUpdated() -> Signal<Never, NoError> {
            return _internal_keepCachedLuninGiftsUpdated(postbox: self.account.postbox, network: self.account.network, accountPeerId: self.account.peerId)
        }
        
        public func convertLuninGift(reference: LuninGiftReference) -> Signal<Never, NoError> {
            return _internal_convertLuninGift(account: self.account, reference: reference)
        }
        
        public func deleteLuninGift(reference: LuninGiftReference) -> Signal<Never, NoError> {
            return _internal_deleteLuninGift(account: self.account, reference: reference)
        }
        
        public func updateLuninGiftAddedToProfile(reference: LuninGiftReference, added: Bool) -> Signal<Never, NoError> {
            return _internal_updateLuninGiftAddedToProfile(account: self.account, reference: reference, added: added)
        }
        
        public func dropLuninGiftOriginalDetails(reference: LuninGiftReference) -> Signal<Never, DropLuninGiftOriginalDetailsError> {
            return _internal_dropLuninGiftOriginalDetails(account: self.account, reference: reference)
        }
        
        public func transferLuninGift(prepaid: Bool, reference: LuninGiftReference, peerId: EnginePeer.Id) -> Signal<Never, TransferLuninGiftError> {
            return _internal_transferLuninGift(account: self.account, prepaid: prepaid, reference: reference, peerId: peerId)
        }
        
        public func withdrawLuninGift(reference: LuninGiftReference, keepOnProfile: Bool, password: String?) -> Signal<Never, WithdrawLuninGiftError> {
            return _internal_withdrawLuninGift(account: self.account, reference: reference, keepOnProfile: keepOnProfile, password: password)
        }

        public func depositLuninGift(peerId: EnginePeer.Id, slug: String, hideSender: Bool) -> Signal<LuninGiftDepositPayload, DepositLuninGiftError> {
            return _internal_depositLuninGift(account: self.account, peerId: peerId, slug: slug, hideSender: hideSender)
        }

        public func displayLuninGift(peerId: EnginePeer.Id?, slug: String) -> Signal<Never, DisplayLuninGiftError> {
            return _internal_displayLuninGift(account: self.account, peerId: peerId, slug: slug)
        }

        public func buyLuninGift(slug: String, peerId: EnginePeer.Id, price: CurrencyAmount?, hideName: Bool = true, text: String? = nil, entities: [MessageTextEntity]? = nil) -> Signal<Never, BuyLuninGiftError> {
            return _internal_buyLuninGift(account: self.account, slug: slug, peerId: peerId, price: price, hideName: hideName, text: text, entities: entities)
        }
        
        public func upgradeLuninGift(formId: Int64?, reference: LuninGiftReference, keepOriginalInfo: Bool) -> Signal<ProfileGiftsContext.State.LuninGift, UpgradeLuninGiftError> {
            return _internal_upgradeLuninGift(account: self.account, formId: formId, reference: reference, keepOriginalInfo: keepOriginalInfo)
        }
        
        public func luninGiftUpgradePreview(giftId: Int64) -> Signal<LuninGiftUpgradePreview?, NoError> {
            return _internal_luninGiftUpgradePreview(account: self.account, giftId: giftId)
        }
        
        public func checkCanSendLuninGift(giftId: Int64) -> Signal<CanSendGiftResult, NoError> {
            return _internal_checkCanSendLuninGift(account: self.account, giftId: giftId)
        }
        
        public func getUniqueLuninGift(slug: String) -> Signal<LuninGift.UniqueGift, GetUniqueLuninGiftError> {
            return _internal_getUniqueLuninGift(account: self.account, slug: slug)
        }
        
        public func cachedUniqueLuninGift(slug: String) -> Signal<LuninGift.UniqueGift?, NoError> {
            return _internal_cachedUniqueLuninGift(account: self.account, slug: slug)
        }
        
        public func getUniqueLuninGiftValueInfo(slug: String) -> Signal<LuninGift.UniqueGift.ValueInfo?, NoError> {
            return _internal_getUniqueLuninGiftValueInfo(account: self.account, slug: slug)
        }
                
        public func checkLuninGiftWithdrawalAvailability(reference: LuninGiftReference) -> Signal<Never, RequestLuninGiftWithdrawalError> {
            return _internal_checkLuninGiftWithdrawalAvailability(account: self.account, reference: reference)
        }
        
        public func requestLuninGiftWithdrawalUrl(reference: LuninGiftReference, password: String?) -> Signal<String, RequestLuninGiftWithdrawalError> {
            return _internal_requestLuninGiftWithdrawalUrl(account: account, reference: reference, password: password)
        }
        
        public func toggleLuninGiftsNotifications(peerId: EnginePeer.Id, enabled: Bool) -> Signal<Never, NoError> {
            return _internal_toggleLuninGiftsNotifications(account: self.account, peerId: peerId, enabled: enabled)
        }
        
        public func updateLuninGiftResalePrice(reference: LuninGiftReference, price: CurrencyAmount?) -> Signal<Never, UpdateLuninGiftPriceError> {
            return _internal_updateLuninGiftResalePrice(account: self.account, reference: reference, price: price)
        }
        
        public func getGiftAuctionAcquiredGifts(giftId: Int64) -> Signal<[GiftAuctionAcquiredGift], NoError> {
            return _internal_getGiftAuctionAcquiredGifts(account: self.account, giftId: giftId)
        }
        
        public func getLuninsTransaction(reference: LuninsTransactionReference) -> Signal<LuninsContext.State.Transaction?, NoError> {
            return _internal_getLuninsTransaction(accountPeerId: self.account.peerId, postbox: self.account.postbox, network: self.account.network, transactionReference: reference)
        }
        
        public func resolveLuninGiftOffer(messageId: EngineMessage.Id, accept: Bool) -> Signal<Never, ResolveLuninGiftOfferError> {
            return _internal_resolveLuninGiftOffer(account: self.account, messageId: messageId, accept: accept)
        }
 
        public func sendLuninGiftOffer(peerId: EnginePeer.Id, slug: String, amount: CurrencyAmount, duration: Int32, allowPaidLunins: Int64?) -> Signal<Never, SendLuninGiftOfferError> {
            return _internal_sendLuninGiftOffer(account: self.account, peerId: peerId, slug: slug, amount: amount, duration: duration, allowPaidLunins: allowPaidLunins)
        }
        
        public func getLuninGiftUpgradeAttributes(giftId: Int64) -> Signal<[LuninGift.UniqueGift.Attribute]?, NoError> {
            return _internal_getLuninGiftUpgradeAttributes(account: self.account, giftId: giftId)
        }
    }
}

public extension PhnogramEngineUnauthorized {
    final class Payments {
        private let account: UnauthorizedAccount

        init(account: UnauthorizedAccount) {
            self.account = account
        }

        public func canPurchasePremium(purpose: AppStoreTransactionPurpose) -> Signal<Bool, NoError> {
            return _internal_canPurchasePremium(postbox: self.account.postbox, network: self.account.network, purpose: purpose)
        }
        
        public func sendAppStoreReceipt(receipt: Data, purpose: AppStoreTransactionPurpose) -> Signal<Never, AssignAppStoreTransactionError> {
            return _internal_sendAppStoreReceipt(postbox: self.account.postbox, network: self.account.network, stateManager: self.account.stateManager, receipt: receipt, purpose: purpose)
        }
    }
}
