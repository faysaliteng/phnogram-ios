"""Fails when a built app contains the Watch app, or an address, key or bundle id of upstream in any of its files.

Usage: python3 phnogram/check_connections.py <path to the .app>
Also prints every host name found inside, as annotations for GitHub. The ids in OWNER_IDS come from files that only the owner
may change: they are listed as warnings, and every other one is an error.
shortcut: Swift keeps texts of up to 15 letters inside the machine code, where this does not see them; the source check
before publishing covers those.
"""
import base64
import pathlib
import plistlib
import re
import sys
import tempfile

T = "tele" + "gram"
HOSTS = re.compile(
    rf"{T}\.(?:org|me|dog|com)(?![a-z])|(?:^|[^a-z0-9.-])t\.me(?:[^a-z]|$)|telegra\.ph|legra\.ph|(?:^|[^a-z])graph\.org"
    rf"|tdesktop\.com|telesco\.pe|fragment\.com|stel\.com|cdn-{T}|tg\.dev"
    r"|149\.154\.1[67][0-9]\.|91\.108\.[0-9]+\.[0-9]|95\.161\.[67][0-9]\.|91\.105\.192\.|2001:0?67c:0?4e8|2001:0?b28:0?f2", re.I)
# The beginnings of upstream's public server keys.
KEYS = ["MIIBCgKCAQEAyr+18Rex2ohtVy8sroGPBwXD3DOoKCSpjDqYoXgCqB7ioln4eDCF", "MIIBCgKCAQEA6LszBcC1LGzyr992NzE0ieY+BSaOW622Aa9Bd4ZHLl+TuFQ4lo4g"]
DER_HEADER = 9
UPSTREAM_ID = re.compile(rf"(?:org|ph)\.{T}(?:\.[a-z0-9_-]+)*", re.I)
UI = "Frameworks/TelegramUIFramework.framework/"
# Bundle in the main framework: the last part of its id.
OWNER_BUNDLES = {
    "AnimationCompressionBundle": "AnimationCompression",
    "CallScreenMetalSourcesBundle": "CallScreenMetalSources",
    "CameraBundle": "Camera",
    "CameraNeoBundle": "CameraNeo",
    "CameraScreenBundle": "CameraScreen",
    "CompanionResources": "CompanionResources",
    "DrawingUIBundle": "DrawingUI",
    "DustEffectMetalSourcesBundle": "DustEffectMetalSources",
    "LibprismaBundle": "Libprisma",
    "LiquidGlassShapesMetalSourcesBundle": "LiquidGlassShapesMetalSources",
    "MediaEditorBundle": "MediaEditor",
    "MetalEngineMetalSourcesBundle": "MetalEngineMetalSources",
    "PremiumDiamondComponentBundle": "PremiumDiamondComponent",
    "PremiumUIBundle": "PremiumUI",
    "QrStudioMetalSourcesBundle": "QrStudioMetalSources",
    "RichTextEditorUIKitResources": "RichTextEditorUIKitResources",
    "StoryPeerListBundle": "StoryPeerList",
    "TelegramCallsUIBundle": "TelegramCallsUI",
    "VoiceChatActionButtonMetalSourcesBundle": "VoiceChatActionButtonMetalSources",
    "WalletCardComponentMetalSourcesBundle": "WalletCardComponentMetalSources",
    "WalletSendAmountMetalSourcesBundle": "WalletSendAmountMetalSources",
    "WallpaperBackgroundNodeBundle": "WallpaperBackgroundNode",
    "WidgetConformance": "WidgetConformance",
    "WidgetGames": "WidgetGames",
    "WidgetStress": "WidgetStress",
}
OWNER_IDS = {f"{UI}{bundle}.bundle/Info.plist": f"org.{T}.{name}" for bundle, name in OWNER_BUNDLES.items()}
# The type of theme files.
OWNER_IDS["Info.plist"] = f"org.{T}.{T.title()}-iOS.theme"
# A run of eight letters or more: shorter ones are mostly machine code that happens to look like text.
TEXT = re.compile(rb"[\x20-\x7e]{8,}")
URL = re.compile(r"\b(?:https?|wss?|stuns?|turns?):(?://)?([a-z0-9-]+(?:\.[a-z0-9-]+)*\.[a-z]{2,24})", re.I)
BARE = re.compile(r"(?:[a-z0-9-]+\.)+(?:com|org|net|io|me|app|dev|live|ph|goog)", re.I)
ANNOTATION_SIZE = 3500


def key_forms() -> list:
    forms = []
    for key in KEYS:
        number = base64.b64decode(key)[DER_HEADER:]
        forms += [key.encode()[:48], number[:24], number[:24].hex().encode(), number[:24].hex().upper().encode()]
    return forms


def look(data: bytes) -> tuple:
    """(upstream's addresses, keys and bundle ids; all host names) in one file."""
    bad, hosts = {"a server key" for form in key_forms() if form in data}, set()
    for run in TEXT.finditer(data):
        text = run.group().decode("ascii")
        match = HOSTS.search(text)
        if match:
            bad.add(text[max(0, match.start() - 40):match.end() + 40])
        bad.update(UPSTREAM_ID.findall(text))
        hosts.update(host.lower() for host in URL.findall(text))
        if BARE.fullmatch(text):
            hosts.add(text.lower())
    return bad, hosts


def without(value, text: str):
    """The value of a property list with every text that is exactly this one emptied."""
    if isinstance(value, list):
        return [without(item, text) for item in value]
    if isinstance(value, dict):
        return {key: without(item, text) for key, item in value.items()}
    return "" if value == text else value


def split_owner_id(name: str, data: bytes) -> tuple:
    """(the id in this file that only the owner may change, or ""; the file without it)."""
    known = OWNER_IDS.get(name, "")
    if not known:
        return "", data
    info = plistlib.loads(data)
    rest = without(info, known)
    return ("", data) if rest == info else (known, plistlib.dumps(rest))


def check(app: pathlib.Path) -> tuple:
    errors, owner, hosts = [], {}, {}
    if not app.is_dir():
        raise ValueError(f"no app at {app}")
    for path in sorted(app.rglob("*")):
        name = path.relative_to(app).as_posix()
        if path.is_dir() and path.name.lower() == "watch":
            errors.append(f"{name}: the Watch app is inside, and it connects to a foreign server")
        if path.is_file():
            data = path.read_bytes()
            known, data = split_owner_id(name, data)
            if known:
                owner[known] = name
            bad, found = look(data)
            errors += [f"{name}: {text}" for text in sorted(bad)]
            for host in found:
                hosts.setdefault(host, name)
    return errors, owner, hosts


def self_test() -> None:
    with tempfile.TemporaryDirectory() as folder:
        app = pathlib.Path(folder) / "Made up.app"
        app.mkdir()
        (app / "code").write_bytes(b"\x00\x01https://phnogram.com/terms\x00wss://phog.live\x00maps.apple.com\x00com.apple.UIKit\x00at.mean.time\x00")
        assert check(app) == ([], {}, {"phnogram.com": "code", "phog.live": "code", "maps.apple.com": "code"}), check(app)
        number = base64.b64decode(KEYS[0])[DER_HEADER:]
        for content in (f"see https://{T}.org/x", "https://t.me/name", "149.154.167.50:443", KEYS[1], number.hex(), f"org.{T}.NobodyKnowsThis"):
            (app / "library").write_bytes(b"\xff\xfe" + content.encode() + b"\x00")
            assert len(check(app)[0]) == 1, content
        (app / "library").write_bytes(b"\x07" * 5 + number + b"\x07")
        assert check(app)[0] == ["library: a server key"]
        file, known = next(iter(OWNER_IDS.items()))
        (app / file).parent.mkdir(parents=True)
        (app / file).write_bytes(plistlib.dumps({"CFBundleIdentifier": known}, fmt=plistlib.FMT_BINARY))
        (app / "library").write_bytes(b"clean")
        assert check(app)[:2] == ([], {known: file}), check(app)
        (app / file).write_bytes(plistlib.dumps({"CFBundleIdentifier": known + "New"}, fmt=plistlib.FMT_BINARY))
        assert len(check(app)[0]) == 1 and not check(app)[1]
        for file, known in OWNER_IDS.items():
            (app / file).parent.mkdir(parents=True, exist_ok=True)
            (app / file).write_bytes(plistlib.dumps({"A": [{"B": known}], "C": known + "2"}, fmt=plistlib.FMT_BINARY))
            found = check(app)
            assert found[0] == [f"{file}: {known}2"] and found[1] == {known: file}, found
            (app / file).unlink()
        (app / "library").write_bytes(known.encode())
        assert len(check(app)[0]) == 1, "a known id in another file"
        (app / "library").unlink()
        (app / "Watch").mkdir()
        assert len(check(app)[0]) == 1


def annotate(level: str, text: str) -> None:
    print(f"::{level}::" + text.replace("%", "%25").replace("\n", "%0A"))


def annotate_list(level: str, title: str, items: list) -> None:
    """As many items in one annotation as fit: GitHub shows ten for each step and level."""
    line = ""
    for item in items:
        if line and len(line) + len(item) > ANNOTATION_SIZE:
            annotate(level, title + line)
            line = ""
        line += ("; " if line else "") + item
    if line:
        annotate(level, title + line)


def with_files(places: dict) -> list:
    return [f"{name} ({where.rsplit('/', 1)[-1]})" for name, where in sorted(places.items())]


def main() -> int:
    self_test()
    if len(sys.argv) != 2:
        print(__doc__)
        return 2
    errors, owner, hosts = check(pathlib.Path(sys.argv[1]))
    annotate_list("notice", "Host names in the app: ", with_files(hosts))
    annotate_list("warning", "Needs the owner, ids from the build files: ", [f"{name} ({where})" for name, where in sorted(owner.items())])
    annotate_list("error", f"{len(errors)} finding(s): ", errors)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
