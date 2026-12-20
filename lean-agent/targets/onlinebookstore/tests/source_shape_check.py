#!/usr/bin/env python3
"""onlinebookstore 源码形状检查：确认行为保持重构已落地且旧内联逻辑已移除。"""
import re
import sys
from pathlib import Path

sys.stdout.reconfigure(encoding="utf-8")
ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT.parents[2] / "projects" / "onlinebookstore" / "src" / "main" / "java" / "com" / "bittercode" / "util" / "StoreUtil.java"

def norm(s: str) -> str:
    return re.sub(r"\s+", " ", s).strip()

def check() -> int:
    src = norm(SOURCE.read_text(encoding="utf-8"))
    errors = []
    for needle in [
        "public static String addItemToItems(String items, String selectedBookId)",
        "items = addItemToItems(items, selectedBookId);",
        "if (items == null || items.length() == 0) return selectedBookId;",
        "private static boolean hasItemExact(String items, String selectedBookId)",
        "if (id.equals(selectedBookId)) return true;",
        "if (!hasItemExact(items, selectedBookId)) return items + \",\" + selectedBookId;",
        "public static String removeItemFromItems(String items, String selectedBookId)",
        "items = removeItemFromItems(items, selectedBookId);",
        "if (!id.equals(selectedBookId)) kept.add(id);",
        "return String.join(",", kept);",
    ]:
        if needle not in src:
            errors.append("缺少: " + needle)
    old_remove_chain = "items = items.replace(selectedBookId + \",\", \"\"); items = items.replace(\",\" + selectedBookId, \"\"); items = items.replace(selectedBookId, \"\");"
    if old_remove_chain in src:
        errors.append("仍存在旧的删除内联逻辑")
    if "items.contains(selectedBookId)" in src:
        errors.append("仍存在旧的子串匹配逻辑")
    if errors:
        print("SOURCE SHAPE FAIL:")
        for e in errors:
            print("  " + e)
        return 1
    print("SOURCE SHAPE PASS: 缺陷修复后的源码与 Lean 模型一致")
    return 0

if __name__ == "__main__":
    sys.exit(check())