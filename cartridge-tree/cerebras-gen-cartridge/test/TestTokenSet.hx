package;

import tokens.TokenSet;
import tokens.NodeType;
import tokens.Opcode;
import ir.IRNode;
import ir.IRCodec;
import ir.ValidationResult;
import layout.LayoutEngine;
import vm.VM64;

/**
 * TestTokenSet: The closed vocabulary.
 * If this passes, nothing outside the 7 node kinds or valid opcodes can exist.
 */
class TestTokenSet {
    public function new() {}

    public function run():Bool {
        var ok = true;
        ok &= assertEq(7, TokenSet.ALL_NODE_TYPES.length, "7 node types");
        ok &= assertEq(18, TokenSet.ALL_OPCODES.length, "18 opcodes");

        // Valid node types
        ok &= assertCond(TokenSet.isValidNodeType("container"), "container valid");
        ok &= assertCond(TokenSet.isValidNodeType("label"), "label valid");
        ok &= assertCond(TokenSet.isValidNodeType("button"), "button valid");
        ok &= assertCond(TokenSet.isValidNodeType("input"), "input valid");
        ok &= assertCond(TokenSet.isValidNodeType("image"), "image valid");
        ok &= assertCond(TokenSet.isValidNodeType("list"), "list valid");
        ok &= assertCond(TokenSet.isValidNodeType("spacer"), "spacer valid");

        // Invalid node types - the closed set rejects them
        ok &= assertCond(!TokenSet.isValidNodeType("video"), "video rejected");
        ok &= assertCond(!TokenSet.isValidNodeType("audio"), "audio rejected");
        ok &= assertCond(!TokenSet.isValidNodeType(""), "empty rejected");
        ok &= assertCond(!TokenSet.isValidNodeType("Container"), "case sensitive");

        // Opcodes
        ok &= assertCond(TokenSet.isValidOpcode(0x00), "OP_NOP valid");
        ok &= assertCond(TokenSet.isValidOpcode(0xFF), "OP_HALT valid");
        ok &= assertCond(!TokenSet.isValidOpcode(0x99), "invalid opcode rejected");

        // Vocabulary is the union
        var vocab = TokenSet.vocabulary();
        ok &= assertCond(vocab.length >= 7 + 18, "vocab size");

        trace('TestTokenSet: ${ok ? "PASS" : "FAIL"}');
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
}
