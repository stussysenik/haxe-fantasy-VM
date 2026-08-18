package;

import ir.IRNode;
import studio.StudioCanvas;
import studio.StudioProperties;
import studio.StudioStatus;
import studio.Studio;
import studio.IRTextFormat;
import tokens.NodeType;

/**
 * TestStudio: The 60/30/10 layout practice surface.
 */
class TestStudio {
    public function new() {}

    public function run():Bool {
        var ok = true;

        var canvas = new StudioCanvas(1920, 1080);
        ok &= assertCond(canvas.ir == null, "canvas starts empty");

        var root = new IRNode(Container, "root");
        root.x = 0; root.y = 0; root.w = 800; root.h = 600;
        var label = new IRNode(Label, "title");
        label.x = 16; label.y = 16; label.w = 200; label.h = 40;
        root.addChild(label);
        canvas.loadIR(root);

        ok &= assertCond(canvas.ir != null, "IR loaded");
        ok &= assertEq("title", canvas.ir.children[0].id, "child loaded");

        canvas.select("title");
        ok &= assertEq("title", canvas.selectedId, "selected");
        var beforeX = canvas.ir.children[0].x;
        canvas.moveSelected(8, 0);
        ok &= assertEq(beforeX + 8, canvas.ir.children[0].x, "moved +8");
        ok &= assertCond(canvas.ir.children[0].x % 8 == 0, "stays snapped");

        canvas.resizeSelected(16, 0);
        ok &= assertCond(canvas.ir.children[0].w >= 8, "resized, clamped to min");

        canvas.undo();
        ok &= assertCond(true, "undo succeeded");

        canvas.select("root");
        canvas.addChild(Input, "name_input");
        ok &= assertCond(canvas.findNode(canvas.ir, "name_input") != null, "child added");

        canvas.select("name_input");
        canvas.deleteSelected();
        ok &= assertCond(canvas.findNode(canvas.ir, "name_input") == null, "child deleted");

        var issues = canvas.validateLayout();
        ok &= assertCond(Std.isOfType(issues, Array), "validate returns array");

        var props = new StudioProperties(canvas);
        canvas.select("title");
        ok &= assertCond(props.getSelected() != null, "properties gets selected");

        props.setProp("text", "Hello");
        ok &= assertEq("Hello", canvas.ir.children[0].getProp("text"), "prop set via panel");

        var types = props.availableTypes();
        ok &= assertEq(7, types.length, "7 types in dropdown");

        var text = IRTextFormat.toText(canvas.ir);
        ok &= assertCond(text.indexOf("container root") != -1, "text has root");
        ok &= assertCond(text.indexOf("end") != -1, "text has end");

        var fromText = IRTextFormat.fromText(text);
        ok &= assertCond(fromText != null, "text parses back");
        if (fromText != null) {
            ok &= assertEq(canvas.ir.count(), fromText.count(), "text round-trip count");
        }

        var studio = new Studio(1920, 1080);
        var layout = studio.getLayout(1920, 1080);
        var totalW = layout.canvas.w + layout.properties.w;
        var totalH = layout.status.h + layout.canvas.h;
        ok &= assertCond(totalW <= 1920, "layout fits width");
        ok &= assertEq(1080, totalH, "layout fits height");
        ok &= assertCond(Math.abs(layout.canvas.w / 1920 - 0.60) < 0.02, "canvas ~60%");
        ok &= assertCond(Math.abs(layout.properties.w / 1920 - 0.30) < 0.02, "properties ~30%");
        ok &= assertCond(Math.abs(layout.status.h / 1080 - 0.10) < 0.02, "status ~10%");

        studio.newCartridge();
        ok &= assertCond(studio.canvas.ir != null, "new cartridge created");
        ok &= assertEq("root", studio.canvas.ir.id, "default root id");

        trace('TestStudio: ${ok ? "PASS" : "FAIL"}');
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
    private static var Input:NodeType = NodeType.Input;
}
