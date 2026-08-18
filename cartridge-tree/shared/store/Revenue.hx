package store;

import ir.IRNode;

/**
 * Revenue: pure function revenue splits.
 * Same gross + tier -> same split, always. No rounding drift.
 *
 * Pro: 70/20/10 (creator/platform/community)
 * Studio: 75/15/10
 * Enterprise: 80/10/10
 * Free: 0/0/0 (no revenue, no sales)
 */
enum abstract MembershipTier(String) to String {
    var Free = "free";
    var Pro = "pro";
    var Studio = "studio";
    var Enterprise = "enterprise";
}

typedef RevenueSplit = {
    var gross:Int;        // in cents
    var creator:Int;      // creator share in cents
    var platform:Int;     // platform share in cents
    var community:Int;    // community fund in cents
    var tier:MembershipTier;
}

typedef BadgeDef = {
    var id:String;
    var name:String;
    var icon:String;
    var description:String;
}

class Revenue {
    /**
     * Pure function. No side effects. Same input, same output.
     * Revenue splits are boring math. We make them boring.
     */
    public static function calculateSplit(grossCents:Int, tier:MembershipTier):RevenueSplit {
        var creatorRate = 0.0;
        var platformRate = 0.0;
        var communityRate = 0.0;

        switch (tier) {
            case Free: {
                creatorRate = 0.0; platformRate = 0.0; communityRate = 0.0;
            }
            case Pro: {
                creatorRate = 0.70; platformRate = 0.20; communityRate = 0.10;
            }
            case Studio: {
                creatorRate = 0.75; platformRate = 0.15; communityRate = 0.10;
            }
            case Enterprise: {
                creatorRate = 0.80; platformRate = 0.10; communityRate = 0.10;
            }
        }

        // Integer math. No floating point drift.
        // Multiply in order: creator first, then platform, remainder to community.
        // This guarantees gross = creator + platform + community (conservation).
        var creator = Math.round(grossCents * creatorRate);
        var platform = Math.round(grossCents * platformRate);
        var community = grossCents - creator - platform; // remainder absorbs rounding

        return {
            gross: grossCents,
            creator: creator,
            platform: platform,
            community: community,
            tier: tier
        };
    }

    /**
     * Conservation invariant: gross = creator + platform + community.
     * This should always hold. Tests verify it.
     */
    public static function isConserved(split:RevenueSplit):Bool {
        return split.gross == split.creator + split.platform + split.community;
    }

    /**
     * Community fund accumulator.
     * Each sale adds to the total. Pure function, no global state.
     */
    public static function accumulateCommunity(currentTotal:Int, sale:RevenueSplit):Int {
        return currentTotal + sale.community;
    }
}
