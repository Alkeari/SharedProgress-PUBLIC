"""Generates settings.lua in English and in every language Palworld ships.

Sources (the only files to edit):
  tools/lang/settings/settings.template.lua   the file's shape and values, with {key} for text.
  tools/lang/settings/en.tsv                 the English text: key <TAB> text.
  tools/lang/settings/translations/<code>.tsv the same keys in one other language.

Writes:
  Scripts/settings.lua                 the English file that ships and the live config.
  Assets/lang/settings/en.lua          a byte-for-byte copy, which the mod compares against to
                                       know the player has not edited settings.lua yet.
  Assets/lang/settings/<code>.lua      the copy the mod swaps in for a game in that language.

A line that is only `-- {key}` is wrapped to 80 columns; `{key|hang}` indents its continuation
lines by two spaces. Any other {key} is replaced in place. A translation missing a key or adding
one is refused and its file not written, exactly as build_lang.py refuses an ini.

Usage:
  python tools/lang/build_settings.py
"""
from __future__ import annotations

import re
import sys
import unicodedata
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_lang import LANGUAGES, ROOT, read_tsv, validate  # noqa: E402

SOURCE = ROOT / "tools" / "lang" / "settings"
TEMPLATE = SOURCE / "settings.template.lua"
TRANSLATIONS = SOURCE / "translations"
SCRIPTS_FILE = ROOT / "Scripts" / "settings.lua"
OUT_DIR = ROOT / "Assets" / "lang" / "settings"
WIDTH = 80

WRAPPED = re.compile(r"^(\s*)-- \{(\w+)(\|hang)?\}$")
INLINE = re.compile(r"\{(\w+)\}")


# One unbreakable piece: a Japanese or Chinese character, or a run of anything else, with the opening
# marks before it and the closing marks after it, so no line splits a word or starts with a full stop.
_WIDE = "\u3040-\u30ff\u3400-\u9fff"
_OPEN, _CLOSE = "\uff08\u300c\u201c", "\uff09\u300d\u201d\u3002\u3001\uff0c\uff1b\uff1a\u30fc"
PIECE = re.compile(rf"\s+|[{_OPEN}]*(?:[{_WIDE}]|[^\s{_WIDE}{_OPEN}{_CLOSE}]+)[{_CLOSE}]*|\S")


def columns(text: str) -> int:
    return sum(0 if unicodedata.category(c) == "Mn" else
               2 if unicodedata.east_asian_width(c) in "WF" else 1 for c in text)


def wrap(text: str, first: str, rest: str) -> list[str]:
    """Wraps to WIDTH screen columns. A run with no break in it, as in Thai, may run past."""
    lines, line, empty = [], first, True
    for piece in PIECE.findall(text):
        if not empty and columns((line + piece).rstrip()) > WIDTH:
            lines.append(line.rstrip())
            line, empty = rest, True
        if empty and piece.isspace():
            continue
        line, empty = line + piece, False
    return lines + [line.rstrip()]


def template_keys() -> set[str]:
    return set(re.findall(r"\{(\w+)(?:\|hang)?\}", TEMPLATE.read_text(encoding="utf-8")))


def render(strings: dict[str, str]) -> str:
    out: list[str] = []
    for line in TEMPLATE.read_text(encoding="utf-8").splitlines():
        whole = WRAPPED.match(line)
        if whole:
            indent, key, hang = whole.groups()
            prefix = indent + "-- "
            out.extend(wrap(strings[key], prefix, prefix + ("  " if hang else "")))
        else:
            out.append(INLINE.sub(lambda m: strings[m.group(1)], line))
    return "\n".join(out) + "\n"


def main() -> int:
    en = read_tsv(SOURCE / "en.tsv")
    keys = template_keys()
    if keys != set(en):
        print(f"en.tsv and the template disagree: {sorted(keys ^ set(en))}")
        return 1
    english = render(en)
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for path in (SCRIPTS_FILE, OUT_DIR / "en.lua"):
        path.write_text(english, encoding="utf-8", newline="\n")
    print(f"en: {len(en)} keys")
    failed = False
    for code in LANGUAGES:
        path = TRANSLATIONS / f"{code}.tsv"
        if not path.exists():
            # Translation happens once, right before a release; the mod keeps English
            # for a language with no file, so a missing one only fails the release gate.
            print(f"{code}: no translation file, skipped")
            failed = True
            continue
        problems = validate(en, read_tsv(path))
        if problems:
            failed = True
            print(f"{code}: REJECTED")
            for problem in problems[:20]:
                print(f"  {problem}")
            continue
        (OUT_DIR / f"{code}.lua").write_text(render(read_tsv(path)), encoding="utf-8", newline="\n")
        print(f"{code}: {len(en)} keys")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
