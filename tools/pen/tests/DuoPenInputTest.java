package com.android.server.policy;

public final class DuoPenInputTest {
    public static void main(String[] args) {
        check("single", "surfaceduo2", 0x045e, "Surface Slim Pen 2", true, 190);
        check("double", "surfaceduo2", 0x045e, "Surface Slim Pen 2", true, 189);
        check("hold", "surfaceduo2", 0x045e, "SURFACE PEN", true, 188);
        // Same key on a keyboard or another vendor must remain available to the focused app.
        check(null, "surfaceduo2", 0x045e, "Microsoft Keyboard", true, 190);
        check(null, "surfaceduo2", 0x1234, "Surface Pen", true, 190);
        check(null, "surfaceduo", 0x045e, "Surface Pen", true, 190);
        check(null, "other", 0x045e, "Surface Pen", true, 190);
        check(null, "surfaceduo2", 0x045e, "Surface Pen", false, 190);
        check(null, "surfaceduo2", 0x045e, null, true, 190);
        // Barrel buttons, eraser contact, modifier keys and ordinary writing aren't tail gestures.
        for (int code : new int[]{0, 1, 125, 187, 191, 320, 321, 331, 332})
            check(null, "surfaceduo2", 0x045e, "Surface Pen", true, code);
        if (!DuoPenInput.isTailModifier(125) || !DuoPenInput.isTailModifier(126)
                || DuoPenInput.isTailModifier(190)) throw new AssertionError("Pen modifier handling");
        System.out.println("Pen input tests passed");
    }
    static void check(String expected, String hardware, int vendor, String name, boolean external, int code) {
        String result = DuoPenInput.gesture(hardware, vendor, name, external, code);
        if (!java.util.Objects.equals(expected, result)) throw new AssertionError("Unexpected gesture: " + result);
    }
}
