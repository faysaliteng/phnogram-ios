import Foundation
import Postbox
internal import TelegramApi

/// What a topic edit changed, from `messageActionTopicEdit` or `updateEditForumTopic` (the same fields under the same
/// flags): a field that is present changed, and an icon id of 0 removes the icon.
func forumTopicEditComponents(title: String?, iconEmojiId: Int64?, closed: Api.Bool?, hidden: Api.Bool?) -> [PhnogramMediaActionType.ForumTopicEditComponent] {
    var components: [PhnogramMediaActionType.ForumTopicEditComponent] = []
    if let title = title {
        components.append(.title(title))
    }
    if let iconEmojiId = iconEmojiId {
        components.append(.iconFileId(iconEmojiId == 0 ? nil : iconEmojiId))
    }
    if let closed = closed {
        components.append(.isClosed(closed == .boolTrue))
    }
    if let hidden = hidden {
        components.append(.isHidden(hidden == .boolTrue))
    }
    return components
}

func phnogramMediaActionFromApiAction(_ action: Api.MessageAction) -> PhnogramMediaAction? {
    switch action {
    case let .messageActionChannelCreate(messageActionChannelCreateData):
        let title = messageActionChannelCreateData.title
        return PhnogramMediaAction(action: .groupCreated(title: title))
    case let .messageActionChannelMigrateFrom(messageActionChannelMigrateFromData):
        let (title, chatId) = (messageActionChannelMigrateFromData.title, messageActionChannelMigrateFromData.chatId)
        return PhnogramMediaAction(action: .channelMigratedFromGroup(title: title, groupId: PeerId(namespace: Namespaces.Peer.CloudGroup, id: PeerId.Id._internalFromInt64Value(chatId))))
    case let .messageActionChatAddUser(messageActionChatAddUserData):
        let users = messageActionChatAddUserData.users
        return PhnogramMediaAction(action: .addedMembers(peerIds: users.map({ PeerId(namespace: Namespaces.Peer.CloudUser, id: PeerId.Id._internalFromInt64Value($0)) })))
    case let .messageActionChatCreate(messageActionChatCreateData):
        let title = messageActionChatCreateData.title
        return PhnogramMediaAction(action: .groupCreated(title: title))
    case .messageActionChatDeletePhoto:
        return PhnogramMediaAction(action: .photoUpdated(image: nil))
    case let .messageActionChatDeleteUser(messageActionChatDeleteUserData):
        let userId = messageActionChatDeleteUserData.userId
        return PhnogramMediaAction(action: .removedMembers(peerIds: [PeerId(namespace: Namespaces.Peer.CloudUser, id: PeerId.Id._internalFromInt64Value(userId))]))
    case let .messageActionChatEditPhoto(messageActionChatEditPhotoData):
        let photo = messageActionChatEditPhotoData.photo
        return PhnogramMediaAction(action: .photoUpdated(image: phnogramMediaImageFromApiPhoto(photo)))
    case let .messageActionChatEditTitle(messageActionChatEditTitleData):
        let title = messageActionChatEditTitleData.title
        return PhnogramMediaAction(action: .titleUpdated(title: title))
    case let .messageActionChatJoinedByLink(messageActionChatJoinedByLinkData):
        let inviterId = messageActionChatJoinedByLinkData.inviterId
        return PhnogramMediaAction(action: .joinedByLink(inviter: PeerId(namespace: Namespaces.Peer.CloudUser, id: PeerId.Id._internalFromInt64Value(inviterId))))
    case let .messageActionChatMigrateTo(messageActionChatMigrateToData):
        let channelId = messageActionChatMigrateToData.channelId
        return PhnogramMediaAction(action: .groupMigratedToChannel(channelId: PeerId(namespace: Namespaces.Peer.CloudChannel, id: PeerId.Id._internalFromInt64Value(channelId))))
    case .messageActionHistoryClear:
        return PhnogramMediaAction(action: .historyCleared)
    case .messageActionPinMessage:
        return PhnogramMediaAction(action: .pinnedMessageUpdated)
    case let .messageActionGameScore(messageActionGameScoreData):
        let (gameId, score) = (messageActionGameScoreData.gameId, messageActionGameScoreData.score)
        return PhnogramMediaAction(action: .gameScore(gameId: gameId, score: score))
    case let .messageActionPhoneCall(messageActionPhoneCallData):
        let (flags, callId, reason, duration) = (messageActionPhoneCallData.flags, messageActionPhoneCallData.callId, messageActionPhoneCallData.reason, messageActionPhoneCallData.duration)
        var discardReason: PhoneCallDiscardReason?
        if let reason = reason {
            discardReason = PhoneCallDiscardReason(apiReason: reason)
        }
        let isVideo = (flags & (1 << 2)) != 0
        return PhnogramMediaAction(action: .phoneCall(callId: callId, discardReason: discardReason, duration: duration, isVideo: isVideo))
    case .messageActionEmpty:
        return nil
    case let .messageActionPaymentSent(messageActionPaymentSentData):
        let (flags, currency, totalAmount, invoiceSlug, subscriptionUntilDate) = (messageActionPaymentSentData.flags, messageActionPaymentSentData.currency, messageActionPaymentSentData.totalAmount, messageActionPaymentSentData.invoiceSlug, messageActionPaymentSentData.subscriptionUntilDate)
        let _ = subscriptionUntilDate
        let isRecurringInit = (flags & (1 << 2)) != 0
        let isRecurringUsed = (flags & (1 << 3)) != 0
        return PhnogramMediaAction(action: .paymentSent(currency: currency, totalAmount: totalAmount, invoiceSlug: invoiceSlug, isRecurringInit: isRecurringInit, isRecurringUsed: isRecurringUsed))
    case .messageActionPaymentSentMe:
        return nil
    case .messageActionScreenshotTaken:
        return PhnogramMediaAction(action: .historyScreenshot)
    case let .messageActionCustomAction(messageActionCustomActionData):
        let message = messageActionCustomActionData.message
        return PhnogramMediaAction(action: .customText(text: message, entities: [], additionalAttributes: nil))
    case let .messageActionBotAllowed(messageActionBotAllowedData):
        let (flags, domain, app) = (messageActionBotAllowedData.flags, messageActionBotAllowedData.domain, messageActionBotAllowedData.app)
        if let domain = domain {
            return PhnogramMediaAction(action: .botDomainAccessGranted(domain: domain))
        } else {
            var appName: String?
            if case let .botApp(botAppData) = app {
                let appNameValue = botAppData.title
                appName = appNameValue
            }
            var type: BotSendMessageAccessGrantedType?
            if (flags & (1 << 1)) != 0 {
                type = .attachMenu
            }
            if (flags & (1 << 3)) != 0 {
                type = .request
            }
            return PhnogramMediaAction(action: .botAppAccessGranted(appName: appName, type: type))
        }
    case .messageActionSecureValuesSentMe:
        return nil
    case let .messageActionSecureValuesSent(messageActionSecureValuesSentData):
        let types = messageActionSecureValuesSentData.types
        return PhnogramMediaAction(action: .botSentSecureValues(types: types.map(SentSecureValueType.init)))
    case .messageActionContactSignUp:
        return PhnogramMediaAction(action: .peerJoined)
    case let .messageActionGeoProximityReached(messageActionGeoProximityReachedData):
        let (fromId, toId, distance) = (messageActionGeoProximityReachedData.fromId, messageActionGeoProximityReachedData.toId, messageActionGeoProximityReachedData.distance)
        return PhnogramMediaAction(action: .geoProximityReached(from: fromId.peerId, to: toId.peerId, distance: distance))
    case let .messageActionGramTransfer(messageActionGramTransferData):
        return PhnogramMediaAction(action: .gramTransfer(
            amount: messageActionGramTransferData.amount,
            peerAddress: messageActionGramTransferData.peerAddress,
            transactionId: messageActionGramTransferData.transactionId,
            comment: messageActionGramTransferData.comment,
            commentEncrypted: (messageActionGramTransferData.flags & (1 << 1)) != 0
        ))
    case let .messageActionGroupCall(messageActionGroupCallData):
        let (call, duration) = (messageActionGroupCallData.call, messageActionGroupCallData.duration)
        switch call {
        case let .inputGroupCall(inputGroupCallData):
            let (id, accessHash) = (inputGroupCallData.id, inputGroupCallData.accessHash)
            return PhnogramMediaAction(action: .groupPhoneCall(callId: id, accessHash: accessHash, scheduleDate: nil, duration: duration))
        case .inputGroupCallSlug, .inputGroupCallInviteMessage:
            return nil
        }
    case let .messageActionInviteToGroupCall(messageActionInviteToGroupCallData):
        let (call, userIds) = (messageActionInviteToGroupCallData.call, messageActionInviteToGroupCallData.users)
        switch call {
        case let .inputGroupCall(inputGroupCallData):
            let (id, accessHash) = (inputGroupCallData.id, inputGroupCallData.accessHash)
            return PhnogramMediaAction(action: .inviteToGroupPhoneCall(callId: id, accessHash: accessHash, peerIds: userIds.map { userId in
                PeerId(namespace: Namespaces.Peer.CloudUser, id: PeerId.Id._internalFromInt64Value(userId))
            }))
        case .inputGroupCallSlug, .inputGroupCallInviteMessage:
            return nil
        }
    case let .messageActionSetMessagesTTL(messageActionSetMessagesTTLData):
        let (period, autoSettingFrom) = (messageActionSetMessagesTTLData.period, messageActionSetMessagesTTLData.autoSettingFrom)
        return PhnogramMediaAction(action: .messageAutoremoveTimeoutUpdated(period: period, autoSettingSource: autoSettingFrom.flatMap { PeerId(namespace: Namespaces.Peer.CloudUser, id: PeerId.Id._internalFromInt64Value($0)) }))
    case let .messageActionGroupCallScheduled(messageActionGroupCallScheduledData):
        let (call, scheduleDate) = (messageActionGroupCallScheduledData.call, messageActionGroupCallScheduledData.scheduleDate)
        switch call {
        case let .inputGroupCall(inputGroupCallData):
            let (id, accessHash) = (inputGroupCallData.id, inputGroupCallData.accessHash)
            return PhnogramMediaAction(action: .groupPhoneCall(callId: id, accessHash: accessHash, scheduleDate: scheduleDate, duration: nil))
        case .inputGroupCallSlug, .inputGroupCallInviteMessage:
            return nil
        }
    case let .messageActionSetChatTheme(messageActionSetChatThemeData):
        let chatTheme = messageActionSetChatThemeData.theme
        if let chatTheme = ChatTheme(apiChatTheme: chatTheme) {
            return PhnogramMediaAction(action: .setChatTheme(chatTheme: chatTheme))
        } else {
            return nil
        }
    case .messageActionChatJoinedByRequest:
        return PhnogramMediaAction(action: .joinedByRequest)
    case let .messageActionWebViewDataSentMe(messageActionWebViewDataSentMeData):
        let text = messageActionWebViewDataSentMeData.text
        return PhnogramMediaAction(action: .webViewData(text))
    case let .messageActionWebViewDataSent(messageActionWebViewDataSentData):
        let text = messageActionWebViewDataSentData.text
        return PhnogramMediaAction(action: .webViewData(text))
    case let .messageActionGiftPremium(messageActionGiftPremiumData):
        let (currency, amount, days, cryptoCurrency, cryptoAmount, message) = (messageActionGiftPremiumData.currency, messageActionGiftPremiumData.amount, messageActionGiftPremiumData.days, messageActionGiftPremiumData.cryptoCurrency, messageActionGiftPremiumData.cryptoAmount, messageActionGiftPremiumData.message)
        let text: String?
        let entities: [MessageTextEntity]?
        switch message {
        case let .textWithEntities(textWithEntitiesData):
            let (textValue, entitiesValue) = (textWithEntitiesData.text, textWithEntitiesData.entities)
            text = textValue
            entities = messageTextEntitiesFromApiEntities(entitiesValue)
        default:
            text = nil
            entities = nil
        }
        return PhnogramMediaAction(action: .giftPremium(currency: currency, amount: amount, days: days, cryptoCurrency: cryptoCurrency, cryptoAmount: cryptoAmount, text: text, entities: entities))
    case let .messageActionGiftLunins(messageActionGiftLuninsData):
        let (currency, amount, lunins, cryptoCurrency, cryptoAmount, transactionId) = (messageActionGiftLuninsData.currency, messageActionGiftLuninsData.amount, messageActionGiftLuninsData.lunins, messageActionGiftLuninsData.cryptoCurrency, messageActionGiftLuninsData.cryptoAmount, messageActionGiftLuninsData.transactionId)
        return PhnogramMediaAction(action: .giftLunins(currency: currency, amount: amount, count: lunins, cryptoCurrency: cryptoCurrency, cryptoAmount: cryptoAmount, transactionId: transactionId))
    case let .messageActionTopicCreate(messageActionTopicCreateData):
        let (title, iconColor, iconEmojiId) = (messageActionTopicCreateData.title, messageActionTopicCreateData.iconColor, messageActionTopicCreateData.iconEmojiId)
        return PhnogramMediaAction(action: .topicCreated(title: title, iconColor: iconColor, iconFileId: iconEmojiId))
    case let .messageActionTopicEdit(messageActionTopicEditData):
        let (title, iconEmojiId, closed, hidden) = (messageActionTopicEditData.title, messageActionTopicEditData.iconEmojiId, messageActionTopicEditData.closed, messageActionTopicEditData.hidden)
        return PhnogramMediaAction(action: .topicEdited(components: forumTopicEditComponents(title: title, iconEmojiId: iconEmojiId, closed: closed, hidden: hidden)))
    case let .messageActionSuggestProfilePhoto(messageActionSuggestProfilePhotoData):
        let photo = messageActionSuggestProfilePhotoData.photo
        return PhnogramMediaAction(action: .suggestedProfilePhoto(image: phnogramMediaImageFromApiPhoto(photo)))
    case let .messageActionRequestedPeer(messageActionRequestedPeerData):
        let (buttonId, peers) = (messageActionRequestedPeerData.buttonId, messageActionRequestedPeerData.peers)
        return PhnogramMediaAction(action: .requestedPeer(buttonId: buttonId, peerIds: peers.map { $0.peerId }))
    case let .messageActionRequestedPeerSentMe(messageActionRequestedPeerSentMeData):
        let buttonId = messageActionRequestedPeerSentMeData.buttonId
        return PhnogramMediaAction(action: .requestedPeer(buttonId: buttonId, peerIds: []))
    case let .messageActionSetChatWallPaper(messageActionSetChatWallPaperData):
        let (flags, wallpaper) = (messageActionSetChatWallPaperData.flags, messageActionSetChatWallPaperData.wallpaper)
        if (flags & (1 << 0)) != 0 {
            return PhnogramMediaAction(action: .setSameChatWallpaper(wallpaper: PhnogramWallpaper(apiWallpaper: wallpaper)))
        } else {
            return PhnogramMediaAction(action: .setChatWallpaper(wallpaper: PhnogramWallpaper(apiWallpaper: wallpaper), forBoth: (flags & (1 << 1)) != 0))
        }
    case let .messageActionGiftCode(messageActionGiftCodeData):
        let (flags, boostPeer, days, slug, currency, amount, cryptoCurrency, cryptoAmount, message) = (messageActionGiftCodeData.flags, messageActionGiftCodeData.boostPeer, messageActionGiftCodeData.days, messageActionGiftCodeData.slug, messageActionGiftCodeData.currency, messageActionGiftCodeData.amount, messageActionGiftCodeData.cryptoCurrency, messageActionGiftCodeData.cryptoAmount, messageActionGiftCodeData.message)
        let text: String?
        let entities: [MessageTextEntity]?
        switch message {
        case let .textWithEntities(textWithEntitiesData):
            let (textValue, entitiesValue) = (textWithEntitiesData.text, textWithEntitiesData.entities)
            text = textValue
            entities = messageTextEntitiesFromApiEntities(entitiesValue)
        default:
            text = nil
            entities = nil
        }
        return PhnogramMediaAction(action: .giftCode(slug: slug, fromGiveaway: (flags & (1 << 0)) != 0, isUnclaimed: (flags & (1 << 5)) != 0, boostPeerId: boostPeer?.peerId, months: days, currency: currency, amount: amount, cryptoCurrency: cryptoCurrency, cryptoAmount: cryptoAmount, text: text, entities: entities))
    case let .messageActionGiveawayLaunch(messageActionGiveawayLaunchData):
        return PhnogramMediaAction(action: .giveawayLaunched(lunins: messageActionGiveawayLaunchData.lunins))
    case let .messageActionGiveawayResults(messageActionGiveawayResultsData):
        let (flags, winners, unclaimed) = (messageActionGiveawayResultsData.flags, messageActionGiveawayResultsData.winnersCount, messageActionGiveawayResultsData.unclaimedCount)
        return PhnogramMediaAction(action: .giveawayResults(winners: winners, unclaimed: unclaimed, lunins: (flags & (1 << 0)) != 0))
    case let .messageActionBoostApply(messageActionBoostApplyData):
        let boosts = messageActionBoostApplyData.boosts
        return PhnogramMediaAction(action: .boostsApplied(boosts: boosts))
    case let .messageActionPaymentRefunded(messageActionPaymentRefundedData):
        let (peer, currency, totalAmount, payload, charge) = (messageActionPaymentRefundedData.peer, messageActionPaymentRefundedData.currency, messageActionPaymentRefundedData.totalAmount, messageActionPaymentRefundedData.payload, messageActionPaymentRefundedData.charge)
        let transactionId: String
        switch charge {
        case let .paymentCharge(paymentChargeData):
            let id = paymentChargeData.id
            transactionId = id
        }
        return PhnogramMediaAction(action: .paymentRefunded(peerId: peer.peerId, currency: currency, totalAmount: totalAmount, payload: payload?.makeData(), transactionId: transactionId))
    case let .messageActionPrizeLunins(messageActionPrizeLuninsData):
        let (flags, lunins, transactionId, boostPeer, giveawayMsgId) = (messageActionPrizeLuninsData.flags, messageActionPrizeLuninsData.lunins, messageActionPrizeLuninsData.transactionId, messageActionPrizeLuninsData.boostPeer, messageActionPrizeLuninsData.giveawayMsgId)
        return PhnogramMediaAction(action: .prizeLunins(amount: lunins, isUnclaimed: (flags & (1 << 2)) != 0, boostPeerId: boostPeer.peerId, transactionId: transactionId, giveawayMessageId: MessageId(peerId: boostPeer.peerId, namespace: Namespaces.Message.Cloud, id: giveawayMsgId)))
    case let .messageActionLuninGift(messageActionLuninGiftData):
        let (flags, apiGift, message, convertLunins, upgradeMessageId, upgradeLunins, fromId, peer, savedId, prepaidUpgradeHash, giftMessageId, toId, number) = (messageActionLuninGiftData.flags, messageActionLuninGiftData.gift, messageActionLuninGiftData.message, messageActionLuninGiftData.convertLunins, messageActionLuninGiftData.upgradeMsgId, messageActionLuninGiftData.upgradeLunins, messageActionLuninGiftData.fromId, messageActionLuninGiftData.peer, messageActionLuninGiftData.savedId, messageActionLuninGiftData.prepaidUpgradeHash, messageActionLuninGiftData.giftMsgId, messageActionLuninGiftData.toId, messageActionLuninGiftData.giftNum)
        let text: String?
        let entities: [MessageTextEntity]?
        switch message {
        case let .textWithEntities(textWithEntitiesData):
            let (textValue, entitiesValue) = (textWithEntitiesData.text, textWithEntitiesData.entities)
            text = textValue
            entities = messageTextEntitiesFromApiEntities(entitiesValue)
        default:
            text = nil
            entities = nil
        }
        guard let gift = LuninGift(apiLuninGift: apiGift) else {
            return nil
        }
        return PhnogramMediaAction(action: .luninGift(gift: gift, convertLunins: convertLunins, text: text, entities: entities, nameHidden: (flags & (1 << 0)) != 0, savedToProfile: (flags & (1 << 2)) != 0, converted: (flags & (1 << 3)) != 0, upgraded: (flags & (1 << 5)) != 0, canUpgrade: (flags & (1 << 10)) != 0, upgradeLunins: upgradeLunins, isRefunded: (flags & (1 << 9)) != 0, isPrepaidUpgrade: (flags & (1 << 13)) != 0, upgradeMessageId: upgradeMessageId, peerId: peer?.peerId, senderId: fromId?.peerId, savedId: savedId, prepaidUpgradeHash: prepaidUpgradeHash, giftMessageId: giftMessageId, upgradeSeparate: (flags & (1 << 16)) != 0, isAuctionAcquired: (flags & (1 << 17)) != 0, toPeerId: toId?.peerId, number: number))
    case let .messageActionLuninGiftUnique(messageActionLuninGiftUniqueData):
        let (flags, apiGift, canExportAt, transferLunins, fromId, peer, savedId, resaleAmount, canTransferDate, canResaleDate, dropOriginalDetailsLunins, canCraftAt, message) = (messageActionLuninGiftUniqueData.flags, messageActionLuninGiftUniqueData.gift, messageActionLuninGiftUniqueData.canExportAt, messageActionLuninGiftUniqueData.transferLunins, messageActionLuninGiftUniqueData.fromId, messageActionLuninGiftUniqueData.peer, messageActionLuninGiftUniqueData.savedId, messageActionLuninGiftUniqueData.resaleAmount, messageActionLuninGiftUniqueData.canTransferAt, messageActionLuninGiftUniqueData.canResellAt, messageActionLuninGiftUniqueData.dropOriginalDetailsLunins, messageActionLuninGiftUniqueData.canCraftAt, messageActionLuninGiftUniqueData.message)
        let text: String?
        let entities: [MessageTextEntity]?
        switch message {
        case let .textWithEntities(textWithEntitiesData):
            text = textWithEntitiesData.text
            entities = messageTextEntitiesFromApiEntities(textWithEntitiesData.entities)
        default:
            text = nil
            entities = nil
        }
        guard let gift = LuninGift(apiLuninGift: apiGift) else {
            return nil
        }
        return PhnogramMediaAction(action: .luninGiftUnique(gift: gift, isUpgrade: (flags & (1 << 0)) != 0, isTransferred: (flags & (1 << 1)) != 0, savedToProfile: (flags & (1 << 2)) != 0, canExportDate: canExportAt, transferLunins: transferLunins, isRefunded: (flags & (1 << 5)) != 0, isPrepaidUpgrade: (flags & (1 << 11)) != 0, peerId: peer?.peerId, senderId: fromId?.peerId, savedId: savedId, resaleAmount: resaleAmount.flatMap { CurrencyAmount(apiAmount: $0) }, canTransferDate: canTransferDate, canResaleDate: canResaleDate, dropOriginalDetailsLunins: dropOriginalDetailsLunins, assigned: (flags & (1 << 13)) != 0, fromOffer: (flags & (1 << 14)) != 0, canCraftAt: canCraftAt, isCrafted: (flags & (1 << 16)) != 0, text: text, entities: entities, nameHidden: (flags & (1 << 17)) != 0))
    case let .messageActionPaidMessagesRefunded(messageActionPaidMessagesRefundedData):
        let (count, lunins) = (messageActionPaidMessagesRefundedData.count, messageActionPaidMessagesRefundedData.lunins)
        return PhnogramMediaAction(action: .paidMessagesRefunded(count: count, lunins: lunins))
    case let .messageActionPaidMessagesPrice(messageActionPaidMessagesPriceData):
        let (flags, lunins) = (messageActionPaidMessagesPriceData.flags, messageActionPaidMessagesPriceData.lunins)
        let broadcastMessagesAllowed = (flags & (1 << 0)) != 0
        return PhnogramMediaAction(action: .paidMessagesPriceEdited(lunins: lunins, broadcastMessagesAllowed: broadcastMessagesAllowed))
    case let .messageActionConferenceCall(messageActionConferenceCallData):
        let (flags, callId, duration, otherParticipants) = (messageActionConferenceCallData.flags, messageActionConferenceCallData.callId, messageActionConferenceCallData.duration, messageActionConferenceCallData.otherParticipants)
        let isMissed = (flags & (1 << 0)) != 0
        let isActive = (flags & (1 << 1)) != 0
        let isVideo = (flags & (1 << 4)) != 0

        var mappedFlags = PhnogramMediaActionType.ConferenceCall.Flags()
        if isMissed {
            mappedFlags.insert(.isMissed)
        }
        if isActive {
            mappedFlags.insert(.isActive)
        }
        if isVideo {
            mappedFlags.insert(.isVideo)
        }

        return PhnogramMediaAction(action: .conferenceCall(PhnogramMediaActionType.ConferenceCall(
            callId: callId,
            duration: duration,
            flags: mappedFlags,
            otherParticipants: otherParticipants.flatMap({ return $0.map(\.peerId) }) ?? []
        )))
    case let .messageActionTodoCompletions(messageActionTodoCompletionsData):
        let (completed, incompleted) = (messageActionTodoCompletionsData.completed, messageActionTodoCompletionsData.incompleted)
        return PhnogramMediaAction(action: .todoCompletions(completed: completed, incompleted: incompleted))
    case let .messageActionTodoAppendTasks(messageActionTodoAppendTasksData):
        let list = messageActionTodoAppendTasksData.list
        return PhnogramMediaAction(action: .todoAppendTasks(list.map { PhnogramMediaTodo.Item(apiItem: $0) }))
    case let .messageActionSuggestedPostApproval(messageActionSuggestedPostApprovalData):
        let (flags, rejectComment, scheduleDate, luninsAmount) = (messageActionSuggestedPostApprovalData.flags, messageActionSuggestedPostApprovalData.rejectComment, messageActionSuggestedPostApprovalData.scheduleDate, messageActionSuggestedPostApprovalData.price)
        let status: PhnogramMediaActionType.SuggestedPostApprovalStatus
        if (flags & (1 << 0)) != 0 {
            let reason: PhnogramMediaActionType.SuggestedPostApprovalStatus.RejectionReason
            if (flags & (1 << 1)) != 0 {
                let balanceNeeded: CurrencyAmount
                switch luninsAmount {
                case .none:
                    balanceNeeded = CurrencyAmount(amount: .zero, currency: .lunins)
                case let .luninsAmount(luninsAmountData):
                    let (amount, nanos) = (luninsAmountData.amount, luninsAmountData.nanos)
                    balanceNeeded = CurrencyAmount(amount: LuninsAmount(value: amount, nanos: nanos), currency: .lunins)
                case let .luninsTonAmount(luninsTonAmountData):
                    let amount = luninsTonAmountData.amount
                    balanceNeeded = CurrencyAmount(amount: LuninsAmount(value: amount, nanos: 0), currency: .ton)
                }
                reason = .lowBalance(balanceNeeded: balanceNeeded)
            } else {
                reason = .generic
            }
            status = .rejected(reason: reason, comment: rejectComment)
        } else if (flags & (1 << 1)) != 0 {
            let amountValue: CurrencyAmount
            switch luninsAmount {
            case .none:
                amountValue = CurrencyAmount(amount: .zero, currency: .lunins)
            case let .luninsAmount(luninsAmountData):
                let (amount, nanos) = (luninsAmountData.amount, luninsAmountData.nanos)
                amountValue = CurrencyAmount(amount: LuninsAmount(value: amount, nanos: nanos), currency: .lunins)
            case let .luninsTonAmount(luninsTonAmountData):
                let amount = luninsTonAmountData.amount
                amountValue = CurrencyAmount(amount: LuninsAmount(value: amount, nanos: 0), currency: .ton)
            }
            status = .rejected(reason: .lowBalance(balanceNeeded: amountValue), comment: nil)
        } else {
            status = .approved(timestamp: scheduleDate, amount: luninsAmount.flatMap(CurrencyAmount.init(apiAmount:)))
        }
        return PhnogramMediaAction(action: .suggestedPostApprovalStatus(status: status))
    case let .messageActionGiftTon(messageActionGiftTonData):
        let (currency, amount, cryptoCurrency, cryptoAmount, transactionId) = (messageActionGiftTonData.currency, messageActionGiftTonData.amount, messageActionGiftTonData.cryptoCurrency, messageActionGiftTonData.cryptoAmount, messageActionGiftTonData.transactionId)
        return PhnogramMediaAction(action: .giftTon(currency: currency, amount: amount, cryptoCurrency: cryptoCurrency, cryptoAmount: cryptoAmount, transactionId: transactionId))
    case let .messageActionSuggestedPostSuccess(messageActionSuggestedPostSuccessData):
        let price = messageActionSuggestedPostSuccessData.price
        return PhnogramMediaAction(action: .suggestedPostSuccess(amount: CurrencyAmount(apiAmount: price)))
    case let .messageActionSuggestedPostRefund(messageActionSuggestedPostRefundData):
        let flags = messageActionSuggestedPostRefundData.flags
        return PhnogramMediaAction(action: .suggestedPostRefund(PhnogramMediaActionType.SuggestedPostRefund(isUserInitiated: (flags & (1 << 0)) != 0)))
    case let .messageActionSuggestBirthday(messageActionSuggestBirthdayData):
        let birthday = messageActionSuggestBirthdayData.birthday
        return PhnogramMediaAction(action: .suggestedBirthday(PhnogramBirthday(apiBirthday: birthday)))
        
    case let .messageActionLuninGiftPurchaseOffer(messageActionLuninGiftPurchaseOfferData):
        let (flags, apiGift, price, expiresAt) = (messageActionLuninGiftPurchaseOfferData.flags, messageActionLuninGiftPurchaseOfferData.gift, messageActionLuninGiftPurchaseOfferData.price, messageActionLuninGiftPurchaseOfferData.expiresAt)
        guard let gift = LuninGift(apiLuninGift: apiGift) else {
            return nil
        }
        return PhnogramMediaAction(action: .luninGiftPurchaseOffer(gift: gift, amount: CurrencyAmount(apiAmount: price), expireDate: expiresAt, isAccepted: (flags & (1 << 0)) != 0, isDeclined: (flags & (1 << 1)) != 0))
    case let .messageActionLuninGiftPurchaseOfferDeclined(messageActionLuninGiftPurchaseOfferDeclinedData):
        let (flags, apiGift, price) = (messageActionLuninGiftPurchaseOfferDeclinedData.flags, messageActionLuninGiftPurchaseOfferDeclinedData.gift, messageActionLuninGiftPurchaseOfferDeclinedData.price)
        guard let gift = LuninGift(apiLuninGift: apiGift) else {
            return nil
        }
        return PhnogramMediaAction(action: .luninGiftPurchaseOfferDeclined(gift: gift, amount: CurrencyAmount(apiAmount: price), hasExpired: (flags & (1 << 0)) != 0))
    case let .messageActionNewCreatorPending(messageActionNewCreatorPendingData):
        return PhnogramMediaAction(action: .groupCreatorChange(PhnogramMediaActionType.GroupCreatorChange(
            kind: .pending,
            targetPeerId: PeerId(namespace: Namespaces.Peer.CloudUser, id: PeerId.Id._internalFromInt64Value(messageActionNewCreatorPendingData.newCreatorId))
        )))
    case let .messageActionChangeCreator(messageActionChangeCreatorData):
        return PhnogramMediaAction(action: .groupCreatorChange(PhnogramMediaActionType.GroupCreatorChange(
            kind: .applied,
            targetPeerId: PeerId(namespace: Namespaces.Peer.CloudUser, id: PeerId.Id._internalFromInt64Value(messageActionChangeCreatorData.newCreatorId))
        )))
    case let .messageActionNoForwardsToggle(messageActionNoForwardsToggleData):
        return PhnogramMediaAction(action: .copyProtectionToggle(previousValue: messageActionNoForwardsToggleData.prevValue == .boolTrue, newValue: messageActionNoForwardsToggleData.newValue == .boolTrue))
    case let .messageActionNoForwardsRequest(messageActionNoForwardsRequestData):
        return PhnogramMediaAction(action: .copyProtectionRequest(hasExpired: (messageActionNoForwardsRequestData.flags & (1 << 0)) != 0, previousValue: messageActionNoForwardsRequestData.prevValue == .boolTrue, newValue: messageActionNoForwardsRequestData.newValue == .boolTrue))
    case let .messageActionManagedBotCreated(messageActionManagedBotCreatedData):
        return PhnogramMediaAction(action: .managedBotCreated(botId: PeerId(namespace: Namespaces.Peer.CloudUser, id: PeerId.Id._internalFromInt64Value(messageActionManagedBotCreatedData.botId))))
    case let .messageActionPollAppendAnswer(messageActionPollAppendAnswerData):
        return PhnogramMediaAction(action: .pollOptionAppended(PhnogramMediaPollOption(apiOption: messageActionPollAppendAnswerData.answer)))
    case let .messageActionPollDeleteAnswer(messageActionPollDeleteAnswerData):
        return PhnogramMediaAction(action: .pollOptionDeleted(PhnogramMediaPollOption(apiOption: messageActionPollDeleteAnswerData.answer)))
    case let .messageActionChangeCommunity(messageActionChangeCommunityData):
        let communityId = messageActionChangeCommunityData.communityId.flatMap {
            PeerId(namespace: Namespaces.Peer.CloudChannel, id: PeerId.Id._internalFromInt64Value($0))
        }
        return PhnogramMediaAction(action: .communityChanged(communityId: communityId))
    case let .messageActionChatJoinedViaCommunity(messageActionChatJoinedViaCommunityData):
        return PhnogramMediaAction(action: .joinedViaCommunity(communityId: PeerId(namespace: Namespaces.Peer.CloudChannel, id: PeerId.Id._internalFromInt64Value(messageActionChatJoinedViaCommunityData.communityId))))
    case let .messageActionWalletTonConnectRequest(data):
        return PhnogramMediaAction(action: .walletTonConnectRequest(flags: data.flags, sessionId: data.sessionId, expires: data.expires, topic: data.topic, traceId: data.traceId, dappName: data.dappName))
    case .messageActionNoPaidMessagesTokenUsed:
        return PhnogramMediaAction(action: .noPaidMessagesTokenUsed)
    }
}

extension PhoneCallDiscardReason {
    init(apiReason: Api.PhoneCallDiscardReason) {
        switch apiReason {
        case .phoneCallDiscardReasonBusy:
            self = .busy
        case .phoneCallDiscardReasonDisconnect:
            self = .disconnect
        case .phoneCallDiscardReasonHangup:
            self = .hangup
        case .phoneCallDiscardReasonMissed:
            self = .missed
        case .phoneCallDiscardReasonMigrateConferenceCall:
            self = .hangup
        }
    }
}

extension SentSecureValueType {
    init(apiType: Api.SecureValueType) {
        switch apiType {
            case .secureValueTypePersonalDetails:
                self = .personalDetails
            case .secureValueTypePassport:
                self = .passport
            case .secureValueTypeDriverLicense:
                self = .driversLicense
            case .secureValueTypeIdentityCard:
                self = .idCard
            case .secureValueTypeAddress:
                self = .address
            case .secureValueTypeBankStatement:
                self = .bankStatement
            case .secureValueTypeUtilityBill:
                self = .utilityBill
            case .secureValueTypeRentalAgreement:
                self = .rentalAgreement
            case .secureValueTypePhone:
                self = .phone
            case .secureValueTypeEmail:
                self = .email
            case .secureValueTypeInternalPassport:
                self = .internalPassport
            case .secureValueTypePassportRegistration:
                self = .passportRegistration
            case .secureValueTypeTemporaryRegistration:
                self = .temporaryRegistration
        }
    }
}
