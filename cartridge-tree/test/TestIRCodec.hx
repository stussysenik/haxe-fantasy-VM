package;

import ir.IRNode;
import ir.IRCodec;
import ir.ValidationResult;
import tokens.NodeType;

/**
 * TestIRCodec: Serialize/deserialize the IR tree.
 */
class TestIRCodec {
    public function new() {}

    public function run():Bool {
        var ok = true;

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

        var encoded = IRCodec.encode(root);
        ok &= assertCond(encoded.length > 0, "encoded non-empty");

        var decoded = IRCodec.decode(encoded);
        ok &= assertCond(decoded != null, "decode succeeds");

        if (decoded != null) {
            ok &= assertEq("root", decoded.id, "root id preserved");
            ok &= assertEq(800, decoded.w, "root w preserved");
            ok &= assertEq(2, decoded.children.length, "children count preserved");
            ok &= assertEq("Hello", decoded.children[0].getProp("text"), "label text prop");
            ok &= assertEq(0x01, decoded.children[1].opcode, "btn opcode");
        }

        ok &= assertCond(IRCodec.decode("garbage data here") == null, "malformed returns null");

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
        if (a != b) { trace('  FAIL $label: $a != $b'); return false; }
        return true;
    }

    function assertCond(c:Bool, label:String):Bool {
        if (!c) { trace('  FAIL $label'); return false; }
        return true;
    }

    private static var Container:NodeType = NodeType.Container;
    private static var Label:NodeType = NodeType.Label;
    private static var Button:NodeType = NodeType.Button;
}
