# 规格：shopping-cart 并发预留风险

## 目标

建模 `CartServiceImpl.addProductToCart` 的 check-then-set 模式在并发下的行为。

## 已批准的修复（2026-12-20）

两个用户同时读取同一个商品库存快照，各自判断"还有货"，于是都把最后一件写入自己的购物车，
造成跨用户超卖。修复落地为：**SQL 原子守卫扣减**（`pquantity >= ?`）+ **先扣库存再写订单**。模型与定理：

- `racy_oversell`：库存 1、两人各请求 1，预留总量为 2
- `atomic_no_oversell`：原子顺序预留恒满足总量 ≤ 库存
- `racy_eq_atomic_when_enough`：库存充足时两版本一致（变更范围可控）
- `guardedSell_succeeds` / `guardedSell_rejects` / `guardedSell_never_negative`：守卫扣减仅在库存足够时成功，结果永不为负

## 建模边界

- 只抽象"读库存 → 写预留"两步，不建模数据库事务/锁。
- Java 修复已落地：`ProductServiceImpl.sellNProduct` 加 SQL 守卫并使 `canSell` 成为可测纯函数；`paymentSuccess` 把扣减提前到写订单之前。
- 残留限制：多商品订单不是单个数据库事务；跨 JVM 部署时 JVM 锁无效，但 SQL 守卫仍有效。

## 来源

源码 `addProductToCart` 的 `availableQty < prodQty` 分支 + 业务常识（库存不可跨用户超卖）。