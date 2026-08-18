package studio;

import ir.IRNode;
import tokens.TokenSet;
import tokens.NodeType;

/**
 * StudioProperties: The 30% panel for editing selected node properties.
 * Reads and writes the same IR that the canvas renders.
 * Text mode - both modes read/write the same IR.
 */
class StudioProperties {
    public var canvas:StudioCanvas;
    public var visible:Bool;

    public function new(canvas:StudioCanvas) {
        this.canvas = canvas;
        this.visible = true;
    }

    /**
     * Get the currently selected node, or null.
     */
    public function getSelected():Null<IRNode> {
        if (canvas.ir == null || canvas.selectedId == null) return null;
        return canvas.findNode(canvas.ir, canvas.selectedId);
    }

    /**
     * Set a property on the selected node.
     */
    public function setProp(key:String, value:String):Void {
        var node = getSelected();
        if (node == null) return;
        canvas.undoStack.push(canvas.ir.clone());
        node.setProp(key, value);
    }

    /**
     * Get a property from the selected node.
     */
    public function getProp(key:String):Null<String> {
        var node = getSelected();
        if (node == null) return null;
        return node.getProp(key);
    }

    /**
     * Set the node type. Must be in the closed set.
     */
    public function setNodeType(typeStr:String):Bool {
        if (!TokenSet.isValidNodeType(typeStr)) return false;
        var node = getSelected();
        if (node == null) return false;
        canvas.undoStack.push(canvas.ir.clone());
        node.type = NodeType.createByName(typeStr);
        return true;
    }

    /**
     * Get all available node types for the dropdown.
     */
    public function availableTypes():Array<{value:String, label:String}> {
        var result = [];
        for (t in TokenSet.ALL_NODE_TYPES) {
            var s = (t:String);
            result.push({value: s, label: s.charAt(0).toUpperCase() + s.substr(1)});
        }
        return result;
    }

    /**
     * Rename the selected node.
     */
    public function rename(newId:String):Void {
        var node = getSelected();
        if (node == null || newId == null || newId.length == 0) return;
        // Check uniqueness
        if (canvas.findNode(canvas.ir, newId) != null) return;
        canvas.undoStack.push(canvas.ir.clone());
        node.id = newId;
        canvas.selectedId = newId;
    }

    /**
     * Get the IR tree as text for the text editor mode.
     */
    public function asText():String {
        if (canvas.ir == null) return "";
        return IRTextFormat.toText(canvas.ir);
    }

    /**
     * Parse text back into IR and load it.
     */
    public function fromText(text:String):Bool {
        var parsed = IRTextFormat.fromText(text);
        if (parsed == null) return false;
        canvas.loadIR(parsed);
        return true;
    }
}
