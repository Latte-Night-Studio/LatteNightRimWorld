#!/usr/bin/env python3
"""Extract English source strings for the Ukrainian localization from installed RimWorld.

Sources:
  * Data/Core/Languages/English/Keyed/*.xml        -> keyed strings
  * Data/Core/Languages/Ukrainian*.tar             -> DefInjected keys + "<!-- EN: ... -->" source comments
  * Data/Core/Languages/English/Strings/**         -> plain-text word/name lists

Usage:
  python tools/extract_source.py [--rimworld PATH] [--out DIR]

Output (default translation-source/en/):
  keyed.json        { "<file>": [ {"key": "...", "en": "..."} ] }
  definjected.json  { "<DefType>": [ {"file": "...", "key": "...", "en": "..."} ] }
  strings/          copy of English Strings tree
"""
from __future__ import annotations

import argparse
import glob
import io
import json
import os
import shutil
import sys
import tarfile
import xml.etree.ElementTree as ET
from pathlib import Path

DEFAULT_RIMWORLD = r"C:\Program Files (x86)\Steam\steamapps\common\RimWorld"


def find_rimworld(explicit: str | None) -> Path:
    candidates = [
        explicit,
        os.environ.get("RIMWORLD_DIR"),
        DEFAULT_RIMWORLD,
        r"D:\SteamLibrary\steamapps\common\RimWorld",
    ]
    for c in candidates:
        if c and (Path(c) / "Data" / "Core" / "Languages").is_dir():
            return Path(c)
    sys.exit("RimWorld installation not found. Pass --rimworld PATH or set RIMWORLD_DIR.")


def parse_xml_with_comments(text: str) -> ET.Element:
    parser = ET.XMLParser(target=ET.TreeBuilder(insert_comments=True))
    return ET.fromstring(text, parser=parser)


def extract_keyed(lang_en: Path, out: dict) -> None:
    for path in sorted((lang_en / "Keyed").glob("*.xml")):
        tree = ET.parse(path)
        entries = []
        for node in tree.getroot():
            if not isinstance(node.tag, str):
                continue
            entries.append({"key": node.tag, "en": node.text or ""})
        out[path.name] = entries


def en_from_comment(comment: ET.Element) -> str | None:
    if isinstance(comment.tag, str) or not comment.text:
        return None
    text = comment.text.strip()
    if text.upper().startswith("EN:"):
        return text[3:].strip()
    return None


def extract_definjected(rimworld: Path, out: dict) -> tuple[int, int]:
    tar_paths = sorted(glob.glob(str(rimworld / "Data" / "Core" / "Languages" / "Ukrainian*.tar")))
    if not tar_paths:
        sys.exit("Ukrainian language archive not found in Data/Core/Languages")
    tar_path = tar_paths[0]
    seen: dict[tuple[str, str], str] = {}
    duplicates = 0
    conflicts = 0
    total_files = 0
    with tarfile.open(tar_path, "r:*") as tar:
        for member in tar.getmembers():
            name = member.name.replace("\\", "/")
            if not member.isfile() or not name.startswith("DefInjected/") or not name.endswith(".xml"):
                continue
            total_files += 1
            parts = name.split("/")
            if len(parts) < 3:
                continue
            def_type = parts[1]
            src_file = "/".join(parts[2:])
            raw = tar.extractfile(member).read().decode("utf-8-sig")
            root = parse_xml_with_comments(raw)
            pending_en: str | None = None
            entries = out.setdefault(def_type, [])
            for node in root:
                if not isinstance(node.tag, str):
                    en = en_from_comment(node)
                    if en is not None:
                        pending_en = en
                    continue
                key = node.tag
                en = pending_en if pending_en is not None else ""
                pending_en = None
                scoped = (def_type, key)
                if scoped in seen:
                    duplicates += 1
                    if seen[scoped] != en:
                        conflicts += 1
                        print(f"WARNING: conflicting EN for duplicate key {def_type}/{key}: {seen[scoped]!r} vs {en!r}")
                    continue
                seen[scoped] = en
                entries.append({"file": src_file, "key": key, "en": en})
    return total_files, duplicates


def extract_strings(lang_en: Path, target: Path) -> int:
    src = lang_en / "Strings"
    if target.exists():
        shutil.rmtree(target)
    shutil.copytree(src, target)
    return sum(1 for _ in target.rglob("*") if _.is_file())


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--rimworld", default=None)
    ap.add_argument("--out", default="translation-source/en")
    args = ap.parse_args()

    rimworld = find_rimworld(args.rimworld)
    lang_en = rimworld / "Data" / "Core" / "Languages" / "English"
    out_dir = Path(args.out)
    out_dir.mkdir(parents=True, exist_ok=True)

    keyed: dict = {}
    extract_keyed(lang_en, keyed)
    (out_dir / "keyed.json").write_text(json.dumps(keyed, ensure_ascii=False, indent=1), encoding="utf-8")

    definjected: dict = {}
    files, dups = extract_definjected(rimworld, definjected)
    (out_dir / "definjected.json").write_text(json.dumps(definjected, ensure_ascii=False, indent=1), encoding="utf-8")

    strings_count = extract_strings(lang_en, out_dir / "strings")

    n_keyed = sum(len(v) for v in keyed.values())
    n_def = sum(len(v) for v in definjected.values())
    print(f"RimWorld: {rimworld}")
    print(f"Keyed: {n_keyed} entries in {len(keyed)} files")
    print(f"DefInjected: {n_def} unique entries in {len(definjected)} def types (from {files} official files, {dups} duplicate keys dropped)")
    print(f"Strings: {strings_count} files copied")
    print(f"Written to {out_dir.resolve()}")


if __name__ == "__main__":
    main()
