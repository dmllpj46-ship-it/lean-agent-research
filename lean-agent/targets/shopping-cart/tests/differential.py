#!/usr/bin/env python3
"""无 JDK 回退：Python 移植被测逻辑，与 Lean oracle 比对（A=购物车，S=库存守卫）。"""
import subprocess, sys
from pathlib import Path
sys.stdout.reconfigure(encoding="utf-8")
ROOT = Path(__file__).resolve().parent.parent
ORACLE = ROOT / "tests" / "oracle.lean"

def fixed(a, c, r, row):
    total = r + c
    return (a, total - a, True) if a < total else (total, 0, True)

def main() -> int:
    out = subprocess.run(["lean", "--run", str(ORACLE)], capture_output=True, text=True, check=True).stdout
    rows = [l.strip().split("|") for l in out.splitlines() if "|" in l]
    fails = []
    for parts in rows:
        if parts[0] == "A":
            _, idx, a, c, r, row, qty, demand, changed = parts
            exp = fixed(int(a), int(c), int(r), row == "true")
            got = (int(qty), int(demand), changed == "true")
        else:
            _, idx, s, q, allowed = parts
            exp = int(q) <= int(s)
            got = allowed == "true"
        if exp != got:
            fails.append(f"{parts[0]}{idx}: lean={got} expected={exp}")
    print(f"Lean oracle rows: {len(rows)} (A={sum(1 for r_ in rows if r_[0]=='A')}, S={sum(1 for r_ in rows if r_[0]=='S')})")
    if fails:
        print("DIFFERENTIAL FAIL:\n" + "\n".join("  " + f for f in fails))
        return 1
    print("DIFFERENTIAL PASS (Python port, NOT real Java execution)")
    return 0

if __name__ == "__main__":
    sys.exit(main())