import Std

/-!
# 购物车参考模型（对应 CartServiceImpl.addProductToCart）

建模假设（见 specs/shopping-cart-cart.md）：
- 所有数量用 Nat 表示，忽略 Java int 的 32 位溢出（请求量有上界）。
- 只建模纯逻辑部分：库存 available、购物车现有量 inCart、本次请求量 requested。
- hasRow 表示 usercart 中是否已存在该 (username, prodid) 行。
- 忽略 SQL 异常与邮件发送等副作用。
-/

structure CartInput where
  available  : Nat
  inCart     : Nat
  requested  : Nat
  hasRow     : Bool
  deriving DecidableEq

structure CartResult where
  newQty   : Nat
  demand   : Nat
  changed  : Bool
  deriving DecidableEq

/-- 现状：老 Java 逻辑。若购物车无行，则什么都不做（status 保持失败）。 -/
def addLegacy (i : CartInput) : CartResult :=
  if !i.hasRow then
    { newQty := i.inCart, demand := 0, changed := false }
  else
    let total := i.requested + i.inCart
    if i.available < total then
      { newQty := i.available, demand := total - i.available, changed := true }
    else
      { newQty := total, demand := 0, changed := true }

/-- 重构后：缺失行时 insert；其余语义与老逻辑一致。 -/
def addFixed (i : CartInput) : CartResult :=
  let total := i.requested + i.inCart
  if i.available < total then
    { newQty := i.available, demand := total - i.available, changed := true }
  else
    { newQty := total, demand := 0, changed := true }

/-! ## 安全性质（safety） -/

theorem legacy_capacity_safe (i : CartInput) (h : i.hasRow) :
    (addLegacy i).newQty ≤ i.available := by
  unfold addLegacy
  simp [h]
  by_cases hlt : i.available < i.requested + i.inCart
  · simp [hlt]
  · simp [hlt]
    omega

theorem fixed_capacity_safe (i : CartInput) :
    (addFixed i).newQty ≤ i.available := by
  unfold addFixed
  by_cases hlt : i.available < i.requested + i.inCart
  · simp [hlt]
  · simp [hlt]
    omega

/-! ## 需求登记正确性 -/

theorem fixed_demand_eq (i : CartInput) (hlt : i.available < i.requested + i.inCart) :
    (addFixed i).demand = i.requested + i.inCart - i.available := by
  simp [addFixed, hlt]

theorem fixed_demand_zero_when_enough (i : CartInput)
    (hcap : i.requested + i.inCart ≤ i.available) :
    (addFixed i).demand = 0 := by
  by_cases hlt : i.available < i.requested + i.inCart
  · omega
  · simp [addFixed, hlt]

/-! ## 业务连续性：已有购物车行时，重构前后逐字段一致 -/

theorem legacy_equals_fixed_when_row_exists (i : CartInput) (h : i.hasRow) :
    addLegacy i = addFixed i := by
  unfold addLegacy addFixed
  simp [h]

/-! ## 有效性（liveness）——防止"永远不加货"的退化实现蒙混过关 -/

theorem fixed_progress (i : CartInput) (hpos : 0 < i.requested)
    (hcap : i.requested + i.inCart ≤ i.available) :
    i.inCart < (addFixed i).newQty := by
  by_cases hlt : i.available < i.requested + i.inCart
  · have : False := by omega
    contradiction
  · simp [addFixed, hlt]
    omega

/-! ## 已定位的现网缺陷：无购物车行时老逻辑直接丢弃请求 -/

theorem legacy_drops_request_when_no_row (i : CartInput) (h : !i.hasRow) :
    (addLegacy i).newQty = i.inCart ∧ (addLegacy i).demand = 0 ∧ !(addLegacy i).changed := by
  simp [addLegacy, h]

theorem fixed_adds_when_no_row (i : CartInput) (_h : !i.hasRow)
    (hempty : i.inCart = 0) (hpos : 0 < i.requested) (hcap : i.requested ≤ i.available) :
    (addFixed i).newQty = i.requested ∧ i.inCart < (addFixed i).newQty := by
  have hltfalse : ¬ i.available < i.requested := by omega
  constructor
  · simp [addFixed, hempty, hltfalse]
  · simp [addFixed, hempty, hltfalse]
    omega

/-! ## Java int 上界的显式假设

Nat 建模忽略 Java int 溢出。下面把"总量不溢出"变成一条可检查的前提：
只要 requested + inCart 落在 Java int 范围内，模型结果也一定落在该范围内。
业务侧仍需用真实数据确认这个前提成立（见 specs/cart.md）。
-/

def javaIntMax : Nat := 2147483647

theorem fixed_within_java_int (i : CartInput)
    (h : i.requested + i.inCart ≤ javaIntMax) :
    (addFixed i).newQty ≤ javaIntMax := by
  unfold addFixed
  by_cases hlt : i.available < i.requested + i.inCart
  · simp [hlt]
    omega
  · simp [hlt]
    omega
