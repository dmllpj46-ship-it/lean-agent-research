import Std

/-!
# onlinebookstore / StoreUtil 参考模型

被测逻辑：`StoreUtil.updateCartItems` 中"把 selectedBookId 加入逗号分隔的 items 字符串"这一段。
建模假设：
- 只建模 items 字符串与 selectedBookId，忽略 HttpSession / PrintWriter 副作用。
- 保持现状语义（包括 `String.contains` 的子串匹配缺陷），本轮做行为保持重构。
- 字符串按 Unicode 字符计数；业务 id 为 ASCII。
-/

/-- 现状内联逻辑：null/空 → 直接设为 id；已 contains → 不变；否则追加 -/
def addItem (items : Option String) (id : String) : String :=
  match items with
  | none => id
  | some s =>
    if s.length == 0 then id
    else if s.contains id then s
    else s ++ "," ++ id

/-! ## 安全性质 -/

theorem addItem_none (id : String) : addItem none id = id := by
  simp [addItem]

theorem addItem_empty (id : String) : addItem (some "") id = id := by
  simp [addItem]

theorem addItem_keeps_when_contains (s id : String) (hs : s ≠ "") (h : s.contains id) :
    addItem (some s) id = s := by
  simp [addItem, hs, h]

/-! ## 有效性：真正新增时字符串变长 -/

theorem addItem_grows (s id : String) (hs : s ≠ "") (hnid : 0 < id.length)
    (h : ¬ s.contains id) :
    s.length < (addItem (some s) id).length := by
  have hcomma : ",".length = 1 := by native_decide
  simp [addItem, hs, h]
  rw [hcomma]
  omega

/-! ## 已知缺陷：contains 是子串匹配，book10 会被误判为包含 book1 -/

theorem substring_false_positive : ("book10".contains "book1") = true := by
  native_decide

theorem addItem_substring_defect : addItem (some "book10") "book1" = "book10" := by
  native_decide

/-! ## 行为保持重构：内联逻辑与抽取出的 helper 语义相同（模型层） -/

def addItemHelper (items : Option String) (id : String) : String := addItem items id

theorem helper_matches_inline (items : Option String) (id : String) :
    addItemHelper items id = addItem items id := by
  rfl

/-! ## 缺陷修复：精确 token 匹配（用户已批准行为变更，2026-12-20） -/

/-- 按逗号切分后做精确相等判断，不再用子串匹配 -/
def hasItemExact (s id : String) : Bool := (s.splitOn ",").contains id

def addItemFixed (items : Option String) (id : String) : String :=
  match items with
  | none => id
  | some s =>
    if s.length == 0 then id
    else if hasItemExact s id then s
    else s ++ "," ++ id

theorem hasItemExact_substring_false : hasItemExact "book10" "book1" = false := by
  native_decide

theorem hasItemExact_exact_true : hasItemExact "book1,book10" "book1" = true := by
  native_decide

theorem addItemFixed_fixes_defect : addItemFixed (some "book10") "book1" = "book10,book1" := by
  native_decide

theorem addItemFixed_keeps_exact : addItemFixed (some "book1,book10") "book1" = "book1,book10" := by
  native_decide

theorem addItemFixed_grows (s id : String) (hs : s ≠ "") (hnid : 0 < id.length)
    (h : ¬ hasItemExact s id = true) :
    s.length < (addItemFixed (some s) id).length := by
  have hcomma : ",".length = 1 := by native_decide
  simp [addItemFixed, hs, h]
  rw [hcomma]
  omega

/-! 若两种成员判断一致，修复前后行为完全相同（定量刻画变更范围） -/

theorem addItemFixed_eq_addItem_of_same_membership (s id : String)
    (h : s.contains id = hasItemExact s id) :
    addItemFixed (some s) id = addItem (some s) id := by
  unfold addItemFixed addItem
  simp [h]


/-! ## 删除分支（行为保持抽取，2026-12-20） -/

def removeItem (items : Option String) (id : String) : String :=
  match items with
  | none => ""
  | some s => ((s.replace (id ++ ",") "").replace ("," ++ id) "").replace id ""

theorem removeItem_first : removeItem (some "book1,book2") "book1" = "book2" := by
  native_decide

theorem removeItem_last : removeItem (some "book1,book2") "book2" = "book1" := by
  native_decide

/-! 已知风险（未修复，需人工批准）：删除共享子串的 id 会误伤另一个 id -/

theorem removeItem_substring_defect : removeItem (some "book1,book10") "book1" = "0" := by
  native_decide


/-! ## 删除分支缺陷修复（用户已批准 2026-12-20） -/

/-- 按逗号切分后精确删除 token，再拼回 -/
def removeItemFixed (items : Option String) (id : String) : String :=
  match items with
  | none => ""
  | some s => ",".intercalate ((s.splitOn ",").filter (fun t => t != id))

theorem removeItemFixed_keeps_other : removeItemFixed (some "book1,book10") "book1" = "book10" := by
  native_decide

theorem removeItemFixed_removes_only : removeItemFixed (some "book1,book2,book3") "book2" = "book1,book3" := by
  native_decide

theorem removeItemFixed_no_change_when_absent : removeItemFixed (some "book1,book2") "book9" = "book1,book2" := by
  native_decide
