#!/usr/bin/env python3
"""Validate Ukrainian localization outputs against English source."""
from __future__ import annotations

import argparse
import json
import re
import sys
import xml.etree.ElementTree as ET
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "translation-source" / "en"
UK = ROOT / "Languages" / "Ukrainian"

PLACEHOLDER_RE = re.compile(r"\{[^{}]*\}")
BRACKET_RE = re.compile(r"\[[^\[\]]*\]")
MARKUP_RE = re.compile(r"</?[A-Za-z][^<>]*>")


def load_source():
    keyed = {}
    raw_keyed = json.loads((SRC / "keyed.json").read_text(encoding="utf-8"))
    for fname, entries in raw_keyed.items():
        for e in entries:
            keyed[e["key"]] = e["en"]
    defs = defaultdict(dict)
    raw_defs = json.loads((SRC / "definjected.json").read_text(encoding="utf-8"))
    for def_type, entries in raw_defs.items():
        for e in entries:
            defs[def_type][e["key"]] = e["en"]
    return keyed, defs


def parse_output(path: Path):
    tree = ET.parse(path)
    root = tree.getroot()
    if root.tag != "LanguageData":
        raise ValueError(f"root is <{root.tag}>, expected <LanguageData>")
    out = []
    for node in root:
        if not isinstance(node.tag, str):
            continue
        out.append((node.tag, node.text or ""))
    return out


def token_signature(text: str):
    normalized = text.replace("\r\n", "\\n").replace("\n", "\\n")
    return (
        sorted(PLACEHOLDER_RE.findall(normalized)),
        sorted(BRACKET_RE.findall(normalized)),
        sorted(MARKUP_RE.findall(normalized)),
        normalized.count("\\n"),
    )


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--task", help="only check outputs listed in this task id")
    ap.add_argument("--missing", action="store_true", help="list missing keys")
    ap.add_argument("--quiet", action="store_true")
    args = ap.parse_args()

    keyed_src, defs_src = load_source()

    allowed_files = None
    if args.task:
        task = json.loads((ROOT / "translation-source" / "batches" / f"{args.task}.json").read_text(encoding="utf-8"))
        allowed_files = {o["path"] for o in task["outputs"]}

    out_keyed: dict[str, tuple[str, str]] = {}
    out_defs: dict[str, dict[str, tuple[str, str]]] = defaultdict(dict)
    errors: list[str] = []
    warnings: list[str] = []
    dup_errors: list[str] = []

    files = sorted(list(UK.glob("Keyed/*.xml")) + list(UK.glob("DefInjected/**/*.xml")))
    for path in files:
        rel = path.relative_to(ROOT).as_posix()
        if allowed_files is not None and rel not in allowed_files:
            continue
        try:
            entries = parse_output(path)
        except Exception as exc:
            errors.append(f"{rel}: XML parse error: {exc}")
            continue
        is_keyed = "/Keyed/" in f"/{rel}"
        if not is_keyed:
            parts = path.relative_to(UK).parts
            def_type = parts[1] if len(parts) >= 3 else "?"
        for key, text in entries:
            if not text.strip() and key not in {"IndefiniteArticle", "DefiniteArticle"}:
                errors.append(f"{rel}: empty translation for {key}")
            if is_keyed:
                if key in out_keyed:
                    dup_errors.append(f"duplicate keyed key {key}: {out_keyed[key][0]} and {rel}")
                out_keyed[key] = (rel, text)
                src = keyed_src.get(key)
                if src is None:
                    errors.append(f"{rel}: unknown keyed key {key}")
                    continue
            else:
                if key in out_defs[def_type]:
                    dup_errors.append(f"duplicate {def_type}/{key}: {out_defs[def_type][key][0]} and {rel}")
                out_defs[def_type][key] = (rel, text)
                src = defs_src.get(def_type, {}).get(key)
                if src is None:
                    errors.append(f"{rel}: unknown {def_type} key {key}")
                    continue
            if token_signature(src) != token_signature(text):
                warnings.append(
                    f"{rel}: token mismatch for {key}\n    EN: {token_signature(src)}\n    UK: {token_signature(text)}"
                )

    # ---- Strings/ plain-text localization ----
    strings_src_dir = SRC / "strings"
    strings_uk_dir = UK / "Strings"
    strings_stats = {"files": 0, "entries": 0, "missing_files": [], "errors": [], "warnings": []}
    if args.task is None and strings_src_dir.exists():
        src_files = sorted(p.relative_to(strings_src_dir) for p in strings_src_dir.rglob("*.txt"))
        uk_files = sorted(p.relative_to(strings_uk_dir) for p in strings_uk_dir.rglob("*.txt")) if strings_uk_dir.exists() else []
        uk_set = set(uk_files)
        src_set = set(src_files)
        for rel in src_files:
            sp = strings_src_dir / rel
            dp = strings_uk_dir / rel
            if rel not in uk_set:
                strings_stats["missing_files"].append(rel.as_posix())
                errors.append(f"Strings/{rel.as_posix()}: missing file")
                continue
            src_lines = sp.read_text(encoding="utf-8-sig").splitlines()
            dst_lines = dp.read_text(encoding="utf-8").splitlines()
            strings_stats["files"] += 1
            if len(src_lines) != len(dst_lines):
                errors.append(f"Strings/{rel.as_posix()}: line count {len(dst_lines)} != source {len(src_lines)}")
                continue
            for i, (s_line, d_line) in enumerate(zip(src_lines, dst_lines), 1):
                s = s_line.strip()
                d = d_line.strip()
                if not s:
                    if d:
                        errors.append(f"Strings/{rel.as_posix()}:{i}: expected blank line")
                    continue
                if s.startswith("//"):
                    if not d.startswith("//"):
                        errors.append(f"Strings/{rel.as_posix()}:{i}: expected comment line")
                    continue
                if not d:
                    errors.append(f"Strings/{rel.as_posix()}:{i}: empty translation for {s!r}")
                    continue
                if d.startswith("//"):
                    errors.append(f"Strings/{rel.as_posix()}:{i}: unexpected comment instead of translation")
                    continue
                strings_stats["entries"] += 1
                if d == s and not re.fullmatch(r"[IVXLCDM]+|\d+|[^\w]+", s):
                    strings_stats["warnings"].append(f"Strings/{rel.as_posix()}:{i}: untranslated {s!r}")
        for rel in uk_files:
            if rel not in src_set:
                errors.append(f"Strings/{rel.as_posix()}: extra file not in source")
        warnings.extend(strings_stats["warnings"])

    if args.task:
        task = json.loads((ROOT / "translation-source" / "batches" / f"{args.task}.json").read_text(encoding="utf-8"))
        expected_keyed = {}
        expected_defs = defaultdict(dict)
        for o in task["outputs"]:
            if o["type"] == "Keyed":
                for e in o["entries"]:
                    expected_keyed[e["key"]] = e["en"]
            else:
                for e in o["entries"]:
                    expected_defs[o["type"]][e["key"]] = e["en"]
        missing = [k for k in expected_keyed if k not in out_keyed]
        missing += [f"{t}/{k}" for t, d in expected_defs.items() for k in d if k not in out_defs.get(t, {})]
        total = len(expected_keyed) + sum(len(d) for d in expected_defs.values())
        done = total - len(missing)
        print(f"[{args.task}] translated: {done}/{total}")
        for m in missing[:50]:
            print("  MISSING:", m)
        for e in errors:
            print("  ERROR:", e)
        for w in warnings:
            print("  WARN:", w)
        return 1 if (missing or errors) else 0

    missing_keyed = [k for k in keyed_src if k not in out_keyed]
    missing_defs = [(t, k) for t, d in defs_src.items() for k in d if k not in out_defs.get(t, {})]
    total_keyed = len(keyed_src)
    total_defs = sum(len(d) for d in defs_src.values())

    if not args.quiet:
        print(f"Keyed:       {len(out_keyed)}/{total_keyed} ({100*len(out_keyed)/total_keyed:.1f}%)")
        print(f"DefInjected: {total_defs - len(missing_defs)}/{total_defs} ({100*(total_defs-len(missing_defs))/total_defs:.1f}%)")
        if strings_src_dir.exists():
            total_s = len(list(strings_src_dir.rglob("*.txt")))
            print(f"Strings:     {strings_stats['files']}/{total_s} files, {strings_stats['entries']} entries")
        print(f"Errors: {len(errors)}  Duplicates: {len(dup_errors)}  Warnings: {len(warnings)}")
        for e in errors[:30]:
            print("  ERROR:", e)
        for e in dup_errors[:30]:
            print("  DUPLICATE:", e)
        for w in warnings[:20]:
            print("  WARN:", w)
        if len(errors) > 30:
            print(f"  ... and {len(errors)-30} more errors")
        if len(warnings) > 20:
            print(f"  ... and {len(warnings)-20} more warnings")
        if args.missing:
            if missing_keyed:
                print("Missing Keyed:", len(missing_keyed))
                for k in missing_keyed[:50]:
                    print("  ", k)
            by_type = Counter(t for t, _ in missing_defs)
            print("Missing DefInjected by type:")
            for t, n in by_type.most_common():
                print(f"  {t}: {n}")
    return 1 if (errors or dup_errors) else 0


if __name__ == "__main__":
    sys.exit(main())
