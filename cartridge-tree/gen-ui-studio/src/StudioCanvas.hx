package studio;

import ir.IRNode;
import ir.IRCodec;
import layout.LayoutEngine;

/**
 * StudioCanvas: The 60% area where visual manipulation happens.
 * Drag, drop, resize. Every manipulation produces typed IR.
 *
 * The canvas never holds visual state that isn't in IR.
 * Position, size, type, props - all in IR. Canvas just renders it.
 */
class StudioCanvas {
    public var ir:Null<IRNode>;
    public var selectedId:Null<String>;
    public var undoStack:Array<IRNode>;
    public var redoStack:Array<IRNode>;
    public var width:Int;
    public var height:Int;

    public static final MAX_UNDO = 50;

    public function new(width:Int = 1920, height:Int = 1080) {
        this.ir = null;
        this.selectedId = null;
        this.undoStack = [];
        this.redoStack = [];
        this.width = width;
        this.height = height;
    }

    /**
     * Load IR into the canvas. The canvas renders exactly what IR describes.
     */
    public function loadIR(newIR:IRNode):Void {
        pushUndo();
        this.ir = newIR;
        this.selectedId = null;
        this.redoStack = [];
    }

    /**
     * Select a node by ID. Used by click/drag operations.
     */
    public function select(id:String):Void {
        if (ir != null && findNode(ir, id) != null) {
            selectedId = id;
        }
    }

    public function deselect():Void {
        selectedId = null;
    }

    /**
     * Move the selected node by dx, dy. Snaps to grid.
     */
    public function moveSelected(dx:Int, dy:Int):Void {
        if (ir == null || selectedId == null) return;
        var node = findNode(ir, selectedId);
        if (node == null) return;

        pushUndo();
        node.x = LayoutEngine.snap(node.x + dx);
        node.y = LayoutEngine.snap(node.y + dy);
    }

    /**
     * Resize the selected node by dw, dh. Snaps to grid, clamps to bounds.
     */
    public function resizeSelected(dw:Int, dh:Int):Void {
        if (ir == null || selectedId == null) return;
        var node = findNode(ir, selectedId);
        if (node == null) return;

        pushUndo();
        node.w = LayoutEngine.snap(node.w + dw);
        node.h = LayoutEngine.snap(node.h + dh);

        // Clamp
        if (node.w < LayoutEngine.MIN_W) node.w = LayoutEngine.MIN_W;
        if (node.h < LayoutEngine.MIN_H) node.h = LayoutEngine.MIN_H;
        if (node.w > LayoutEngine.MAX_W) node.w = LayoutEngine.MAX_W;
        if (node.h > LayoutEngine.MAX_H) node.h = LayoutEngine.MAX_H;
    }

    /**
     * Add a child node to the selected container.
     */
    public function addChild(type:tokens.NodeType, id:String):Void {
        if (ir == null || selectedId == null) return;
        var parent = findNode(ir, selectedId);
        if (parent == null) return;

        pushUndo();
        var child = new IRNode(type, id);
        child.x = LayoutEngine.SNAP;
        child.y = LayoutEngine.SNAP;
        child.w = 64;
        child.h = 32;
        parent.addChild(child);
    }

    /**
     * Delete the selected node (and its subtree).
     */
    public function deleteSelected():Void {
        if (ir == null || selectedId == null) return;
        if (ir.id == selectedId) {
            pushUndo();
            ir = null;
            selectedId = null;
            return;
        }
        pushUndo();
        removeNode(ir, selectedId);
        selectedId = null;
    }

    /**
     * Auto-arrange all children of the selected container.
     */
    public function autoArrange():Void {
        if (ir == null || selectedId == null) return;
        var node = findNode(ir, selectedId);
        if (node == null) return;
        pushUndo();
        var rearranged = LayoutEngine.autoLayout(node);
        node.children = rearranged.children;
    }

    /**
     * Validate the current IR for layout issues.
     */
    public function validateLayout():Array<String> {
        if (ir == null) return [];
        var issues = [];
        ir.walk(function(node, depth) {
            for (issue in LayoutEngine.validateNode(node)) {
                issues.push(issue);
            }
        });
        // Check overlaps at each parent level
        if (ir.children.length > 0) {
            for (overlap in LayoutEngine.findOverlaps(ir.children)) {
                issues.push('Overlap: ${overlap.a} <-> ${overlap.b}');
            }
        }
        return issues;
    }

    /**
     * Auto-fix all layout issues.
     */
    public function autoFix():Void {
        if (ir == null) return;
        pushUndo();
        ir = LayoutEngine.fixNode(ir);
    }

    /**
     * Undo last operation.
     */
    public function undo():Void {
        if (undoStack.length == 0) return;
        redoStack.push(ir != null ? ir.clone() : null);
        ir = undoStack.pop();
    }

    /**
     * Redo last undone operation.
     */
    public function redo():Void {
        if (redoStack.length == 0) return;
        undoStack.push(ir != null ? ir.clone() : null);
        ir = redoStack.pop();
    }

    /**
     * Export IR as encoded string.
     */
    public function exportIR():String {
        if (ir == null) return "";
        return IRCodec.encode(ir);
    }

    /**
     * Import IR from encoded string.
     */
    public function importIR(encoded:String):Bool {
        var decoded = IRCodec.decode(encoded);
        if (decoded == null) return false;
        loadIR(decoded);
        return true;
    }

    /**
     * Find a node by ID in the tree.
     */
    public function findNode(root:IRNode, id:String):Null<IRNode> {
        if (root.id == id) return root;
        for (c in root.children) {
            var found = findNode(c, id);
            if (found != null) return found;
        }
        return null;
    }

    private function removeNode(root:IRNode, id:String):Bool {
        for (i in 0...root.children.length) {
            if (root.children[i].id == id) {
                root.children.splice(i, 1);
                return true;
            }
            if (removeNode(root.children[i], id)) return true;
        }
        return false;
    }

    // Public for properties panel and tests
    public function pushUndoPublic():Void {
        pushUndo();
    }

    private function pushUndo():Void {
        if (ir != null) {
            undoStack.push(ir.clone());
            if (undoStack.length > MAX_UNDO) undoStack.shift();
        }
    }
}
