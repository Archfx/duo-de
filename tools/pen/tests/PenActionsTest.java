package com.duode.pen;

public final class PenActionsTest {
    public static void main(String[] args) {
        check("menu".equals(PenActions.defaultGesture("single")));
        check("screenshot".equals(PenActions.defaultGesture("double")));
        check("off".equals(PenActions.defaultGesture("hold")));
        check("off".equals(PenActions.defaultGesture("unknown")));
        String[] expected = {"off", "off", "screenshot", "outlook"};
        for (int i = 0; i < 4; i++) {
            check(expected[i].equals(PenActions.defaultSlot(i)));
            check(PenActions.valid(PenActions.defaultSlot(i), false));
        }
        check(PenActions.valid("menu", true));
        check(!PenActions.valid("menu", false));
        check(PenActions.valid("app:com.example/.MainActivity", false));
        for (String invalid : new String[]{null, "", "unknown", "note", "onenote", "app:", "app:/x", "app:x/", "app:x y/z"})
            check(!PenActions.valid(invalid, true));
        for (int index : new int[]{-1, 4}) {
            boolean threw = false;
            try { PenActions.defaultSlot(index); } catch (IllegalArgumentException e) { threw = true; }
            check(threw);
        }
        System.out.println("Pen action tests passed");
    }
    static void check(boolean value) { if (!value) throw new AssertionError(); }
}
