package;

import ir.IRNode;
import ir.IRCodec;
import ir.ValidationResult;
import tokens.NodeType;

/**
 * TestIRCodec: Serialize/deserialize the IR tree.
 * The wire format must be lossless. Encode then decode must produce an identical tree.
 */
class TestIRCodec {
    public function new() {}

    public function run():Bool {
        var ok = true;

        // Build a tree
        var root = new IRNode(Container, "root");
        root.x = 0; root.y = 0; root.w = 800; root.h = 600;
        root.setProp("title", "Test");

        var label = new IRNode(Label, "label1");
        label.x = 16; label.y = 16; label.w = 100; label.h = 24;
        label.setProp("text", "Hello");
        label.setProp("font", "system");

        var btn = new IRNode(Button, "btn1");
        btn.x = 16; btn.y = 48; btn.w = 80; btn.h = 32;
        btn.setProp("label", "Go");
        btn.opcode = 0x01;

        root.addChild(label);
        root.addChild(btn);

        // Encode
        var encoded = IRCodec.encode(root);
        ok &= assertCond(encoded.length > 0, "encoded non-empty");

        // Decode
        var decoded = IRCodec.decode(encoded);
        ok &= assertCond(decoded != null, "decode succeeds");

        // Verify structure is preserved
        if (decoded != null) {
            ok &= assertEq("root", decoded.id, "root id preserved");
            ok &= assertEq(800, decoded.w, "root w preserved");
            ok &= assertEq(2, decoded.children.length, "children count preserved");

            var decodedLabel = decoded.children[0];
            ok &= assertEq("label1", decodedLabel.id, "label id");
            ok &= assertEq("Hello", decodedLabel.getProp("text"), "label text prop");
            ok &= assertEq("system", decodedLabel.getProp("font"), "label font prop");

            var decodedBtn = decoded.children[1];
            ok &= assertEq("btn1", decodedBtn.id, "btn id");
            ok &= assertEq(0x01, decodedBtn.opcode, "btn opcode");
        }

        // Malformed input returns null
        var bad = IRCodec.decode("garbage data here");
        ok &= assertCond(bad == null, "malformed returns null");

        // Invalid node type in encoded data
        var invalidType = "invalid|foo|0|0|0|0|0|0\n";
        ok &= assertCond(IRCodec.decode(invalidType) == null, "invalid type rejected");

        // Round-trip: encode -> decode -> encode should be stable
        if (decoded != null) {
            var reEncoded = IRCodec.encode(decoded);
            var reDecoded = IRCodec.decode(reEncoded);
            ok &= assertCond(reDecoded != null, "round-trip non-null");
            if (reDecoded != null) {
                ok &= assertEq(IRCodec.decode(encoded).count(), reDecoded.count(), "round-trip count");
            }
        }

        trace('TestIRCodec: ${ok ? "PASS" : "FAIL"}');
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

    private static var Container:NodeType = tokens.NodeType.Container;
    private static var Label:NodeType = tokens.NodeType.Label;
    private static var Button:NodeType = tokens.NodeType.Button;
    private static var Input:NodeType = tokens.NodeType.Input;
    private static var Image:NodeType = tokens.NodeType.Image;
    private static var List:NodeType = tokens.NodeType.List;
    private static var Spacer:NodeType = tokens.NodeType.Spacer;
}
