#!/usr/bin/env python3
"""无 JDK 时的回退：Python 移植被测逻辑，与 Lean oracle 比对。"""
import subprocess, sys
from pathlib import Path

sys.stdout.reconfigure(encoding="utf-8")
ROOT = Path(__file__).resolve().parent.parent
ORACLE = ROOT / "tests" / "oracle.lean"

def add_item(items, ident):
    if items is None or len(items) == 0:
        return ident
    if ident not in items.split(","):
        return items + "," + ident
    return items

def remove_item(items, ident):
    if items is None:
        return ""
    return items.replace(ident + ",", "").replace("," + ident, "").replace(ident, "")

def main() -> int:
    out = subprocess.run(["lean", "--run", str(ORACLE)], capture_output=True, text=True, check=True).stdout
    rows = [l.strip().split("|") for l in out.splitlines() if "|" in l]
    fails = []
    for tag, idx, items, ident, result in rows:
        source = None if items == "<null>" else items
        expected = add_item(source, ident) if tag == "A" else remove_item(source, ident)
        if expected != result:
            fails.append(f"{tag}{idx}: lean={result} python={expected}")
    print(f"Lean oracle rows: {len(rows)} (A={sum(1 for r in rows if r[0]=='A')}, R={sum(1 for r in rows if r[0]=='R')})")
    if fails:
        print("DIFFERENTIAL FAIL:\n" + "\n".join("  " + f for f in fails))
        return 1
    print("DIFFERENTIAL PASS (Python port, NOT real Java execution)")
    return 0

if __name__ == "__main__":
    sys.exit(main())