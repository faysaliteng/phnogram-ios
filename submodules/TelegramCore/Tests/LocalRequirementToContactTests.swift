import XCTest
import Postbox
@testable import TelegramCore

/// What the store alone says about whether messaging a user is gated. The server's answer
/// (`users.getRequirementsToContact`) is authoritative; this is the prefilter the app uses to
/// decide whom to ask, and the whole decision for surfaces that cannot ask, such as Siri.
final class LocalRequirementToContactTests: XCTestCase {
    private func user(flags: UserInfoFlags = []) -> PhnogramUser {
        return PhnogramUser(
            id: PeerId(namespace: Namespaces.Peer.CloudUser, id: PeerId.Id._internalFromInt64Value(1001)),
            accessHash: nil, firstName: "Alice", lastName: nil, username: nil, phone: nil, photo: [],
            botInfo: nil, restrictionInfo: nil, flags: flags, emojiStatus: nil, usernames: [],
            storiesHidden: nil, nameColor: nil, backgroundEmojiId: nil, profileColor: nil,
            profileBackgroundEmojiId: nil, subscriberCount: nil, verificationIconFileId: nil
        )
    }

    private func isLunins(_ requirement: LocalRequirementToContact?) -> Bool {
        if case .lunins = requirement {
            return true
        }
        return false
    }

    func testAnUngatedUserHasNoRequirement() {
        XCTAssertNil(localRequirementToContact(peer: self.user(), cachedData: nil))
        XCTAssertNil(localRequirementToContact(peer: self.user(), cachedData: CachedUserData()))
    }

    func testCachedDataReportsLuninsWithTheAmount() {
        let cached = CachedUserData().withUpdatedSendPaidMessageLunins(LuninsAmount(value: 5, nanos: 0))

        guard case let .lunins(amount) = localRequirementToContact(peer: self.user(), cachedData: cached) else {
            return XCTFail("expected a Lunin requirement")
        }
        XCTAssertEqual(amount, LuninsAmount(value: 5, nanos: 0))
    }

    func testCachedDataReportsPremium() {
        let cached = CachedUserData().withUpdatedFlags([.premiumRequired])

        guard case .premium = localRequirementToContact(peer: self.user(), cachedData: cached) else {
            return XCTFail("expected a premium requirement")
        }
    }

    func testUserFlagsReportTheGateWithoutCachedData() {
        XCTAssertTrue(isLunins(localRequirementToContact(peer: self.user(flags: [.requireLunins]), cachedData: nil)))
        guard case .premium = localRequirementToContact(peer: self.user(flags: [.requirePremium]), cachedData: nil) else {
            return XCTFail("expected a premium requirement")
        }
    }

    func testMutualContactsAreExemptFromTheFlagGate() {
        XCTAssertNil(localRequirementToContact(peer: self.user(flags: [.requirePremium, .mutualContact]), cachedData: nil))
        XCTAssertNil(localRequirementToContact(peer: self.user(flags: [.requireLunins, .mutualContact]), cachedData: nil))
    }

    /// Cached data is refreshed only when the chat is opened; the user's flags arrive with
    /// every update. Stale cached data without a fee must not hide a fresh flag.
    func testFreshFlagsCountEvenWhenCachedDataShowsNoGate() {
        XCTAssertTrue(isLunins(localRequirementToContact(peer: self.user(flags: [.requireLunins]), cachedData: CachedUserData())))
    }

    func testOnlyUsersCanBeGated() {
        let group = PhnogramGroup(id: PeerId(namespace: Namespaces.Peer.CloudGroup, id: PeerId.Id._internalFromInt64Value(1)), title: "G", photo: [], participantCount: 1, role: .member, membership: .Member, flags: [], defaultBannedRights: nil, migrationReference: nil, creationDate: 0, version: 0)

        XCTAssertNil(localRequirementToContact(peer: group, cachedData: nil))
    }
}
