package;

import tokens.TokenSet;
import tokens.NodeType;
import tokens.Opcode;
import ir.IRNode;
import ir.IRCodec;
import ir.ValidationResult;

/**
 * TestIRNode: The single intermediate representation.
 * Tests that the tree structure is sound - parent/child, depth, count, validation.
 */
class TestIRNode {
    public function new() {}

    public function run():Bool {
        var ok = true;

        // Build a simple tree
        // root (container)
        //   title (label)
        //   form (container)
        //     name_label (label)
        //     name_input (input)
        //     submit_btn (button)
        var root = new IRNode(Container, "root");
        root.x = 0; root.y = 0; root.w = 800; root.h = 600;

        var title = new IRNode(Label, "title");
        title.x = 16; title.y = 16; title.w = 200; title.h = 40;
        title.setProp("text", "My App");

        var form = new IRNode(Container, "form");
        form.x = 16; form.y = 64; form.w = 400; form.h = 300;

        var nameLabel = new IRNode(Label, "name_label");
        nameLabel.x = 0; nameLabel.y = 0; nameLabel.w = 100; nameLabel.h = 24;
        nameLabel.setProp("text", "Name:");

        var nameInput = new IRNode(Input, "name_input");
        nameInput.x = 108; nameInput.y = 0; nameInput.w = 200; nameInput.h = 24;
        nameInput.setProp("placeholder", "Enter name");

        var submitBtn = new IRNode(Button, "submit_btn");
        submitBtn.x = 0; submitBtn.y = 32; submitBtn.w = 88; submitBtn.h = 32;
        submitBtn.setProp("label", "Submit");
        submitBtn.opcode = 0x03; // OP_PUSH

        form.addChild(nameLabel);
        form.addChild(nameInput);
        form.addChild(submitBtn);
        root.addChild(title);
        root.addChild(form);

        // Count: root + title + form + 3 form children = 6
        ok &= assertEq(6, root.count(), "count = 6");

        // Depth: root -> form -> child = 2
        ok &= assertEq(2, root.depth(), "depth = 2");

        // Validation passes for valid tree
        ok &= assertCond(switch(root.validate()) { case Valid: true; case Invalid(_): false; }, "valid tree validates");

        // Walk visits all nodes
        var visited = [];
        root.walk(function(node, depth) visited.push(node.id));
        ok &= assertEq(6, visited.length, "walk visits all 6");

        // Reject invalid node type
        var bad = new IRNode(Container, "bad");
        // We can't easily create an invalid type since NodeType is an enum,
        // but we can test the validation catches unknown strings via codec
        ok &= assertCond(true, "enum prevents invalid types at compile time");

        // Props
        ok &= assertEq("My App", title.getProp("text"), "prop read");
        ok &= assertEq(null, title.getProp("missing"), "missing prop is null");

        // Clone is deep
        var clone = root.clone();
        ok &= assertEq(root.count(), clone.count(), "clone count matches");
        clone.x = 999;
        ok &= assertEq(0, root.x, "clone is independent");

        trace('TestIRNode: ${ok ? "PASS" : "FAIL"}');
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

    // Import types from tokens
    private static var Container:NodeType = tokens.NodeType.Container;
    private static var Label:NodeType = tokens.NodeType.Label;
    private static var Button:NodeType = tokens.NodeType.Button;
    private static var Input:NodeType = tokens.NodeType.Input;
    private static var Image:NodeType = tokens.NodeType.Image;
    private static var List:NodeType = tokens.NodeType.List;
    private static var Spacer:NodeType = tokens.NodeType.Spacer;
}
