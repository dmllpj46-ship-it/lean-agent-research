import Std

/-!
# IDUtil 参考模型

源码 `IDUtil.generateId()` / `generateTransId()` 使用 `SimpleDateFormat("yyyyMMddhhmmss")`，
其中 `hh` 是 1–12 小时制（`HH` 才是 0–23）。因此上午 1 点与下午 1 点生成相同时间戳前缀，
导致主键碰撞。本模型只抽取"小时 token"这一维度，证明碰撞存在以及修复后的单射性。
-/

structure Timestamp where
  year   : Nat
  month  : Nat
  day    : Nat
  hour24 : Nat   -- 0..23
  minute : Nat
  second : Nat
  deriving DecidableEq

structure IdKey where
  y  : Nat
  mo : Nat
  d  : Nat
  h  : Nat
  mi : Nat
  s  : Nat
  deriving DecidableEq

/-- 源码现状：hh = 12 小时制 -/
def hourToken12 (hour24 : Nat) : Nat :=
  let h := hour24 % 12
  if h = 0 then 12 else h

/-- 修复后：HH = 24 小时制 -/
def hourToken24 (hour24 : Nat) : Nat := hour24

def toKey12 (t : Timestamp) : IdKey :=
  { y := t.year, mo := t.month, d := t.day
    h := hourToken12 t.hour24, mi := t.minute, s := t.second }

def toKey24 (t : Timestamp) : IdKey :=
  { y := t.year, mo := t.month, d := t.day
    h := hourToken24 t.hour24, mi := t.minute, s := t.second }

/-! ## 现状缺陷确实存在：不同时刻生成相同 ID -/

theorem id_collision_12 :
    ∃ t1 t2 : Timestamp, t1 ≠ t2 ∧ toKey12 t1 = toKey12 t2 := by
  let t1 : Timestamp := { year := 2026, month := 12, day := 20, hour24 := 1, minute := 5, second := 9 }
  let t2 : Timestamp := { year := 2026, month := 12, day := 20, hour24 := 13, minute := 5, second := 9 }
  refine ⟨t1, t2, ?_, ?_⟩
  · decide
  · simp [toKey12, hourToken12, t1, t2]

/-! ## 修复后：有效时间域上单射，不再碰撞 -/

theorem key24_injective (t1 t2 : Timestamp)
    (h1 : t1.hour24 < 24) (h2 : t2.hour24 < 24)
    (heq : toKey24 t1 = toKey24 t2) : t1 = t2 := by
  cases t1
  cases t2
  simp [toKey24, hourToken24] at heq ⊢
  omega