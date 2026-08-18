package;

import ir.IRNode;
import layout.LayoutEngine;

/**
 * TestLayoutEngine: The moat. Integer snapping, bounds clamping, overlap detection.
 */
class TestLayoutEngine {
    public function new() {}

    public function run():Bool {
        var ok = true;

        // Snap to 8px grid
        ok &= assertEq(0, LayoutEngine.snap(0), "snap 0");
        ok &= assertEq(0, LayoutEngine.snap(3), "snap 3 -> 0");
        ok &= assertEq(8, LayoutEngine.snap(4), "snap 4 -> 8");
        ok &= assertEq(8, LayoutEngine.snap(8), "snap 8");
        ok &= assertEq(16, LayoutEngine.snap(12), "snap 12 -> 16");
        ok &= assertEq(16, LayoutEngine.snap(15), "snap 15 -> 16");
        ok &= assertEq(800, LayoutEngine.snap(800), "snap 800");

        // Clamp dimensions
        ok &= assertCond(LayoutEngine.clampDim(8, true), "min width ok");
        ok &= assertCond(LayoutEngine.clampDim(8, false), "min height ok");
        ok &= assertCond(!LayoutEngine.clampDim(4, true), "below min rejected");
        ok &= assertCond(!LayoutEngine.clampDim(0, true), "zero rejected");
        ok &= assertCond(LayoutEngine.clampDim(3840, true), "max width ok");
        ok &= assertCond(!LayoutEngine.clampDim(4000, true), "above max rejected");

        // Fix node
        var node = new IRNode(Container, "test");
        node.x = 5; node.y = 7; node.w = 3; node.h = 4000;
        var fixed = LayoutEngine.fixNode(node);
        ok &= assertEq(8, fixed.x, "fixed x snapped to 8");
        ok &= assertEq(8, fixed.y, "fixed y snapped to 8");
        ok &= assertEq(8, fixed.w, "fixed w clamped to min");
        ok &= assertEq(2160, fixed.h, "fixed h clamped to max");

        // Validate node - unsnapped coordinates
        var unsnapped = new IRNode(Label, "bad");
        unsnapped.x = 5; unsnapped.y = 10; unsnapped.w = 100; unsnapped.h = 100;
        var issues = LayoutEngine.validateNode(unsnapped);
        ok &= assertCond(issues.length >= 2, "unsnapped coords flagged");

        // Validate node - clean
        var clean = new IRNode(Label, "good");
        clean.x = 0; clean.y = 0; clean.w = 100; clean.h = 100;
        var noIssues = LayoutEngine.validateNode(clean);
        ok &= assertEq(0, noIssues.length, "clean node has no issues");

        // Overlap detection
        var a = new IRNode(Button, "a");
        a.x = 0; a.y = 0; a.w = 100; a.h = 100;

        var b = new IRNode(Button, "b");
        b.x = 50; b.y = 50; b.w = 100; b.h = 100;

        var c = new IRNode(Button, "c");
        c.x = 200; c.y = 200; c.w = 50; c.h = 50;

        var overlaps = LayoutEngine.findOverlaps([a, b, c]);
        ok &= assertEq(1, overlaps.length, "1 overlap found");
        ok &= assertCond(overlaps[0].a == "a" || overlaps[0].b == "a", "overlap involves a");

        // No overlaps
        var noOverlap1 = new IRNode(Button, "n1");
        noOverlap1.x = 0; noOverlap1.y = 0; noOverlap1.w = 50; noOverlap1.h = 50;
        var noOverlap2 = new IRNode(Button, "n2");
        noOverlap2.x = 100; noOverlap2.y = 100; noOverlap2.w = 50; noOverlap2.h = 50;
        ok &= assertEq(0, LayoutEngine.findOverlaps([noOverlap1, noOverlap2]).length, "no overlaps");

        // Auto-layout
        var container = new IRNode(Container, "container");
        container.x = 0; container.y = 0; container.w = 400; container.h = 300;

        for (i in 0...5) {
            var child = new IRNode(Button, 'btn$i');
            child.x = i * 10; // bad layout
            child.y = i * 10;
            child.w = 80;
            child.h = 32;
            container.addChild(child);
        }

        var laid = LayoutEngine.autoLayout(container);
        ok &= assertEq(5, laid.children.length, "auto-layout keeps all children");

        trace('TestLayoutEngine: ${ok ? "PASS" : "FAIL"}');
        return ok;
    }

    function assertEq(a:Dynamic, b:Dynamic, label:String):Bool {
        if (a != b) {
            trace('  FAIL $label: $a != $b');
            return false;
        }
        return true;
    }

    function assertCond(c:Bool, label:String):Bool {
        if (!c) {
            trace('  FAIL $label');
            return false;
        }
        return true;
    }

    private static var Container:tokens.NodeType = tokens.NodeType.Container;
    private static var Label:tokens.NodeType = tokens.NodeType.Label;
    private static var Button:tokens.NodeType = tokens.NodeType.Button;
    private static var Input:tokens.NodeType = tokens.NodeType.Input;
}
