import XCTest
import Postbox
import TelegramApi
@testable import TelegramCore

final class ChannelInNewsFlagTests: XCTestCase {
    private func apiChannel(flags2: Int32, isMin: Bool = false, left: Bool = false) -> Api.Chat {
        var flags: Int32 = 1 << 5 // broadcast
        if isMin {
            flags |= 1 << 12
        }
        if left {
            flags |= 1 << 2
        }
        return Api.Chat.channel(.init(flags: flags, flags2: flags2, id: 1234, accessHash: isMin ? nil : 5678, title: "News", username: nil, photo: .chatPhotoEmpty, date: 0, restrictionReason: nil, adminRights: nil, bannedRights: nil, defaultBannedRights: nil, participantsCount: nil, usernames: nil, storiesMaxId: nil, color: nil, profileColor: nil, emojiStatus: nil, level: nil, subscriptionUntilDate: nil, botVerificationIcon: nil, sendPaidMessagesLunins: nil, linkedMonoforumId: nil, linkedCommunityId: nil, pinnedMsgId: nil))
    }

    func testInNewsBitMapsToFlag() {
        let channel = parsePhnogramGroupOrChannel(chat: self.apiChannel(flags2: 1 << 21)) as? PhnogramChannel
        XCTAssertEqual(channel?.flags.contains(.isInNews), true)
    }

    func testMissingBitLeavesFlagClear() {
        let channel = parsePhnogramGroupOrChannel(chat: self.apiChannel(flags2: 0)) as? PhnogramChannel
        XCTAssertEqual(channel?.flags.contains(.isInNews), false)
    }

    func testFlagSurvivesPostboxCoding() {
        guard let channel = parsePhnogramGroupOrChannel(chat: self.apiChannel(flags2: 1 << 21)) as? PhnogramChannel else {
            XCTFail("not a channel")
            return
        }
        let encoder = PostboxEncoder()
        channel.encode(encoder)
        let decoded = PhnogramChannel(decoder: PostboxDecoder(buffer: MemoryBuffer(data: encoder.makeData())))
        XCTAssertTrue(decoded.flags.contains(.isInNews))
    }

    // `in_news` is a light join: the channel is followed in News and stays out of Chats.
    func testLightJoinedChannelIsExcludedFromTheChatList() {
        guard let channel = parsePhnogramGroupOrChannel(chat: self.apiChannel(flags2: 1 << 21, left: true)) as? PhnogramChannel else {
            XCTFail("not a channel")
            return
        }
        XCTAssertEqual(channel.participationStatus, .left)
        XCTAssertTrue(channelShouldBeExcludedFromChatList(channel, isHiddenByCollapsedCommunity: { false }))
    }

    // A joined channel appears everywhere, in News or not.
    func testJoinedChannelInNewsStaysInTheChatList() {
        guard let channel = parsePhnogramGroupOrChannel(chat: self.apiChannel(flags2: 1 << 21)) as? PhnogramChannel else {
            XCTFail("not a channel")
            return
        }
        XCTAssertEqual(channel.participationStatus, .member)
        XCTAssertFalse(channelShouldBeExcludedFromChatList(channel, isHiddenByCollapsedCommunity: { false }))
    }

    func testJoinedChannelStaysInTheChatList() {
        guard let channel = parsePhnogramGroupOrChannel(chat: self.apiChannel(flags2: 0)) as? PhnogramChannel else {
            XCTFail("not a channel")
            return
        }
        XCTAssertFalse(channelShouldBeExcludedFromChatList(channel, isHiddenByCollapsedCommunity: { false }))
        XCTAssertTrue(channelShouldBeExcludedFromChatList(channel, isHiddenByCollapsedCommunity: { true }))
    }

    // `in_news` is per-user state that a min constructor does not carry: a min update keeps the stored value.
    func testMinUpdateKeepsStoredFlag() {
        guard let stored = parsePhnogramGroupOrChannel(chat: self.apiChannel(flags2: 1 << 21)) as? PhnogramChannel else {
            XCTFail("not a channel")
            return
        }
        let merged = mergeGroupOrChannel(lhs: stored, rhs: self.apiChannel(flags2: 0, isMin: true)) as? PhnogramChannel
        XCTAssertEqual(merged?.flags.contains(.isInNews), true)
    }
}
