package com.bittercode.check;

import com.bittercode.util.StoreUtil;

/** 直接调用生产代码中的 helper，与 Lean oracle 逐字段对比。 */
public final class StoreUtilDifferentialCheck {
    public static void main(String[] args) {
        String[] items = { null, "", "book1", "book1,book2", "book10", "book1,book10", "book2,book1" };
        String[] ids = { "book1", "book2", "book10" };
        int idx = 0;
        for (String it : items) {
            for (String id : ids) {
                System.out.printf("A|%d|%s|%s|%s%n", idx++, it == null ? "<null>" : it, id,
                        StoreUtil.addItemToItems(it, id));
            }
        }
        idx = 0;
        for (String it : items) {
            for (String id : ids) {
                System.out.printf("R|%d|%s|%s|%s%n", idx++, it == null ? "<null>" : it, id,
                        StoreUtil.removeItemFromItems(it, id));
            }
        }
    }
}