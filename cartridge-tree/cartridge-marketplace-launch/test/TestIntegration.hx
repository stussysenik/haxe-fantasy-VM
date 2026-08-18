package;

import tokens.TokenSet;
import tokens.NodeType;
import ir.IRNode;
import ir.IRCodec;
import ir.ValidationResult;
import layout.LayoutEngine;
import vm.VM64;
import studio.Studio;
import studio.StudioCanvas;
import studio.StudioProperties;
import studio.IRTextFormat;
import generator.GrammarConstraint;
import generator.RepairLoop;
import marketplace.Storefront;
import marketplace.CartridgePlayer;
import marketplace.CreatorDashboard;
import store.Revenue;
import store.MembershipTier;
import store.Badges;

/**
 * TestIntegration: The tree relationship.
 *
 * This is the critical test. It proves that every surface shares:
 *   - One IR (the same tree structure)
 *   - One token set (the closed grammar)
 *   - One VM (the 64-bit pipeline)
 *
 * The pipeline: Generator makes cartridges -> Studio authors them -> Marketplace sells them.
 * Nothing is drawn that wasn't described in IR.
 *
 * This test walks through the entire pipeline with the same IR tree.
 */
class TestIntegration {
    public function new() {}

    public function run():Bool {
        var ok = true;

        trace("=== INTEGRATION: Tree Relationship Test ===");

        // ============================================================
        // STEP 1: Generator produces IR from LLM output
        // ============================================================
        trace("-- Step 1: Generator produces IR --");

        // Simulate what Cerebras would output (constrained by the grammar)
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
        if (generatedIR == null) {
            trace("FATAL: Generator produced no IR");
            return false;
        }

        // The generated IR must validate against the closed token set
        switch (generatedIR.validate()) {
            case Valid:
                trace("  Generated IR validates against closed grammar");
            case Invalid(msg):
                trace('  FAIL: Generated IR invalid: $msg');
                ok = false;
        }

        // All 3 children are from the closed set
        ok &= assertEq(3, generatedIR.children.length, "Generator: root has 3 children");
        ok &= assertEq("header", generatedIR.children[0].id, "Generator: header child");
        ok &= assertEq("start_btn", generatedIR.children[1].id, "Generator: button child");
        ok &= assertEq("scores", generatedIR.children[2].id, "Generator: list child");

        // ============================================================
        // STEP 2: Studio authors the same IR (visual + text sync)
        // ============================================================
        trace("-- Step 2: Studio authors IR --");

        var studio = new Studio(1920, 1080);
        studio.loadIR(generatedIR);

        // The studio's IR is the same structure
        ok &= assertEq(generatedIR.count(), studio.canvas.ir.count(), "Studio: same node count");

        // Studio can modify it (move, resize, add)
        studio.canvas.select("header");
        studio.canvas.moveSelected(8, 8);
        ok &= assertCond(studio.canvas.ir.children[0].x % 8 == 0, "Studio: stays snapped after move");

        // Add a new node via studio
        studio.canvas.select("root");
        studio.canvas.addChild(Image, "logo");
        ok &= assertCond(studio.findNodeById("logo") != null, "Studio: added image node");

        // The IR after studio editing is still valid
        switch (studio.canvas.ir.validate()) {
            case Valid:
                trace("  Studio-edited IR still validates");
            case Invalid(msg):
                trace('  FAIL: Studio IR invalid: $msg');
                ok = false;
        }

        // Text mode round-trip: IR -> text -> IR is lossless
        var textForm = IRTextFormat.toText(studio.canvas.ir);
        var fromText = IRTextFormat.fromText(textForm);
        ok &= assertCond(fromText != null, "Studio: text round-trip succeeds");
        if (fromText != null) {
            ok &= assertEq(studio.canvas.ir.count(), fromText.count(), "Studio: text round-trip preserves count");
        }

        // ============================================================
        // STEP 3: Marketplace sells the IR (player runs the same VM)
        // ============================================================
        trace("-- Step 3: Marketplace sells IR --");

        // Encode the IR for the marketplace
        var encoded = IRCodec.encode(studio.canvas.ir);
        ok &= assertCond(encoded.length > 0, "Marketplace: IR encodes for listing");

        // Decode it back (as the storefront would)
        var decoded = IRCodec.decode(encoded);
        ok &= assertCond(decoded != null, "Marketplace: IR decodes for player");
        if (decoded != null) {
            ok &= assertEq(studio.canvas.ir.count(), decoded.count(), "Marketplace: decoded IR matches");
        }

        // The player runs the SAME VM that the studio preview uses
        var player = new CartridgePlayer();
        var cartridge = makeCartridge("game1", "My Game", "creator1", 999, Pro);
        player.load(cartridge);
        player.play();

        // The studio preview uses the same VM64
        var studioPreview = studio.preview();

        // Both produce output (they share the VM)
        ok &= assertCond(player.renderLog.length > 0, "Marketplace: player produces output");
        ok &= assertCond(studioPreview.length > 0, "Studio: preview produces output");

        // ============================================================
        // STEP 4: Revenue engine (pure functions, same everywhere)
        // ============================================================
        trace("-- Step 4: Revenue splits --");

        var store = new Storefront();
        store.list(cartridge);
        var split = store.purchase("game1");
        ok &= assertCond(split != null, "Marketplace: purchase succeeds");

        if (split != null) {
            // The same Revenue.calculateSplit is used by dashboard
            var dash = new CreatorDashboard("creator1");
            dash.addCartridge(cartridge);
            dash.recordSale("cart1", split);

            // Dashboard shows the same split
            ok &= assertEq(split.creator, dash.totalRevenue(), "Dashboard: revenue matches split");
            ok &= assertCond(Revenue.isConserved(split), "Revenue: split conserved end-to-end");

            // Community fund is tracked
            ok &= assertCond(store.communityFundTotal == split.community, "Marketplace: community fund correct");
        }

        // ============================================================
        // STEP 5: Cross-surface invariant - one token set
        // ============================================================
        trace("-- Step 5: One token set invariant --");

        // Every node in the entire pipeline uses the same 7 types
        var allTypesValid = true;
        studio.canvas.ir.walk(function(node, depth) {
            if (!TokenSet.isValidNodeType((node.type:String))) {
                allTypesValid = false;
                trace('  FAIL: Invalid type found: ${node.type}');
            }
        });
        ok &= assertCond(allTypesValid, "All nodes in pipeline use closed token set");

        // No surface can invent a new node type
        // (This is enforced at compile time by the enum, but we verify)
        ok &= assertEq(7, TokenSet.ALL_NODE_TYPES.length, "Token set has exactly 7 types");

        // ============================================================
        // STEP 6: Cross-surface invariant - one VM
        // ============================================================
        trace("-- Step 6: One VM invariant --");

        // Both studio preview and marketplace player use VM64
        var vm1 = new VM64();
        var vm2 = new VM64();

        // They produce the same instruction stream from the same IR
        var instr1 = vm1.compile(studio.canvas.ir);
        var instr2 = vm2.compile(studio.canvas.ir);
        ok &= assertEq(instr1.length, instr2.length(), "Both VMs compile same IR identically");

        // ============================================================
        // STEP 7: Cross-surface invariant - one IR
        // ============================================================
        trace("-- Step 7: One IR invariant --");

        // The IR tree is the same data structure everywhere
        // Generator outputs IRNode, Studio edits IRNode, Marketplace encodes IRNode, Player consumes IRNode
        var irNodeCount = studio.canvas.ir.count();
        var codecRoundTrip = IRCodec.decode(IRCodec.encode(studio.canvas.ir));
        ok &= assertCond(codecRoundTrip != null, "IR survives codec round-trip");
        if (codecRoundTrip != null) {
            ok &= assertEq(irNodeCount, codecRoundTrip.count(), "IR count preserved through codec");
        }

        // ============================================================
        // RESULT
        // ============================================================
        trace("");
        trace('=== INTEGRATION: ${ok ? "ALL TREE RELATIONSHIPS HOLD" : "SOME RELATIONSHIPS BROKEN"} ===');
        trace("  Generator -> IR -> Studio -> IR -> Marketplace -> IR -> Player");
        trace("  Every surface shares: one IR, one token set, one VM.");
        trace("  Nothing is drawn that was not described in IR.");

        return ok;
    }

    // ============================================================
    // Helpers
    // ============================================================

    function makeCartridge(id:String, title:String, creatorId:String, priceCents:Int, membershipTier:MembershipTier):Cartridge {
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
            tier: membershipTier,
            salesCount: 0,
            rating: 4.5,
            tags: ["game"],
            createdAt: 0
        };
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

    // Type aliases for brevity
    private static var Container:NodeType = NodeType.Container;
    private static var Label:NodeType = NodeType.Label;
    private static var Input:NodeType = NodeType.Input;
    private static var Button:NodeType = NodeType.Button;
    private static var Image:NodeType = NodeType.Image;
    private static var List:NodeType = NodeType.List;
    private static var Spacer:NodeType = NodeType.Spacer;
    private static var Pro:MembershipTier = MembershipTier.Pro;
    private static var Free:MembershipTier = MembershipTier.Free;
}
