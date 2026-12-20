#!/usr/bin/env python3
"""静态源码形状检查：在 CI 中确认 Java 改动与已证明的模型一致。"""
import re
import sys
from pathlib import Path

sys.stdout.reconfigure(encoding="utf-8")

ROOT = Path(__file__).resolve().parent.parent
APP = ROOT.parents[2] / "projects" / "shopping-cart" / "src" / "com" / "shashi"


def norm(s: str) -> str:
    return re.sub(r"\s+", " ", s).strip()


def check() -> int:
    errors = []
    cart = norm((APP / "service/impl/CartServiceImpl.java").read_text(encoding="utf-8"))
    product = norm((APP / "service/impl/ProductServiceImpl.java").read_text(encoding="utf-8"))
    order = norm((APP / "service/impl/OrderServiceImpl.java").read_text(encoding="utf-8"))
    idutil = (APP / "utility/IDUtil.java").read_text(encoding="utf-8")

    if "int cartQuantity = 0;" not in cart:
        errors.append("CartServiceImpl: 缺少无行时 cartQuantity=0 的初始化")
    if 'if (rs.next()) { cartQuantity = rs.getInt("quantity"); }' not in cart:
        errors.append("CartServiceImpl: 缺少有行时读取 quantity 的分支")
    old_guard = 'if (rs.next()) { int cartQuantity = rs.getInt("quantity"); ProductBean product'
    if old_guard in cart:
        errors.append("CartServiceImpl: 仍是旧结构（整个逻辑被 rs.next() guard 包住）")
    if "prodQty - availableQty" not in cart:
        errors.append("CartServiceImpl: 缺货登记量算式被改动，与已证明模型不符")
    if "if (availableQty < prodQty)" not in cart:
        errors.append("CartServiceImpl: 库存判断条件被改动")
    if "public static boolean canSell(int available, int quantity)" not in product:
        errors.append("ProductServiceImpl: 缺少 canSell 纯守卫")
    if "pquantity >= ?" not in product:
        errors.append("ProductServiceImpl: sellNProduct SQL 缺少原子库存守卫")
    if "return quantity >= 0 && quantity <= available;" not in product:
        errors.append("ProductServiceImpl: canSell 条件被改动")
    sell_pos = order.find("sellNProduct(")
    add_pos = order.find("addOrder(")
    if sell_pos < 0 or (add_pos >= 0 and sell_pos > add_pos):
        errors.append("OrderServiceImpl: 库存扣减未先于 addOrder，失败时会产生半截订单")

    if idutil.count("yyyyMMddHHmmss") != 2:
        errors.append("IDUtil: 应恰有 2 处 HH 模式串")
    if "yyyyMMddhhmmss" in idutil:
        errors.append("IDUtil: 仍存在 hh 12 小时制模式串")

    if errors:
        print("SOURCE SHAPE FAIL:")
        for e in errors:
            print("  " + e)
        return 1
    print("SOURCE SHAPE PASS: Java 改动与 Lean 模型/规格一致")
    return 0


if __name__ == "__main__":
    sys.exit(check())