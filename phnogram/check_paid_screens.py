"""Fails when the list in PhnoStorePolicy.swift and the paid screens in the source no longer match."""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent / "submodules"
POLICY = ROOT / "Display" / "Source" / "PhnoStorePolicy.swift"
CLASS = re.compile(r"^(?:public |open )?(?:final )?class (\w+): *(?:ViewController|ViewControllerComponentContainer)\b", re.M)
PAID = re.compile(r"Star(?!t)|Gift|Wallet|Premium|Payment|Checkout|^Ads|Cocoon|Giveaway")
# Free screens whose name only sounds paid.
FREE = {"PremiumLimitScreen"}


def main() -> int:
    listed = set(re.findall(r'^        "(\w+)": \.', POLICY.read_text(encoding="utf-8"), re.M))
    found = set()
    for path in ROOT.rglob("*.swift"):
        found.update(CLASS.findall(path.read_text(encoding="utf-8", errors="replace")))
    gone = sorted(listed - found)
    missing = sorted(name for name in found - listed - FREE if PAID.search(name))
    for name in gone:
        print(f"listed in PhnoStorePolicy.swift but not in the source: {name}")
    for name in missing:
        print(f"paid screen missing from PhnoStorePolicy.swift: {name}")
    if gone or missing or not listed:
        return 1
    print(f"{len(listed)} paid screens are gated")
    return 0


if __name__ == "__main__":
    sys.exit(main())
