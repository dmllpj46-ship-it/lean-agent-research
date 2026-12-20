import storeutil

/-! 由已验证模型生成基准输出；用例顺序必须与 Java 侧嵌套循环一致。 -/

def itemSets : List (Option String) :=
  [ none, some "", some "book1", some "book1,book2"
  , some "book10", some "book1,book10", some "book2,book1" ]

def ids : List String := ["book1", "book2", "book10"]

def showItems : Option String → String
| none => "<null>"
| some s => s

def cases : List (Option String × String) :=
  itemSets.flatMap (fun it => ids.map (fun id => (it, id)))

def main : IO Unit := do
  for (c, idx) in cases.zipIdx do
    IO.println s!"A|{idx}|{showItems c.1}|{c.2}|{addItemFixed c.1 c.2}"
  for (c, idx) in cases.zipIdx do
    IO.println s!"R|{idx}|{showItems c.1}|{c.2}|{removeItemFixed c.1 c.2}"