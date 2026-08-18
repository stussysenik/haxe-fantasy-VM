package ir;

import tokens.NodeType;
import tokens.Opcode;

/**
 * IRCodec: serialize/deserialize IR to/from a portable format.
 * The wire format is the tree, flat.
 * Cartridges are IR trees. Players are IR consumers.
 */
class IRCodec {
    /**
     * Encode an IR tree to a dense array of strings.
     * Each line: TYPE|ID|OPCODE|X|Y|W|H|PROP_COUNT|KEY=VAL|...|CHILD_COUNT|CHILD_ID|...
     * Boring. Proven. No ambiguity.
     */
    public static function encode(node:IRNode):String {
        var parts = [];
        parts.push((node.type:String));
        parts.push(node.id);
        parts.push(node.opcode != null ? Std.string(node.opcode) : "");
        parts.push(Std.string(node.x));
        parts.push(Std.string(node.y));
        parts.push(Std.string(node.w));
        parts.push(Std.string(node.h));
        parts.push(Std.string(node.props.length));
        for (k in node.props.keys()) {
            parts.push('$k=${node.props.get(k)}');
        }
        parts.push(Std.string(node.children.length));
        var line = parts.join("|");
        var lines = [line];
        for (c in node.children) {
            lines.push(encode(c));
        }
        return lines.join("\n");
    }

    /**
     * Decode from the encoded string back to IR tree.
     * Returns null on malformed input - never throws.
     */
    public static function decode(input:String):Null<IRNode> {
        var lines = input.split("\n");
        var idx = {i: 0};
        return parseNode(lines, idx);
    }

    private static function parseNode(lines:Array<String>, idx:{i:Int}):Null<IRNode> {
        if (idx.i >= lines.length) return null;
        var line = lines[idx.i];
        idx.i++;
        var parts = line.split("|");
        if (parts.length < 8) return null;

        var typeStr = parts[0];
        var id = parts[1];
        var opcodeStr = parts[2];
        var x = Std.parseInt(parts[3]);
        var y = Std.parseInt(parts[4]);
        var w = Std.parseInt(parts[5]);
        var h = Std.parseInt(parts[6]);
        var propCount = Std.parseInt(parts[7]);

        if (x == null || y == null || w == null || h == null || propCount == null) return null;

        // Find the node type in the closed set
        var type:NodeType = null;
        for (t in tokens.TokenSet.ALL_NODE_TYPES) {
            if ((t:String) == typeStr) {
                type = t;
                break;
            }
        }
        if (type == null) return null;

        var opcode:Null<Int> = null;
        if (opcodeStr != "") {
            var op = Std.parseInt(opcodeStr);
            if (op != null && tokens.TokenSet.isValidOpcode(op)) opcode = op;
            else return null;
        }

        var node = new IRNode(type, id, opcode);
        node.x = x; node.y = y; node.w = w; node.h = h;

        var pos = 8;
        for (p in 0...propCount) {
            if (pos >= parts.length) return null;
            var kv = parts[pos].split("=");
            if (kv.length >= 2) node.setProp(kv[0], kv[1]);
            pos++;
        }

        if (pos >= parts.length) return null;
        var childCount = Std.parseInt(parts[pos]);
        if (childCount == null) return null;
        pos++;

        for (c in 0...childCount) {
            var child = parseNode(lines, idx);
            if (child == null) return null;
            node.addChild(child);
        }

        return node;
    }
}
