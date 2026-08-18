package studio;

import ir.IRNode;
import tokens.NodeType;
import tokens.TokenSet;

/**
 * IRTextFormat: The text-mode representation of IR.
 * Visual + text sync: both modes read/write the same IR.
 * The text format is lossless and unambiguous.
 *
 * Format:
 *   type id { x y w h } [props]  children...
 *   end
 *
 * Example:
 *   container root { 0 0 800 600 } [title=My App]
 *     label title { 16 16 200 40 } [text=Hello]
 *     button btn1 { 16 64 128 32 } [label=Click]
 *   end
 */
class IRTextFormat {
    public static function toText(node:IRNode, indent:Int = 0):String {
        var sb = new StringBuf();
        var pad = StringTools.rpad("", "  ", indent);

        sb.add(pad);
        sb.add((node.type:String));
        sb.add(' ${node.id} { ${node.x} ${node.y} ${node.w} ${node.h} }');

        if (node.opcode != null) {
            sb.add(' OP_${node.opcode}');
        }

        if (node.props.length > 0) {
            sb.add(" [");
            var first = true;
            for (k in node.props.keys()) {
                if (!first) sb.add(",");
                sb.add('${k}=${node.props.get(k)}');
                first = false;
            }
            sb.add("]");
        }

        if (node.children.length > 0) {
            sb.add("\n");
            for (c in node.children) {
                sb.add(toText(c, indent + 1));
            }
            sb.add(pad);
            sb.add("end\n");
        } else {
            sb.add("\n");
        }

        return sb.toString();
    }

    public static function fromText(text:String):Null<IRNode> {
        var tokens = tokenize(text);
        var pos = {i: 0};
        return parseNode(tokens, pos);
    }

    private static function tokenize(text:String):Array<String> {
        var tokens = [];
        var i = 0;
        var len = text.length;
        while (i < len) {
            var c = text.charAt(i);
            if (c == " " || c == "\t" || c == "\n" || c == "\r") {
                i++;
                continue;
            }
            if (c == "{") { tokens.push("{"); i++; continue; }
            if (c == "}") { tokens.push("}"); i++; continue; }
            if (c == "[") {
                var j = text.indexOf("]", i);
                if (j == -1) return [];
                tokens.push(text.substring(i, j + 1));
                i = j + 1;
                continue;
            }
            if (c == "#") {
                var nl = text.indexOf("\n", i);
                if (nl == -1) break;
                i = nl + 1;
                continue;
            }
            var j = i;
            while (j < len) {
                var ch = text.charAt(j);
                if (ch == " " || ch == "\t" || ch == "\n" || ch == "\r" || ch == "{" || ch == "}") break;
                j++;
            }
            tokens.push(text.substring(i, j));
            i = j;
        }
        return tokens;
    }

    private static function parseNode(tokens:Array<String>, pos:{i:Int}):Null<IRNode> {
        if (pos.i >= tokens.length) return null;

        var typeStr = tokens[pos.i]; pos.i++;
        if (!TokenSet.isValidNodeType(typeStr)) return null;

        if (pos.i >= tokens.length) return null;
        var id = tokens[pos.i]; pos.i++;

        if (pos.i >= tokens.length || tokens[pos.i] != "{") return null;
        pos.i++;

        if (pos.i + 3 >= tokens.length) return null;
        var x = Std.parseInt(tokens[pos.i]); pos.i++;
        var y = Std.parseInt(tokens[pos.i]); pos.i++;
        var w = Std.parseInt(tokens[pos.i]); pos.i++;
        var h = Std.parseInt(tokens[pos.i]); pos.i++;

        if (pos.i >= tokens.length || tokens[pos.i] != "}") return null;
        pos.i++;

        var node = new IRNode(NodeType.createByName(typeStr), id);
        node.x = x; node.y = y; node.w = w; node.h = h;

        if (pos.i < tokens.length && StringTools.startsWith(tokens[pos.i], "OP_")) {
            var opStr = tokens[pos.i];
            var op = Std.parseInt(opStr.substr(3));
            if (op != null && TokenSet.isValidOpcode(op)) {
                node.opcode = op;
                pos.i++;
            }
        }

        if (pos.i < tokens.length && StringTools.startsWith(tokens[pos.i], "[")) {
            parseProps(node, tokens[pos.i]);
            pos.i++;
        }

        while (pos.i < tokens.length) {
            if (tokens[pos.i] == "end") {
                pos.i++;
                return node;
            }
            var child = parseNode(tokens, pos);
            if (child == null) return null;
            node.addChild(child);
        }

        return node;
    }

    private static function parseProps(node:IRNode, propsStr:String):Void {
        var inner = propsStr.substr(1, propsStr.length - 2);
        if (inner.length == 0) return;
        var pairs = inner.split(",");
        for (pair in pairs) {
            var eqIdx = pair.indexOf("=");
            if (eqIdx != -1) {
                node.setProp(pair.substr(0, eqIdx), pair.substr(eqIdx + 1));
            }
        }
    }
}
