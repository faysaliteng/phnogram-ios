"""Writes the licence notices: THIRD_PARTY_NOTICES.txt and the same text for the app's own screen.

Usage: python3 phnogram/make_licences.py [--check]
Texts come from the licence files in the source, from licence comments at the start of source files in folders without such a
file, and from phnogram/licences for git submodules and for libraries that were added without their licence.
"""
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
NOTICES = ROOT / "THIRD_PARTY_NOTICES.txt"
SWIFT = ROOT / "submodules/SettingsUI/Sources/PhnoLicenceTexts.swift"
EXTRA = ROOT / "phnogram/licences"
LICENCE_FILE = re.compile(r"(?:licen[cs]e|copying|notice|copyright)(?:[._-][^/]*)?", re.I)
# Not in the app: the locked Watch app, build tools, tests, packaging, and licences ffmpeg offers but we do not use.
NOT_SHIPPED = re.compile(r"/WatchApp/|/yasm/|/wpt/|/tests?/|/debian/|/bazel/|/jpgicc/|\.rtf$|\.texi$|\.svg$|COPYING\.(?:GPL|LGPLv3)"
                         r"|^phnogram/|^LICENSE$|^THIRD_PARTY|/td/|CompanionRenderer/Resources|/release/")
CODE = (".c", ".cc", ".cpp", ".h", ".hpp", ".js", ".m", ".mm", ".swift")
COMMENT = re.compile(r"/\*.*?\*/|(?:^[ \t]*//[^\n]*\n)+", re.S | re.M)
TERMS = re.compile(r"Permission is hereby granted|Redistribution and use in source|Licensed under the Apache License|OpenLDAP Public License"
                   r"|disclaims copyright|Permission to use, copy|provided 'as-is'", re.I)
ENDS = ("DAMAGE.", "DAMAGES.", "SOFTWARE.", "under the License.", "source distribution.", "OR PERFORMANCE OF THIS SOFTWARE.")
MIN_SIZE = 200
HEAD_SIZE = 12000
# Folders whose name does not say which library is inside.
TITLES = {"extras": "libjxl apngdis", "icons": "twidget icons", "math": "wamr math", "sandboxed-system-primitives": "wamr CloudABI", "Svg": "nanosvg",
          "TelegramUI": "Readability", "TelegramCore": "FlatBuffers", "LegacyComponents": "Parts of the media editor", "OpusBinding": "opus-tools"}
RULE = "=" * 60
ABOUT = """Phnogram is free software. It is based on the source of another messenger, published by Telegram Messenger LLP and its \
contributors under the GNU General Public License, version 2 or later. Phnogram is not affiliated with them.

You may copy, change and share this app under the terms of that license. It comes with no warranty. The complete source code of \
each version, with our changes, is published. We send it to anyone who asks us at support@phnogram.com, for at least three years after \
the version was published.

The license comes first below, then the libraries inside the app with their own notices."""


def tracked() -> list:
    out = subprocess.run(["git", "ls-files", "-z"], cwd=ROOT, capture_output=True, check=True).stdout
    return [name for name in out.decode("utf-8").split("\0") if name]


def read(name: str) -> str:
    text = (ROOT / name).read_bytes().decode("utf-8", errors="replace").replace("\r", "").replace("\f", "\n")
    return "\n".join(line.rstrip() for line in text.split("\n")).strip()


def component(name: str) -> str:
    """third-party/libjxl/libjxl/third_party/lcms/COPYING is lcms, submodules/lottie-ios/LICENSE is lottie-ios."""
    skip = {"src", "include", "sources", "publicheaders", "third_party", "thirdparty", "third-party", "submodules", "lib", "resources", "core", "libraries"}
    parts = [part for part in name.split("/")[:-1] if part.lower() not in skip]
    return re.sub(r"-[\d.]+$", "", parts[-1]) if parts else name


def uncommented(block: str) -> str:
    lines = [re.sub(r"^[ \t]*(?:/\*+!?|\*+/|\*(?!/)|//+)?[ \t]?", "", line) for line in block.replace("*/", "").split("\n")]
    return re.sub(r"\n{3,}", "\n\n", "\n".join(line.rstrip() for line in lines)).strip()


def split_copyright(text: str) -> tuple:
    lines = text.split("\n")
    own = [line.strip() for line in lines if re.match(r"\s*(?:\\copy\s*)?(?:portions )?(?:\(c\) )?copyright\b.*\d{4}", line, re.I)]
    return own, "\n".join(line for line in lines if line.strip() not in own).strip()


def from_files(names: list) -> list:
    return [(component(name), read(name)) for name in names if LICENCE_FILE.fullmatch(name.rsplit("/", 1)[-1]) and not name.endswith(CODE) and not NOT_SHIPPED.search(name)]


def from_comments(names: list) -> list:
    covered = {name.rsplit("/", 1)[0] + "/" for name in names if "/" in name and not name.endswith(CODE) and LICENCE_FILE.fullmatch(name.rsplit("/", 1)[-1])}
    found = {}
    for name in names:
        if not name.startswith(("submodules/", "third-party/")) or not name.endswith(CODE) or NOT_SHIPPED.search("/" + name):
            continue
        folders = name.split("/")
        if any("/".join(folders[:end]) + "/" in covered for end in range(2, len(folders))) or not (ROOT / name).is_file():
            continue
        head = (ROOT / name).read_bytes()[:HEAD_SIZE].decode("utf-8", errors="replace").replace("\r", "")
        for block in COMMENT.findall(head):
            if TERMS.search(block):
                own, terms = split_copyright(uncommented(block))
                terms = terms[TERMS.search(terms).start():]
                end = max(terms.rfind(last) + len(last) for last in ENDS)
                # What follows the last words of the licence describes the file.
                terms = terms[:end].strip() if end > MIN_SIZE else terms
                entry = found.setdefault((folders[1], re.sub(r"\W+", "", terms).lower()), [folders[1], [], terms])
                entry[1] += [line for line in own if line not in entry[1]]
    return [(title, "\n".join(own) + "\n\n" + terms) for title, own, terms in found.values()]


def merged(entries: list) -> list:
    """One entry for each text, with the names of all libraries that use it."""
    texts = {}
    for folder, text in entries:
        title = TITLES.get(folder, folder)
        names = texts.setdefault(re.sub(r"\W+", "", text).lower(), ([], text))[0]
        if title not in names:
            names.append(title)
    return sorted(((", ".join(sorted(names, key=str.lower)), text) for names, text in texts.values()), key=lambda entry: entry[0].lower())


def notices() -> str:
    names = tracked()
    extra = [(path.stem, read(path.relative_to(ROOT).as_posix())) for path in sorted(EXTRA.glob("*.txt"))]
    entries = [("Phnogram", read("LICENSE"))] + merged(from_files(names) + extra + from_comments(names))
    return ABOUT + "\n\n" + "\n\n\n".join(f"{RULE}\n{title}\n{RULE}\n\n{text}" for title, text in entries) + "\n"


def swift(text: str) -> str:
    if '"""####' in text:
        raise ValueError("a licence text cannot be written as a Swift string")
    return "// Written by phnogram/make_licences.py. Do not edit.\n\nlet phnoLicenceNotices = ####\"\"\"\n" + text + "\"\"\"####\n"


def main() -> int:
    text = notices()
    for path, content in ((NOTICES, text), (SWIFT, swift(text))):
        if "--check" in sys.argv:
            if path.read_text(encoding="utf-8") != content:
                print(f"error: {path.name} is out of date, run python3 phnogram/make_licences.py")
                return 1
        else:
            path.write_text(content, encoding="utf-8", newline="\n")
    print(f"{text.count(RULE) // 2} licence notices, {len(text) // 1024} KB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
