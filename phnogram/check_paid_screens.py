"""Fails when the list in PhnoStorePolicy.swift and the paid screens in the source no longer match, or when the app sends
people somewhere else to pay (Apple's rule 3.1.1): no text names codes or their sellers, no screen opens a shop on the web."""
import pathlib
import re
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent / "submodules"
POLICY = ROOT / "Display" / "Source" / "PhnoStorePolicy.swift"
CLASS = re.compile(r"^(?:public |open )?(?:final )?class (\w+): *(?:ViewController|ViewControllerComponentContainer)\b", re.M)
PAID = re.compile(r"Lunin|Gift|Wallet|Premium|Payment|Checkout|^Ads|Cocoon|Giveaway")
TEXTS = ROOT.parent / "Telegram" / "Telegram-iOS"
SELLERS = re.compile(r"voucher|vendor|resellers?\b|gift cards?\b|cheaper|promo codes?\b", re.I)
SHOP = re.compile(r"topup_url|/topup\b|phnogram\.com/(?:buy|pay|shop|store|lunins?(?!-terms)|vendors?|vouchers?|redeem|verified)\b", re.I)
TEXT = re.compile(r'^"([^"]+)" *= *"((?:[^"\\]|\\.)*)";', re.M)
# Free screens whose name only sounds paid.
FREE = {"PremiumLimitScreen"}


def steering(folder: pathlib.Path) -> list:
    found = []
    for path in sorted(folder.rglob("*.strings")):
        for key, text in TEXT.findall(path.read_text(encoding="utf-8", errors="replace")):
            if SELLERS.search(text) or SHOP.search(text):
                found.append(f"{path.parent.name}: {key} = {text[:120]}")
    return found


def self_test() -> None:
    with tempfile.TemporaryDirectory() as folder:
        file = pathlib.Path(folder) / "Localizable.strings"
        file.write_text('"A" = "Pay with Apple";\n', encoding="utf-8")
        assert steering(file.parent) == []
        for text in ("Redeem a voucher", "It is cheaper at phnogram.com", "See https://phnogram.com/buy"):
            file.write_text(f'"A" = "{text}";\n', encoding="utf-8")
            assert len(steering(file.parent)) == 1, text


def main() -> int:
    self_test()
    listed = set(re.findall(r'^        "(\w+)": \.', POLICY.read_text(encoding="utf-8"), re.M))
    found, elsewhere = set(), steering(TEXTS)
    for path in ROOT.rglob("*.swift"):
        source = path.read_text(encoding="utf-8", errors="replace")
        found.update(CLASS.findall(source))
        elsewhere += [f"{path.name}: {match.group()}" for match in SHOP.finditer(source)]
    gone = sorted(listed - found)
    missing = sorted(name for name in found - listed - FREE if PAID.search(name))
    for name in gone:
        print(f"listed in PhnoStorePolicy.swift but not in the source: {name}")
    for name in missing:
        print(f"paid screen missing from PhnoStorePolicy.swift: {name}")
    for text in elsewhere:
        print(f"sends people elsewhere to pay: {text}")
    if gone or missing or elsewhere or not listed:
        return 1
    print(f"{len(listed)} paid screens are gated, and nothing names another place to pay")
    return 0


if __name__ == "__main__":
    sys.exit(main())
