package marketplace;

import ir.IRNode;
import ir.ValidationResult;
import store.Revenue;
import store.MembershipTier;
import store.Badges;

/**
 * CreatorDashboard: Analytics, badges, revenue.
 * Pure functions over cartridge and sale data.
 * Local-first. No server needed.
 */
class CreatorDashboard {
    public var creatorId:String;
    public var cartridges:Array<Cartridge>;
    public var sales:Array<SaleRecord>;
    public var communityFundTotal:Int;

    public function new(creatorId:String) {
        this.creatorId = creatorId;
        this.cartridges = [];
        this.sales = [];
        this.communityFundTotal = 0;
    }

    /**
     * Register a cartridge to this creator.
     */
    public function addCartridge(cart:Cartridge):Void {
        if (cart.creatorId == creatorId) {
            cartridges.push(cart);
        }
    }

    /**
     * Record a sale. Updates all derived analytics.
     */
    public function recordSale(cartridgeId:String, split:RevenueSplit):Void {
        sales.push({
            cartridgeId: cartridgeId,
            gross: split.gross,
            creator: split.creator,
            platform: split.platform,
            community: split.community,
            timestamp: 0 // would be Date.now() in real impl
        });
        communityFundTotal = Revenue.accumulateCommunity(communityFundTotal, split);
    }

    /**
     * Total revenue across all sales. Pure sum.
     */
    public function totalRevenue():Int {
        var total = 0;
        for (s in sales) total += s.creator;
        return total;
    }

    /**
     * Total gross across all sales.
     */
    public function totalGross():Int {
        var total = 0;
        for (s in sales) total += s.gross;
        return total;
    }

    /**
     * Total units sold.
     */
    public function totalSales():Int {
        return sales.length;
    }

    /**
     * Best-selling cartridge by units.
     */
    public function bestSeller():Null<String> {
        var counts = new Map<String, Int>();
        for (s in sales) {
            var c = counts.exists(s.cartridgeId) ? counts.get(s.cartridgeId) + 1 : 1;
            counts.set(s.cartridgeId, c);
        }
        var bestId = null;
        var bestCount = 0;
        for (id in counts.keys()) {
            if (counts.get(id) > bestCount) {
                bestCount = counts.get(id);
                bestId = id;
            }
        }
        return bestId;
    }

    /**
     * Peak daily sales. Pure scan of sales records.
     */
    public function peakDailySales():Int {
        var daily = new Map<Int, Int>();
        for (s in sales) {
            var day = Math.floor(s.timestamp / 86400);
            var c = daily.exists(day) ? daily.get(day) + 1 : 1;
            daily.set(day, c);
        }
        var peak = 0;
        for (d in daily.keys()) {
            if (daily.get(d) > peak) peak = daily.get(d);
        }
        return peak;
    }

    /**
     * Compute all stats needed for badge evaluation.
     * Single pass over cartridges and sales.
     */
    public function computeStats():CreatorStats {
        var deepest = 0;
        var widest = 0;
        var smallest = 999999;
        var typesUsed = new Map<String, Bool>();
        var hasAutoLayout = false;
        var zeroOverlapStreak = 0;

        for (c in cartridges) {
            var d = c.ir.depth();
            if (d > deepest) deepest = d;
            var n = c.ir.count();
            if (n > widest) widest = n;
            if (n < smallest) smallest = n;

            c.ir.walk(function(node, depth) {
                typesUsed.set((node.type:String), true);
            });
        }

        return {
            cartridgesPublished: cartridges.length,
            totalSales: sales.length,
            totalRevenueCents: totalRevenue(),
            deepestCartridgeDepth: deepest,
            widestCartridgeNodes: widest,
            smallestCartridgeNodes: cartridges.length > 0 ? smallest : 0,
            usedAutoLayout: hasAutoLayout,
            zeroOverlapStreak: zeroOverlapStreak,
            typesUsed: typesUsed.count(),
            communityContributedCents: communityFundTotal,
            peakDailySales: peakDailySales()
        };
    }

    /**
     * Evaluate which badges the creator has earned.
     * Pure function of stats. Same stats -> same badges.
     */
    public function earnedBadges():Array<String> {
        return Badges.evaluate(computeStats());
    }

    /**
     * Get badge display data (with names and icons).
     */
    public function badgeDisplay():Array<BadgeDisplay> {
        var earned = earnedBadges();
        var result = [];
        for (id in earned) {
            var def = Badges.getById(id);
            if (def != null) {
                result.push({
                    id: def.id,
                    name: def.name,
                    icon: def.icon,
                    description: def.description
                });
            }
        }
        return result;
    }

    /**
     * Get revenue breakdown by tier.
     */
    public function revenueByTier():Map<MembershipTier, Int> {
        var byTier = new Map<MembershipTier, Int>();
        for (MembershipTier.Pro => _ in [1]) byTier.set(MembershipTier.Pro, 0);
        byTier.set(MembershipTier.Studio, 0);
        byTier.set(MembershipTier.Enterprise, 0);

        for (cart in cartridges) {
            var tierSales = 0;
            for (s in sales) {
                if (s.cartridgeId == cart.id) tierSales += s.creator;
            }
            if (byTier.exists(cart.tier)) {
                byTier.set(cart.tier, byTier.get(cart.tier) + tierSales);
            }
        }
        return byTier;
    }

    /**
     * Validate all cartridges. Returns the count of valid ones.
     */
    public function validateAll():{valid:Int, invalid:Int, issues:Array<String>} {
        var valid = 0;
        var invalid = 0;
        var issues = [];

        for (c in cartridges) {
            switch (c.ir.validate()) {
                case Valid: valid++;
                case Invalid(msg): invalid++; issues.push('${c.id}: $msg');
            }
        }

        return {valid: valid, invalid: invalid, issues: issues};
    }
}

typedef SaleRecord = {
    var cartridgeId:String;
    var gross:Int;
    var creator:Int;
    var platform:Int;
    var community:Int;
    var timestamp:Int;
}

typedef BadgeDisplay = {
    var id:String;
    var name:String;
    var icon:String;
    var description:String;
}
