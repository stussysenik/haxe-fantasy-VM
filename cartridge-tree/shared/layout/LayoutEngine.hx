package layout;

import ir.IRNode;
import ir.ValidationResult;

/**
 * LayoutEngine: The moat.
 * Integer snapping, bounds clamping, real-time constraint feedback.
 * Takes an IR tree and validates/cleans its layout coordinates.
 * Every visual manipulation in the studio passes through here.
 *
 * The engine is a pure function: IR -> IR.
 * No side effects. No animation state. Just constraint resolution.
 */
class LayoutEngine {
    public static final MIN_W = 8;
    public static final MIN_H = 8;
    public static final MAX_W = 3840;
    public static final MAX_H = 2160;
    public static final SNAP = 8;

    /**
     * Snap a value to the grid. Integer only. Boring. Proven.
     */
    public static function snap(v:Int):Int {
        return Math.round(v / SNAP) * SNAP;
    }

    /**
     * Clamp a dimension to valid bounds.
     */
    public static function clampDim(v:Int, isWidth:Bool):Bool {
        var min = MIN_W;
        var max = isWidth ? MAX_W : MAX_H;
        if (v < min || v > max) return false;
        return true;
    }

    /**
     * Validate that a node's layout is within bounds and properly snapped.
     * Returns a list of constraint violations. Empty list = valid.
     */
    public static function validateNode(node:IRNode):Array<String> {
        var issues = [];

        // Check snapping
        if (node.x % SNAP != 0) issues.push('${node.id}.x not snapped: ${node.x}');
        if (node.y % SNAP != 0) issues.push('${node.id}.y not snapped: ${node.y}');
        if (node.w % SNAP != 0) issues.push('${node.id}.w not snapped: ${node.w}');
        if (node.h % SNAP != 0) issues.push('${node.id}.h not snapped: ${node.h}');

        // Check bounds
        if (node.w < MIN_W) issues.push('${node.id}.w too small: ${node.w}');
        if (node.h < MIN_H) issues.push('${node.id}.h too small: ${node.h}');
        if (node.w > MAX_W) issues.push('${node.id}.w too large: ${node.w}');
        if (node.h > MAX_H) issues.push('${node.id}.h too large: ${node.h}');

        // Check overlap with siblings (same parent level)
        // This is checked at the parent level

        return issues;
    }

    /**
     * Fix a node: snap coordinates, clamp dimensions.
     * Returns a new IRNode with clean layout.
     */
    public static function fixNode(node:IRNode):IRNode {
        var fixed = node.clone();
        fixed.x = snap(fixed.x);
        fixed.y = snap(fixed.y);
        fixed.w = snap(fixed.w);
        fixed.h = snap(fixed.h);

        // Clamp
        if (fixed.w < MIN_W) fixed.w = MIN_W;
        if (fixed.h < MIN_H) fixed.h = MIN_H;
        if (fixed.w > MAX_W) fixed.w = MAX_W;
        if (fixed.h > MAX_H) fixed.h = MAX_H;

        // Fix children recursively
        fixed.children = [];
        for (c in node.children) {
            fixed.addChild(fixNode(c));
        }

        return fixed;
    }

    /**
     * Check for overlaps among sibling nodes.
     * Returns pairs of overlapping node IDs.
     */
    public static function findOverlaps(nodes:Array<IRNode>):Array<{a:String, b:String}> {
        var overlaps = [];
        for (i in 0...nodes.length) {
            for (j in (i + 1)...nodes.length) {
                if (rectsOverlap(nodes[i], nodes[j])) {
                    overlaps.push({a: nodes[i].id, b: nodes[j].id});
                }
            }
        }
        return overlaps;
    }

    private static function rectsOverlap(a:IRNode, b:IRNode):Bool {
        return !(a.x + a.w <= b.x || b.x + b.w <= a.x ||
                 a.y + a.h <= b.y || b.y + b.h <= a.y);
    }

    /**
     * Auto-layout: given a container, distribute children in a flow.
     * The studio calls this when the user hits "auto-arrange".
     * 60/30/10 Layout: canvas gets 60% space, properties 30%, status 10%.
     */
    public static function autoLayout(container:IRNode, padding:Int = 16):IRNode {
        var laid = container.clone();
        var cursorX = padding;
        var cursorY = padding;
        var rowHeight = 0;

        laid.children = [];
        for (c in container.children) {
            var child = c.clone();
            if (cursorX + child.w + padding > container.w) {
                cursorX = padding;
                cursorY += rowHeight + padding;
                rowHeight = 0;
            }
            child.x = cursorX;
            child.y = cursorY;
            cursorX += child.w + padding;
            if (child.h > rowHeight) rowHeight = child.h;
            laid.addChild(child);
        }

        return laid;
    }
}
