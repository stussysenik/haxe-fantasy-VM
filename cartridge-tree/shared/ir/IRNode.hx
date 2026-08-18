package ir;

import tokens.TokenSet;
import tokens.NodeType;

/**
 * IRNode: The single intermediate representation.
 * Every surface (generator, studio, marketplace) produces and consumes this.
 * Nothing is drawn that wasn't described in IR.
 *
 * 7 node kinds. Closed grammar. No runtime extension.
 */
class IRNode {
    public var type:NodeType;
    public var id:String;
    public var x:Int;
    public var y:Int;
    public var w:Int;
    public var h:Int;
    public var props:Map<String, String>;
    public var children:Array<IRNode>;
    public var opcode:Null<Int>;

    public function new(type:NodeType, id:String, ?opcode:Null<Int> = null) {
        this.type = type;
        this.id = id;
        this.x = 0;
        this.y = 0;
        this.w = 0;
        this.h = 0;
        this.props = new Map();
        this.children = [];
        this.opcode = opcode;
    }

    public function addChild(child:IRNode):Void {
        children.push(child);
    }

    public function setProp(key:String, value:String):Void {
        props.set(key, value);
    }

    public function getProp(key:String):Null<String> {
        return props.get(key);
    }

    /**
     * Depth-first traversal. The tree is the relationship.
     * Every node has a parent path, every node has descendants.
     */
    public function walk(fn:IRNode->Int->Void, depth:Int = 0):Void {
        fn(this, depth);
        for (c in children) {
            c.walk(fn, depth + 1);
        }
    }

    /**
     * Total node count in the subtree rooted here.
     * Used by studio for canvas size, marketplace for complexity badge.
     */
    public function count():Int {
        var n = 1;
        for (c in children) n += c.count();
        return n;
    }

    /**
     * Max depth of the tree. Used by VM stack allocation.
     */
    public function depth():Int {
        if (children.length == 0) return 0;
        var max = 0;
        for (c in children) {
            var d = c.depth();
            if (d > max) max = d;
        }
        return max + 1;
    }

    /**
     * Validation against the closed token set.
     * No node kind exists unless TokenSet says so.
     */
    public function validate():ValidationResult {
        if (!TokenSet.isValidNodeType(type)) {
            return Invalid('Unknown node type: $type');
        }
        if (opcode != null && !TokenSet.isValidOpcode(opcode)) {
            return Invalid('Unknown opcode: $opcode');
        }
        for (c in children) {
            var r = c.validate();
            switch r {
                case Invalid(msg): return Invalid('$id.$msg');
                case Valid:
            }
        }
        return Valid;
    }

    /**
     * Clone for undo/redo in studio.
     */
    public function clone():IRNode {
        var n = new IRNode(type, id, opcode);
        n.x = x; n.y = y; n.w = w; n.h = h;
        for (k in props.keys()) n.setProp(k, props.get(k));
        for (c in children) n.addChild(c.clone());
        return n;
    }
}

enum ValidationResult {
    Valid;
    Invalid(msg:String);
}
