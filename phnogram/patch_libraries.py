"""Takes the web address of upstream's servers out of the network engine, which is a submodule and so not changed in our source.

Usage: python3 phnogram/patch_libraries.py   (after `git submodule update --init --recursive`; a second run changes nothing)
"""
import pathlib
import sys

ENGINE = pathlib.Path(__file__).resolve().parent.parent / "third-party/mtproto-engine/crates/mtproto-engine/src/types.rs"
OLD = ".web." + "tele" + "gram.org\")"
# A name that can never be looked up (RFC 2606).
NEW = '.invalid")'


def patched(text: str) -> str:
    if text.count(OLD) + text.count("{suffix}" + NEW) != 1:
        raise ValueError("the web address was not found once in the network engine: look where it went")
    return text.replace(OLD, NEW)


def self_test() -> None:
    sample = 'host: format!("{name}{suffix}' + OLD + ","
    assert patched(sample) == patched(patched(sample)) == 'host: format!("{name}{suffix}.invalid"),'
    try:
        patched("something else")
    except ValueError:
        return
    raise AssertionError("a changed engine was accepted")


if __name__ == "__main__":
    self_test()
    try:
        ENGINE.write_text(patched(ENGINE.read_text(encoding="utf-8")), encoding="utf-8")
    except (OSError, ValueError) as error:
        sys.exit(f"error: {error}")
