package;

import store.Revenue;
import store.MembershipTier;
import store.Badges;
import marketplace.Storefront;
import marketplace.CartridgePlayer;
import marketplace.CreatorDashboard;
import ir.IRNode;
import tokens.NodeType;

/**
 * TestMarketplace: Storefront, Player, Dashboard.
 * Revenue splits are pure functions. Badges are deterministic.
 */
class TestMarketplace {
    public function new() {}

    public function run():Bool {
        var ok = true;

        // Revenue splits - pure functions
        var proSplit = Revenue.calculateSplit(1000, Pro); // $10.00
        ok &= assertEq(700, proSplit.creator, "Pro creator gets 70%");
        ok &= assertEq(200, proSplit.platform, "Pro platform gets 20%");
        ok &= assertEq(100, proSplit.community, "Pro community gets 10%");
        ok &= assertCond(Revenue.isConserved(proSplit), "Pro split conserved");

        var studioSplit = Revenue.calculateSplit(1000, Studio);
        ok &= assertEq(750, studioSplit.creator, "Studio creator gets 75%");
        ok &= assertEq(150, studioSplit.platform, "Studio platform gets 15%");
        ok &= assertEq(100, studioSplit.community, "Studio community gets 10%");
        ok &= assertCond(Revenue.isConserved(studioSplit), "Studio split conserved");

        var entSplit = Revenue.calculateSplit(1000, Enterprise);
        ok &= assertEq(800, entSplit.creator, "Enterprise creator gets 80%");
        ok &= assertEq(100, entSplit.platform, "Enterprise platform gets 10%");
        ok &= assertEq(100, entSplit.community, "Enterprise community gets 10%");
        ok &= assertCond(Revenue.isConserved(entSplit), "Enterprise split conserved");

        var freeSplit = Revenue.calculateSplit(1000, Free);
        ok &= assertEq(0, freeSplit.creator, "Free creator gets 0");
        ok &= assertCond(Revenue.isConserved(freeSplit), "Free split conserved");

        // Conservation holds for all amounts
        for (amount in [1, 99, 100, 999, 1000, 9999, 10000, 99999, 100000]) {
            for (tier in [Pro, Studio, Enterprise]) {
                var split = Revenue.calculateSplit(amount, tier);
                if (!Revenue.isConserved(split)) {
                    trace('  FAIL conservation for $amount $tier');
                    ok = false;
                }
            }
        }
        ok &= assertCond(ok, "conservation holds for all amounts and tiers");

        // Community fund accumulation
        var total = 0;
        total = Revenue.accumulateCommunity(total, proSplit);
        total = Revenue.accumulateCommunity(total, studioSplit);
        ok &= assertEq(200, total, "community fund accumulates");

        // Badges - 16 total
        ok &= assertEq(16, Badges.DEFS.length, "16 badges defined");

        // Badge evaluation - pure function
        var stats:CreatorStats = {
            cartridgesPublished: 1,
            totalSales: 150,
            totalRevenueCents: 50000,
            deepestCartridgeDepth: 3,
            widestCartridgeNodes: 20,
            smallestCartridgeNodes: 3,
            usedAutoLayout: true,
            zeroOverlapStreak: 1,
            typesUsed: 4,
            communityContributedCents: 500,
            peakDailySales: 50
        };
        var earned = Badges.evaluate(stats);
        ok &= assertCond(earned.indexOf("first_cart") != -1, "first_cart earned");
        ok &= assertCond(earned.indexOf("ten_sales") != -1, "ten_sales earned");
        ok &= assertCond(earned.indexOf("hundred_sales") != -1, "hundred_sales earned");
        ok &= assertCond(earned.indexOf("first_dollar") != -1, "first_dollar earned");
        ok &= assertCond(earned.indexOf("hundred_dollars") != -1, "hundred_dollars earned");
        ok &= assertCond(earned.indexOf("tiny_tree") != -1, "tiny_tree earned");
        ok &= assertCond(earned.indexOf("auto_layout") != -1, "auto_layout earned");
        ok &= assertCond(earned.indexOf("no_overlap") != -1, "no_overlap earned");
        ok &= assertCond(earned.indexOf("deep_tree") == -1, "deep_tree NOT earned (depth 3 < 8)");
        ok &= assertCond(earned.indexOf("wide_tree") == -1, "wide_tree NOT earned (20 < 50)");

        // Storefront
        var store = new Storefront();
        var cart1 = makeCartridge("cart1", "Puzzle Game", "creator1", 500, Pro);
        var cart2 = makeCartridge("cart2", "Music Player", "creator2", 1000, Studio);
        var cart3 = makeCartridge("cart3", "Todo List", "creator1", 0, Free);
        store.list(cart1);
        store.list(cart2);
        store.list(cart3);

        ok &= assertEq(3, store.cartridges.length, "3 cartridges listed");

        // Search
        var puzzleResults = store.search("puzzle");
        ok &= assertEq(1, puzzleResults.length, "search finds puzzle");
        ok &= assertEq("cart1", puzzleResults[0].id, "search returns correct cart");

        var emptyResults = store.search("");
        ok &= assertEq(3, emptyResults.length, "empty search returns all");

        // Filter by tier
        var proCarts = store.filterByTier(Pro);
        ok &= assertEq(1, proCarts.length, "1 Pro cartridge");

        // Sort by price
        var byPrice = store.sort(Price, true);
        ok &= assertEq("cart3", byPrice[0].id, "cheapest first");
        ok &= assertEq("cart2", byPrice[2].id, "most expensive last");

        // Purchase
        var purchaseResult = store.purchase("cart1");
        ok &= assertCond(purchaseResult != null, "purchase succeeds");
        if (purchaseResult != null) {
            ok &= assertEq(500, purchaseResult.gross, "purchase gross correct");
            ok &= assertEq(350, purchaseResult.creator, "purchase creator share");
        }
        ok &= assertEq(1, store.cartridges[0].salesCount, "sales count incremented");
        ok &= assertCond(store.communityFundTotal > 0, "community fund updated");

        // Cartridge player
        var player = new CartridgePlayer();
        ok &= assertCond(player.state == Idle, "player starts idle");
        player.load(cart1);
        ok &= assertCond(player.state == Ready, "player ready after load");
        player.play();
        ok &= assertCond(player.state == Finished, "player finished after play");
        ok &= assertCond(player.renderLog.length > 0, "player produced render output");

        // Creator dashboard
        var dash = new CreatorDashboard("creator1");
        dash.addCartridge(cart1);
        dash.addCartridge(cart3);
        ok &= assertEq(2, dash.cartridges.length, "dashboard has 2 carts");

        // Record sales
        if (purchaseResult != null) {
            dash.recordSale("cart1", purchaseResult);
        }
        ok &= assertEq(1, dash.totalSales(), "1 sale recorded");
        ok &= assertCond(dash.totalRevenue() > 0, "revenue tracked");

        // Best seller
        ok &= assertEq("cart1", dash.bestSeller(), "best seller is cart1");

        // Validation
        var validation = dash.validateAll();
        ok &= assertCond(validation.valid > 0, "some cartridges valid");

        trace('TestMarketplace: ${ok ? "PASS" : "FAIL"}');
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
            tags: ["game", "puzzle"],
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

    private static var Container:NodeType = tokens.NodeType.Container;
    private static var Label:NodeType = tokens.NodeType.Label;
    private static var Pro:MembershipTier = MembershipTier.Pro;
    private static var Studio:MembershipTier = MembershipTier.Studio;
    private static var Enterprise:MembershipTier = MembershipTier.Enterprise;
    private static var Free:MembershipTier = MembershipTier.Free;
}
