import Std

/-!
# 购物车并发模型（shopping-cart）

建模对象：`CartServiceImpl.addProductToCart` 的 check-then-set 模式。
它先读商品可用库存，再写当前用户的购物车数量；两个用户可能同时读到同一个旧值，
各自都认为最后一件可订，导致超卖。

本模型只记录风险，**不修改 Java 源码**——修复属于行为变更，需人工批准。

建模假设：
- 库存 s、两个用户的请求量 a b 均为 Nat。
- 非原子版本：两人基于同一个库存快照 s 各自决定预留量。
- 原子版本：顺序扣减，第二人看到第一人预留后的剩余库存。
-/

/-- 非原子 check-then-set：两人都基于库存快照 s -/
def reserveRacy (s a b : Nat) : Nat :=
  min a s + min b s

/-- 原子预留：第二人看到第一人预留后的剩余 -/
def reserveAtomic (s a b : Nat) : Nat :=
  let ra := min a s
  ra + min b (s - ra)

/-! ## 安全性质 -/

theorem atomic_no_oversell (s a b : Nat) : reserveAtomic s a b ≤ s := by
  unfold reserveAtomic
  dsimp
  have h1 : min a s ≤ s := Nat.min_le_right a s
  have h2 : min b (s - min a s) ≤ s - min a s := Nat.min_le_right b (s - min a s)
  omega

/-! ## 已定位风险：非原子版本会超卖 -/

theorem racy_oversell : reserveRacy 1 1 1 = 2 := by
  native_decide

theorem racy_exceeds_stock : reserveRacy 1 1 1 > 1 := by
  native_decide

/-! ## 定量刻画变更范围：库存充足时两版本一致 -/

theorem racy_eq_atomic_when_enough (s a b : Nat) (h : a + b ≤ s) :
    reserveRacy s a b = reserveAtomic s a b := by
  unfold reserveRacy reserveAtomic
  have ha : a ≤ s := by omega
  have hb : b ≤ s - a := by omega
  have hbs : b ≤ s := by omega
  simp [Nat.min_eq_left ha, Nat.min_eq_left hb, Nat.min_eq_left hbs]

/-! ## 修复：带库存守卫的原子扣减（用户已批准 2026-12-20）

对应 Java：`update product set pquantity = pquantity - ? where pid = ? and pquantity >= ?`。
只有库存足够时才扣减；否则整条更新影响 0 行，订单失败且不产生负数库存。
-/

def guardedSell (stock qty : Nat) : Option Nat :=
  if qty ≤ stock then some (stock - qty) else none

theorem guardedSell_succeeds (stock qty : Nat) (h : qty ≤ stock) :
    guardedSell stock qty = some (stock - qty) := by
  simp [guardedSell, h]

theorem guardedSell_rejects (stock qty : Nat) (h : stock < qty) :
    guardedSell stock qty = none := by
  simp [guardedSell, h]

theorem guardedSell_never_negative (stock qty k : Nat)
    (h : guardedSell stock qty = some k) : k ≤ stock := by
  by_cases hq : qty ≤ stock
  · simp [guardedSell, hq] at h
    omega
  · simp [guardedSell, hq] at h

/-! 守卫把超卖请求变成明确的失败，而不是悄悄产生负库存 -/

theorem guardedSell_rejects_racy_case : guardedSell 1 2 = none := by
  native_decide

theorem guardedSell_success_when_enough : guardedSell 1 1 = some 0 := by
  native_decide
