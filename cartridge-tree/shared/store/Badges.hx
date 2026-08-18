package store;

/**
 * Badge system: 16 badges. Badges are boring.
 * They're achievements, they're deterministic, they're pure functions of stats.
 *
 * No random. No time-gating beyond simple thresholds.
 * Same stats -> same badges, always.
 */
class Badges {
    public static final DEFS:Array<BadgeDef> = [
        { id: "first_cart", name: "First Cartridge", icon: "cart", description: "Published your first cartridge" },
        { id: "ten_sales", name: "Rising Star", icon: "star", description: "10 total sales" },
        { id: "hundred_sales", name: "Popular", icon: "fire", description: "100 total sales" },
        { id: "thousand_sales", name: "Hitmaker", icon: "trophy", description: "1000 total sales" },
        { id: "first_dollar", name: "Monetized", icon: "dollar", description: "First dollar earned" },
        { id: "hundred_dollars", name: "Hundred Club", icon: "gold", description: "$100 earned" },
        { id: "thousand_dollars", name: "Thousandaire", icon: "gem", description: "$1000 earned" },
        { id: "cart_baller", name: "Baller", icon: "diamond", description: "$10,000 earned" },
        { id: "deep_tree", name: "Deep Thinker", icon: "tree", description: "Cartridge with depth >= 8" },
        { id: "wide_tree", name: "Big Canvas", icon: "wide", description: "Cartridge with >= 50 nodes" },
        { id: "tiny_tree", name: "Minimalist", icon: "dot", description: "Cartridge with <= 5 nodes" },
        { id: "auto_layout", name: "Auto Arranger", icon: "grid", description: "Used auto-layout" },
        { id: "no_overlap", name: "Clean Lines", icon: "check", description: "Zero overlaps in cartridge" },
        { id: "all_types", name: "Full Palette", icon: "palette", description: "Uses all 7 node types" },
        { id: "community_fund", name: "Giver", icon: "heart", description: "Contributed $10+ to community" },
        { id: "viral", name: "Viral", icon: "rocket", description: "100+ sales in one day" }
    ];

    public static function getById(id:String):Null<BadgeDef> {
        for (b in DEFS) if (b.id == id) return b;
        return null;
    }

    /**
     * Pure function: given a creator's stats, return the set of earned badges.
     * Same stats -> same badges. No randomness. No time component.
     */
    public static function evaluate(stats:CreatorStats):Array<String> {
        var earned = [];

        if (stats.cartridgesPublished >= 1) earned.push("first_cart");
        if (stats.totalSales >= 10) earned.push("ten_sales");
        if (stats.totalSales >= 100) earned.push("hundred_sales");
        if (stats.totalSales >= 1000) earned.push("thousand_sales");
        if (stats.totalRevenueCents >= 100) earned.push("first_dollar");
        if (stats.totalRevenueCents >= 10000) earned.push("hundred_dollars");
        if (stats.totalRevenueCents >= 100000) earned.push("thousand_dollars");
        if (stats.totalRevenueCents >= 10000000) earned.push("cart_baller");
        if (stats.deepestCartridgeDepth >= 8) earned.push("deep_tree");
        if (stats.widestCartridgeNodes >= 50) earned.push("wide_tree");
        if (stats.smallestCartridgeNodes > 0 && stats.smallestCartridgeNodes <= 5) earned.push("tiny_tree");
        if (stats.usedAutoLayout) earned.push("auto_layout");
        if (stats.zeroOverlapStreak > 0) earned.push("no_overlap");
        if (stats.typesUsed >= 7) earned.push("all_types");
        if (stats.communityContributedCents >= 1000) earned.push("community_fund");
        if (stats.peakDailySales >= 100) earned.push("viral");

        return earned;
    }
}

typedef CreatorStats = {
    var cartridgesPublished:Int;
    var totalSales:Int;
    var totalRevenueCents:Int;
    var deepestCartridgeDepth:Int;
    var widestCartridgeNodes:Int;
    var smallestCartridgeNodes:Int;
    var usedAutoLayout:Bool;
    var zeroOverlapStreak:Int;
    var typesUsed:Int;
    var communityContributedCents:Int;
    var peakDailySales:Int;
}
