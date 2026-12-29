#!/usr/bin/env python3
"""Split translation source JSON into translation tasks for parallel work."""
from __future__ import annotations

import json
from pathlib import Path

MAX_CHARS = 20000
MAX_ENTRIES = 500
SMALL_GROUP_CHARS = 8000
ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "translation-source" / "en"
OUT = ROOT / "translation-source" / "batches"
OUTPUT_ROOT = "Languages/Ukrainian"


def chunk(entries: list[dict], max_chars: int = MAX_CHARS, max_entries: int = MAX_ENTRIES) -> list[list[dict]]:
    chunks: list[list[dict]] = []
    cur: list[dict] = []
    cur_chars = 0
    for e in entries:
        n = len(e["en"])
        if cur and (cur_chars + n > max_chars or len(cur) >= max_entries):
            chunks.append(cur)
            cur = []
            cur_chars = 0
        cur.append(e)
        cur_chars += n
    if cur:
        chunks.append(cur)
    return chunks


def main() -> None:
    if OUT.exists():
        for p in OUT.glob("*.json"):
            p.unlink()
    else:
        OUT.mkdir(parents=True)

    groups: list[dict] = []

    keyed = json.loads((SRC / "keyed.json").read_text(encoding="utf-8"))
    for fname in sorted(keyed):
        stem = Path(fname).stem
        parts = chunk(keyed[fname])
        for i, part in enumerate(parts, 1):
            out_name = f"{stem}.xml" if len(parts) == 1 else f"{stem}_part{i:02d}.xml"
            groups.append({
                "type": "Keyed",
                "base": "keyed",
                "tag": stem + ("" if len(parts) == 1 else f"-{i:02d}"),
                "path": f"{OUTPUT_ROOT}/Keyed/{out_name}",
                "entries": part,
            })

    defs = json.loads((SRC / "definjected.json").read_text(encoding="utf-8"))
    for def_type in sorted(defs):
        parts = chunk(defs[def_type])
        for i, part in enumerate(parts, 1):
            out_name = f"{def_type}.xml" if len(parts) == 1 else f"{def_type}_part{i:02d}.xml"
            groups.append({
                "type": def_type,
                "base": "defs",
                "tag": def_type + ("" if len(parts) == 1 else f"-{i:02d}"),
                "path": f"{OUTPUT_ROOT}/DefInjected/{def_type}/{out_name}",
                "entries": [{"key": e["key"], "en": e["en"]} for e in part],
            })

    # Pack small groups into combined tasks; every group needs its own output file
    # because DefInjected keys are scoped by DefType.
    big = [g for g in groups if g["base"] == "defs" and sum(len(e["en"]) for e in g["entries"]) > SMALL_GROUP_CHARS]
    small = [g for g in groups if g not in big]

    manifest = []

    def write_task(task_id: str, outputs: list[dict]) -> None:
        path = OUT / f"{task_id}.json"
        entries = sum(len(o["entries"]) for o in outputs)
        chars = sum(len(e["en"]) for o in outputs for e in o["entries"])
        clean_outputs = [{"type": o["type"], "path": o["path"], "entries": o["entries"]} for o in outputs]
        path.write_text(
            json.dumps({"id": task_id, "outputs": clean_outputs}, ensure_ascii=False, indent=1),
            encoding="utf-8",
        )
        manifest.append({"id": task_id, "file": f"translation-source/batches/{task_id}.json",
                         "entries": entries, "chars": chars, "outputs": len(outputs)})

    pack: list[dict] = []
    pack_chars = 0
    pack_entries = 0
    n_small = 0

    def flush_pack() -> None:
        nonlocal pack, pack_chars, pack_entries, n_small
        if pack:
            n_small += 1
            prefix = "keyed-misc" if all(g["base"] == "keyed" for g in pack) else "defs-misc"
            write_task(f"{prefix}-{n_small:02d}", pack)
            pack = []
            pack_chars = 0
            pack_entries = 0

    for g in small:
        chars = sum(len(e["en"]) for e in g["entries"])
        if pack and (pack_chars + chars > MAX_CHARS or pack_entries + len(g["entries"]) > MAX_ENTRIES):
            flush_pack()
        pack.append(g)
        pack_chars += chars
        pack_entries += len(g["entries"])
    flush_pack()

    for g in big:
        write_task(f"{g['base']}-{g['tag']}", [g])

    manifest.sort(key=lambda t: t["id"])
    (OUT / "manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"Tasks: {len(manifest)}")
    print(f"Entries: {sum(t['entries'] for t in manifest)}")
    print(f"Chars: {sum(t['chars'] for t in manifest)}")


if __name__ == "__main__":
    main()
