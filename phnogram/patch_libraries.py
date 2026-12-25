"""Takes upstream's web address and name out of two libraries that are submodules and so not changed in our source.

Usage: python3 phnogram/patch_libraries.py   (after `git submodule update --init --recursive`; a second run changes nothing)
"""
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
# (file, what is there exactly once, what it becomes)
PATCHES = (
    # The network engine's web address: a name that can never be looked up (RFC 2606).
    ("third-party/mtproto-engine/crates/mtproto-engine/src/types.rs", "{suffix}.web." + "tele" + 'gram.org")', '{suffix}.invalid")'),
    # The name of the program that a call sends to the relay servers.
    ("submodules/TgVoipWebrtc/tgcalls/tgcalls/TurnCustomizerImpl.cpp", 'cricket::STUN_ATTR_SOFTWARE, "Tele' + 'gram "', 'cricket::STUN_ATTR_SOFTWARE, "Phnogram "'),
)


def patched(text: str, old: str, new: str) -> str:
    if text.count(old) + text.count(new) != 1:
        raise ValueError(f"{old!r} was not found once: look where it went")
    return text.replace(old, new)


def self_test() -> None:
    _, old, new = PATCHES[0]
    sample = 'host: format!("{name}' + old + ","
    assert patched(sample, old, new) == patched(patched(sample, old, new), old, new) == 'host: format!("{name}{suffix}.invalid"),'
    for bad in ("something else", old + old):
        try:
            patched(bad, old, new)
        except ValueError:
            continue
        raise AssertionError("a changed library was accepted")


if __name__ == "__main__":
    self_test()
    try:
        for name, old, new in PATCHES:
            path = ROOT / name
            path.write_text(patched(path.read_text(encoding="utf-8"), old, new), encoding="utf-8")
    except (OSError, ValueError) as error:
        sys.exit(f"error: {name}: {error}")
