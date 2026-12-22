"""Puts our name and links into a built simulator app and refuses one that is still branded as upstream.

Usage: python3 phnogram/brand_app.py <path to the .app>
The app must be signed again afterwards, its frameworks and extensions first: they get a privacy manifest, and the app's
Info.plist and the name of its executable change.
"""
import copy
import pathlib
import plistlib
import re
import shutil
import sys
import tempfile

NAME = "Phnogram"
BUNDLE_ID = "com.phnogram.messenger"
SCHEME = "phnogram"
PRIVACY_MANIFEST = pathlib.Path(__file__).resolve().parent.parent / "Telegram/Telegram-iOS/PrivacyInfo.xcprivacy"
APP_DELEGATE = pathlib.Path(__file__).resolve().parent.parent / "submodules/TelegramUI/Sources/AppDelegate.swift"
UPSTREAM = re.compile("tele" + "gram", re.I)


def renamed(value):
    """The value with upstream's name replaced in every text. Keys stay: iOS and the app read them."""
    if isinstance(value, str):
        return UPSTREAM.sub(NAME, value)
    if isinstance(value, list):
        return [renamed(item) for item in value]
    if isinstance(value, dict):
        return {key: renamed(item) for key, item in value.items()}
    return value


def branded(info: dict) -> dict:
    result = copy.deepcopy(info)
    if result.get("CFBundleIdentifier") != BUNDLE_ID:
        raise ValueError(f"the bundle id is {result.get('CFBundleIdentifier')!r}, expected {BUNDLE_ID!r}")
    result["CFBundleName"] = result["CFBundleDisplayName"] = result["CFBundleExecutable"] = NAME
    result["CFBundleURLTypes"] = [
        {"CFBundleTypeRole": "Editor", "CFBundleURLName": BUNDLE_ID, "CFBundleURLSchemes": [SCHEME]}
    ]
    for key in result:
        if key.endswith("UsageDescription"):
            result[key] = renamed(result[key])
    return result


def rename_executable(app: pathlib.Path, info: dict) -> None:
    """The process, crash reports and the device's lists carry the executable's name. Extensions and frameworks have their own."""
    old, new = app / info["CFBundleExecutable"], app / NAME
    if old == new:
        return
    if new.exists() or not old.is_file():
        raise ValueError(f"cannot rename the executable {old.name!r} to {NAME!r}")
    old.rename(new)


def upstream_names(app: pathlib.Path) -> list:
    """Localised home screen names and permission texts that still carry upstream's name."""
    found = []
    for path in sorted(app.glob("*.lproj/InfoPlist.strings")):
        data = path.read_bytes()
        try:
            texts = plistlib.loads(data)
        except plistlib.InvalidFileException:
            # Not compiled to a property list: "key" = "value"; lines.
            text = data.decode("utf-16" if data[:2] in (b"\xff\xfe", b"\xfe\xff") else "utf-8")
            texts = dict(re.findall(r'"?(\w+)"? *= *"((?:[^"\\]|\\.)*)";', text))
        found += [f"{path.parent.name}: {key}" for key, text in texts.items() if UPSTREAM.search(str(text))]
    return found


def add_privacy_manifests(app: pathlib.Path) -> int:
    """Apple wants the system calls with a reason in the bundle whose code makes them; what is collected stands in the app's.

    shortcut: every bundle lists all of the app's reasons; split them once Apple asks why one lists a call it does not make.
    """
    manifest = plistlib.loads(PRIVACY_MANIFEST.read_bytes())
    shutil.copyfile(PRIVACY_MANIFEST, app / PRIVACY_MANIFEST.name)
    calls = {**manifest, "NSPrivacyCollectedDataTypes": []}
    bundles = [path for pattern in ("Frameworks/*.framework", "PlugIns/*.appex", "Extensions/*.appex") for path in app.glob(pattern)]
    # A framework of somebody else brings its own.
    bundles = [path for path in bundles if not (path / PRIVACY_MANIFEST.name).exists()]
    for path in bundles:
        (path / PRIVACY_MANIFEST.name).write_bytes(plistlib.dumps(calls))
    return len(bundles)


def missing_icons(info: dict) -> list:
    """Icons that the settings offer and the app does not have."""
    offered = re.findall(r'PresentationAppIcon\(name: "(\w+)"', APP_DELEGATE.read_text(encoding="utf-8"))
    return sorted(set(offered[1:]) - set(info.get("CFBundleIcons", {}).get("CFBundleAlternateIcons", {})))


def self_test() -> None:
    info = {"CFBundleIdentifier": BUNDLE_ID, "CFBundleDisplayName": "x", "CFBundleURLTypes": [{"CFBundleURLSchemes": ["ton"]}],
            "NSCameraUsageDescription": "Lets " + "Tele" + "gram take photos", "CFBundleExecutable": "Tele" + "gram"}
    result = branded(info)
    assert result["CFBundleDisplayName"] == result["CFBundleName"] == NAME
    assert result["NSCameraUsageDescription"] == "Lets Phnogram take photos"
    assert result["CFBundleExecutable"] == NAME
    with tempfile.TemporaryDirectory() as folder:
        app = pathlib.Path(folder)
        (app / info["CFBundleExecutable"]).write_bytes(b"code")
        (app / "Frameworks/Own.framework").mkdir(parents=True)
        (app / "Frameworks/Other.framework").mkdir()
        (app / "Frameworks/Other.framework" / PRIVACY_MANIFEST.name).write_bytes(b"theirs")
        assert add_privacy_manifests(app) == 1
        own = plistlib.loads((app / "Frameworks/Own.framework" / PRIVACY_MANIFEST.name).read_bytes())
        assert own["NSPrivacyAccessedAPITypes"] and not own["NSPrivacyCollectedDataTypes"]
        shutil.rmtree(app / "Frameworks")
        (app / PRIVACY_MANIFEST.name).unlink()
        rename_executable(app, info)
        assert [path.name for path in app.iterdir()] == [NAME]
        rename_executable(app, result)
        try:
            rename_executable(app, info)
        except ValueError:
            pass
        else:
            raise AssertionError("a missing executable was accepted")
    assert result["CFBundleURLTypes"][0]["CFBundleURLSchemes"] == [SCHEME]
    try:
        branded({"CFBundleIdentifier": "org.example"})
    except ValueError:
        return
    raise AssertionError("a foreign bundle id was accepted")


def main() -> int:
    self_test()
    if len(sys.argv) != 2:
        print(__doc__)
        return 2
    app = pathlib.Path(sys.argv[1])
    path = app / "Info.plist"
    with path.open("rb") as file:
        info = plistlib.load(file)
    try:
        result = branded(info)
    except ValueError as error:
        print(f"error: {error}")
        return 1
    names = upstream_names(app)
    if names:
        print("error: upstream's name is still in " + ", ".join(names))
        return 1
    if "CFBundleIcons" not in info and "CFBundleIconName" not in info:
        print("error: the app has no icon")
        return 1
    try:
        rename_executable(app, info)
    except ValueError as error:
        print(f"error: {error}")
        return 1
    print(f"{add_privacy_manifests(app)} frameworks and extensions got a privacy manifest")
    icons = missing_icons(info)
    if icons:
        print("::warning::icons in the settings that the app does not have: " + ", ".join(icons))
    with path.open("wb") as file:
        plistlib.dump(result, file, fmt=plistlib.FMT_BINARY)
    print(f"{NAME} {result.get('CFBundleShortVersionString')} ({result.get('CFBundleVersion')}), {BUNDLE_ID}")
    for key in ("CFBundleName", "CFBundleDisplayName", "CFBundleExecutable", "CFBundleURLTypes"):
        print(f"  {key}: built as {info.get(key)!r}, now {result[key]!r}")
    # Not an error: the build files name the modules, and the code loads these files by name.
    left = sorted(str(file.relative_to(app)) for file in app.rglob("*") if UPSTREAM.search(file.name))
    print(f"  {len(left)} files inside still carry upstream's name: {', '.join(left[:40])}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
