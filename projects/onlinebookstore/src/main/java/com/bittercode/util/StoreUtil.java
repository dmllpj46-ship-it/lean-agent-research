package com.bittercode.util;

import java.io.PrintWriter;

import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpSession;

import com.bittercode.model.UserRole;

/*
 * Store UTil File To Store Commonly used methods
 */
public class StoreUtil {

    /**
     * Check if the User is logged in with the requested role
     */
    public static boolean isLoggedIn(UserRole role, HttpSession session) {

        return session.getAttribute(role.toString()) != null;
    }

    /**
     * Modify the active tab in the page menu bar
     */
    public static void setActiveTab(PrintWriter pw, String activeTab) {

        pw.println("<script>document.getElementById(activeTab).classList.remove(\"active\");activeTab=" + activeTab
                + "</script>");
        pw.println("<script>document.getElementById('" + activeTab + "').classList.add(\"active\");</script>");

    }

    /**
     * 把 selectedBookId 加入逗号分隔的 items 字符串。
     * 缺陷修复：用精确 token 匹配替代 String.contains 子串匹配，避免 book10 被误判为包含 book1。
     */
    private static boolean hasItemExact(String items, String selectedBookId) {
        if (items == null || items.length() == 0) return false;
        for (String id : items.split(",")) {
            if (id.equals(selectedBookId)) return true;
        }
        return false;
    }

    /** 缺陷修复：按逗号切分后精确删除 token，避免子串误伤其他商品 id。 */
    public static String removeItemFromItems(String items, String selectedBookId) {
        if (items == null) return "";
        java.util.List<String> kept = new java.util.ArrayList<>();
        for (String id : items.split(",")) {
            if (!id.equals(selectedBookId)) kept.add(id);
        }
        return String.join(",", kept);
    }

    public static String addItemToItems(String items, String selectedBookId) {
        if (items == null || items.length() == 0)
            return selectedBookId;
        if (!hasItemExact(items, selectedBookId))
            return items + "," + selectedBookId;
        return items;
    }

    /**
     * Add/Remove/Update Item in the cart using the session
     */
    public static void updateCartItems(HttpServletRequest req) {
        String selectedBookId = req.getParameter("selectedBookId");
        HttpSession session = req.getSession();
        if (selectedBookId != null) { // add item to the cart

            // Items will contain comma separated bookIds that needs to be added in the cart
            String items = (String) session.getAttribute("items");
            if (req.getParameter("addToCart") != null) { // add to cart
                items = addItemToItems(items, selectedBookId);

                // set the items in the session to be used later
                session.setAttribute("items", items);

                /*
                 * Quantity of each item in the cart will be stored in the session as:
                 * Prefixed with qty_ following its bookId
                 * For example 2 no. of book with id 'myBook' in the cart will be
                 * added to the session as qty_myBook=2
                 */
                int itemQty = 0;
                if (session.getAttribute("qty_" + selectedBookId) != null)
                    itemQty = (int) session.getAttribute("qty_" + selectedBookId);
                itemQty += 1;
                session.setAttribute("qty_" + selectedBookId, itemQty);
            } else { // remove from the cart
                int itemQty = 0;
                if (session.getAttribute("qty_" + selectedBookId) != null)
                    itemQty = (int) session.getAttribute("qty_" + selectedBookId);
                if (itemQty > 1) {
                    itemQty--;
                    session.setAttribute("qty_" + selectedBookId, itemQty);
                } else {
                    session.removeAttribute("qty_" + selectedBookId);
                    items = removeItemFromItems(items, selectedBookId);
                    session.setAttribute("items", items);
                }
            }
        }

    }
}
