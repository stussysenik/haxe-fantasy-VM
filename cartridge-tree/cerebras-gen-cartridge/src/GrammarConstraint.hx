package generator;

import ir.IRNode;
import ir.IRCodec;
import ir.ValidationResult;
import tokens.TokenSet;
import tokens.NodeType;
import layout.LayoutEngine;

/**
 * GrammarConstraint: The system prompt made code.
 * Cerebras can only see the closed token set. 7 node kinds. Valid opcodes.
 * It can't invent anything because the grammar context names exactly what's allowed.
 *
 * This is the constraint layer. The LLM never touches IR directly.
 * It sees a structured prompt and outputs structured text that we parse into IR.
 */
class GrammarConstraint {
    /**
     * Build the system prompt that constrains the LLM.
     * The closed vocabulary is the entire universe of valid output.
     */
    public static function buildSystemPrompt():String {
        var sb = new StringBuf();
        sb.add("You are a cartridge DSL generator.\n");
        sb.add("You output IR trees using ONLY the following node types:\n");
        for (t in TokenSet.ALL_NODE_TYPES) {
            sb.add('  - ${(t:String)}\n');
        }
        sb.add("\nYou may use ONLY the following opcodes:\n");
        for (op in TokenSet.ALL_OPCODES) {
            sb.add('  - OP_${Std.string((op:Int))}\n');
        }
        sb.add("\nOutput format (one node per line):\n");
        sb.add("NODE <type> <id> <x> <y> <w> <h> [opcode] [prop.key=value ...]\n");
        sb.add("CHILD <parent_id> <child_id>\n");
        sb.add("END\n");
        sb.add("\nYou may not invent node types, opcodes, or properties.\n");
        sb.add("If a request cannot be expressed with these primitives, reply REFUSE.\n");
        return sb.toString();
    }

    /**
     * Parse LLM output text into an IR tree.
     * Returns null if the output violates the grammar.
     * This is the validation gate.
     */
    public static function parseLLMOutput(text:String):Null<IRNode> {
        var lines = text.split("\n");
        var nodes = new Map<String, IRNode>();
        var children = new Map<String, Array<String>>();
        var root:Null<IRNode> = null;

        for (line in lines) {
            var trimmed = StringTools.trim(line);
            if (trimmed.length == 0 || trimmed.charAt(0) == "#") continue;

            if (StringTools.startsWith(trimmed, "REFUSE")) {
                return null; // LLM refused - caller provides refusal context
            }

            if (StringTools.startsWith(trimmed, "END")) {
                break;
            }

            if (StringTools.startsWith(trimmed, "NODE ")) {
                var parts = trimmed.substr(5).split(" ");
                if (parts.length < 6) return null;

                var typeStr = parts[0];
                var id = parts[1];
                var x = Std.parseInt(parts[2]);
                var y = Std.parseInt(parts[3]);
                var w = Std.parseInt(parts[4]);
                var h = Std.parseInt(parts[5]);

                if (!TokenSet.isValidNodeType(typeStr)) return null;
                if (x == null || y == null || w == null || h == null) return null;

                var type:NodeType = NodeType.createByName(typeStr);
                var node = new IRNode(type, id);
                node.x = x; node.y = y; node.w = w; node.h = h;

                // Parse optional opcode
                var propStart = 6;
                if (parts.length > 6 && StringTools.startsWith(parts[6], "OP_")) {
                    var opNum = Std.parseInt(parts[6].substr(3));
                    if (opNum != null && TokenSet.isValidOpcode(opNum)) {
                        node.opcode = opNum;
                        propStart = 7;
                    } else {
                        return null; // invalid opcode
                    }
                }

                // Parse props
                for (i in propStart...parts.length) {
                    var kv = parts[i].split("=");
                    if (kv.length == 2) node.setProp(kv[0], kv[1]);
                }

                nodes.set(id, node);
                if (root == null) root = node;
            }

            if (StringTools.startsWith(trimmed, "CHILD ")) {
                var parts = trimmed.substr(6).split(" ");
                if (parts.length < 2) return null;
                var parentId = parts[0];
                var childId = parts[1];
                if (!children.exists(parentId)) children.set(parentId, []);
                children.get(parentId).push(childId);
            }
        }

        // Wire up children
        for (parentId in children.keys()) {
            var parent = nodes.get(parentId);
            if (parent == null) return null;
            for (childId in children.get(parentId)) {
                var child = nodes.get(childId);
                if (child == null) return null;
                parent.addChild(child);
            }
        }

        return root;
    }
}
