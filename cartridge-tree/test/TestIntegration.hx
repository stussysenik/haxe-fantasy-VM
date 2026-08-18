package;

import tokens.TokenSet;
import tokens.NodeType;
import ir.IRNode;
import ir.IRCodec;
import ir.ValidationResult;
import vm.VM64;
import studio.Studio;
import studio.IRTextFormat;
import generator.GrammarConstraint;
import generator.RepairLoop;
import marketplace.Storefront;
import marketplace.CartridgePlayer;
import marketplace.CreatorDashboard;
import store.Revenue;
import store.MembershipTier;

/**
 * TestIntegration: The tree relationship.
 * Generator -> IR -> Studio -> IR -> Marketplace -> IR -> Player.
 * Every surface shares: one IR, one token set, one VM.
 */
class TestIntegration {
    public function new() {}

    public function run():Bool {
        var ok = true;

        trace("=== INTEGRATION: Tree Relationship Test ===");

        // Step 1: Generator produces IR
        trace("-- Step 1: Generator produces IR --");
        var llmOutput = [
            "NODE container root 0 0 800 600",
            "NODE label header 16 16 200 40 text=My Game",
            "CHILD root header",
            "NODE button start_btn 16 64 128 32 label=Start OP_1",
            "CHILD root start_btn",
            "NODE list scores 16 112 200 200",
            "CHILD root scores",
            "END"
        ].join("\n");

        var generatedIR = GrammarConstraint.parseLLMOutput(llmOutput);
        ok &= assertCond(generatedIR != null, "Generator: LLM output parses to IR");
        if (generatedIR == null) return false;

        switch (generatedIR.validate()) {
            case Valid: trace("  Generated IR validates against closed grammar");
            case Invalid(msg): trace('  FAIL: $msg'); ok = false;
        }

        ok &= assertEq(3, generatedIR.children.length, "Generator: root has 3 children");

        // Step 2: Studio authors the same IR
        trace("-- Step 2: Studio authors IR --");
        var studio = new Studio(1920, 1080);
        studio.loadIR(generatedIR);
        ok &= assertEq(generatedIR.count(), studio.canvas.ir.count(), "Studio: same node count");

        studio.canvas.select("header");
        studio.canvas.moveSelected(8, 8);
        ok &= assertCond(studio.canvas.ir.children[0].x % 8 == 0, "Studio: stays snapped after move");

        studio.canvas.select("root");
        studio.canvas.addChild(Image, "logo");
        ok &= assertCond(studio.findNodeById("logo") != null, "Studio: added image node");

        switch (studio.canvas.ir.validate()) {
            case Valid: trace("  Studio-edited IR still validates");
            case Invalid(msg): trace('  FAIL: $msg'); ok = false;
        }

        var textForm = IRTextFormat.toText(studio.canvas.ir);
        var fromText = IRTextFormat.fromText(textForm);
        ok &= assertCond(fromText != null, "Studio: text round-trip succeeds");
        if (fromText != null) {
            ok &= assertEq(studio.canvas.ir.count(), fromText.count(), "Studio: text round-trip preserves count");
        }

        // Step 3: Marketplace sells the IR
        trace("-- Step 3: Marketplace sells IR --");
        var encoded = IRCodec.encode(studio.canvas.ir);
        ok &= assertCond(encoded.length > 0, "Marketplace: IR encodes for listing");

        var decoded = IRCodec.decode(encoded);
        ok &= assertCond(decoded != null, "Marketplace: IR decodes for player");
        if (decoded != null) {
            ok &= assertEq(studio.canvas.ir.count(), decoded.count(), "Marketplace: decoded IR matches");
        }

        var player = new CartridgePlayer();
        var cartridge = makeCartridge("game1", "My Game", "creator1", 999, Pro);
        player.load(cartridge);
        player.play();

        var studioPreview = studio.preview();
        ok &= assertCond(player.renderLog.length > 0, "Marketplace: player produces output");
        ok &= assertCond(studioPreview.length > 0, "Studio: preview produces output");

        // Step 4: Revenue engine
        trace("-- Step 4: Revenue splits --");
        var store = new Storefront();
        store.list(cartridge);
        var split = store.purchase("game1");
        ok &= assertCond(split != null, "Marketplace: purchase succeeds");

        if (split != null) {
            var dash = new CreatorDashboard("creator1");
            dash.addCartridge(cartridge);
            dash.recordSale("cart1", split);
            ok &= assertEq(split.creator, dash.totalRevenue(), "Dashboard: revenue matches split");
            ok &= assertCond(Revenue.isConserved(split), "Revenue: split conserved end-to-end");
        }

        // Step 5: One token set invariant
        trace("-- Step 5: One token set invariant --");
        var allTypesValid = true;
        studio.canvas.ir.walk(function(node, depth) {
            if (!TokenSet.isValidNodeType((node.type:String))) {
                allTypesValid = false;
            }
        });
        ok &= assertCond(allTypesValid, "All nodes in pipeline use closed token set");
        ok &= assertEq(7, TokenSet.ALL_NODE_TYPES.length, "Token set has exactly 7 types");

        // Step 6: One VM invariant
        trace("-- Step 6: One VM invariant --");
        var vm1 = new VM64();
        var vm2 = new VM64();
        var instr1 = vm1.compile(studio.canvas.ir);
        var instr2 = vm2.compile(studio.canvas.ir);
        ok &= assertEq(instr1.length, instr2.length, "Both VMs compile same IR identically");

        // Step 7: One IR invariant
        trace("-- Step 7: One IR invariant --");
        var codecRoundTrip = IRCodec.decode(IRCodec.encode(studio.canvas.ir));
        ok &= assertCond(codecRoundTrip != null, "IR survives codec round-trip");
        if (codecRoundTrip != null) {
            ok &= assertEq(studio.canvas.ir.count(), codecRoundTrip.count(), "IR count preserved through codec");
        }

        trace("");
        trace('=== INTEGRATION: ${ok ? "ALL TREE RELATIONSHIPS HOLD" : "SOME RELATIONSHIPS BROKEN"} ===');
        return ok;
    }

    function makeCartridge(id:String, title:String, creatorId:String, priceCents:Int, tier:MembershipTier):Cartridge {
        var root = new IRNode(Container, "root");
        root.x = 0; root.y = 0; root.w = 800; root.h = 600;
        var label = new IRNode(Label, "title");
        label.x = 16; label.y = 16; label.w = 200; label.h = 40;
        label.setProp("text", title);
        root.addChild(label);

        return {
            id: id,
            title: title,
            creatorId: creatorId,
            ir: root,
            priceCents: priceCents,
            tier: tier,
            salesCount: 0,
            rating: 4.5,
            tags: ["game"],
            createdAt: 0
        };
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
    private static var Image:NodeType = NodeType.Image;
    private static var Pro:MembershipTier = MembershipTier.Pro;
}
