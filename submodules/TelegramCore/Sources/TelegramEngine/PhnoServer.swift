/// Requests of this app that our server has no answer for. What a person could reach them with stays hidden; set one to true
/// once the server has it.
public enum PhnoServer {
    /// `channels.setBoostsToUnblockRestrictions`
    public static let liftsRestrictionsForBoosts = false
    /// `payments.createLuninGiftCollection` and the other requests for collections of gifts
    public static let hasGiftCollections = false
    /// `payments.toggleChatLuninGiftNotifications`
    public static let notifiesChannelsAboutGifts = false
    /// `account.setMainProfileTab`, `channels.setMainProfileTab`
    public static let hasMainProfileTab = false
    /// `channels.updateEmojiStatus`
    public static let hasChannelEmojiStatus = false
    /// `messages.rateTranscribedAudio`
    public static let ratesTranscriptions = false
    /// `channels.convertToGigagroup`
    public static let hasBroadcastGroups = false
}
