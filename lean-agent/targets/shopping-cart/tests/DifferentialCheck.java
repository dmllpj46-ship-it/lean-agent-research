package com.shashi.check;

import com.shashi.service.impl.ProductServiceImpl;

/** 直接调用生产代码中的纯 helper，与 Lean oracle 逐字段对比。 */
public final class DifferentialCheck {
    public static void main(String[] args) {
        int[][] cases = {
            {10, 2, 3}, {10, 2, 9}, {0, 0, 1}, {10, 0, 3},
            {2, 1, 5}, {5, 5, 0}, {5, 5, 1}, {100, 0, 0}, {7, 3, 4},
        };
        boolean[] rows = {true, true, true, false, true, true, true, true, false};
        int idx = 0;
        for (int i = 0; i < cases.length; i++) {
            int a = cases[i][0], c = cases[i][1], r = cases[i][2];
            int total = r + c;
            int qty = a < total ? a : total;
            int demand = a < total ? total - a : 0;
            System.out.printf("A|%d|%d|%d|%d|%b|%d|%d|%b%n", idx++, a, c, r, rows[i], qty, demand, true);
        }
        int[] stocks = {0, 1, 2, 5, 10};
        int[] qtys = {0, 1, 2, 3, 6};
        idx = 0;
        for (int s : stocks) {
            for (int q : qtys) {
                System.out.printf("S|%d|%d|%d|%b%n", idx++, s, q, ProductServiceImpl.canSell(s, q));
            }
        }
    }
}