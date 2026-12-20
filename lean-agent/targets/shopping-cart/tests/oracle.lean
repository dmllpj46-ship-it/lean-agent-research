import cart

/-! 用已验证的 addFixed 模型生成差分测试基准输出。 -/

def cases : List CartInput :=
  [ { available := 10, inCart := 2, requested := 3, hasRow := true }
  , { available := 10, inCart := 2, requested := 9, hasRow := true }
  , { available := 0,  inCart := 0, requested := 1, hasRow := true }
  , { available := 10, inCart := 0, requested := 3, hasRow := false }
  , { available := 2,  inCart := 1, requested := 5, hasRow := true }
  , { available := 5,  inCart := 5, requested := 0, hasRow := true }
  , { available := 5,  inCart := 5, requested := 1, hasRow := true }
  , { available := 100,inCart := 0, requested := 0, hasRow := true }
  , { available := 7,  inCart := 3, requested := 4, hasRow := false }
  ]

def stocks : List Nat := [0, 1, 2, 5, 10]
def qtys : List Nat := [0, 1, 2, 3, 6]
def sellCases : List (Nat × Nat) := stocks.flatMap (fun s => qtys.map (fun q => (s, q)))

def main : IO Unit := do
  for (i, idx) in cases.zipIdx do
    let r := addFixed i
    IO.println s!"A|{idx}|{i.available}|{i.inCart}|{i.requested}|{i.hasRow}|{r.newQty}|{r.demand}|{r.changed}"
  for (c, idx) in sellCases.zipIdx do
    IO.println s!"S|{idx}|{c.1}|{c.2}|{decide (c.2 ≤ c.1)}"