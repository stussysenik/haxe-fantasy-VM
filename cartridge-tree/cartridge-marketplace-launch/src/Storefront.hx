package marketplace;

import ir.IRNode;
import ir.IRCodec;
import store.Revenue;
import store.MembershipTier;
import store.Badges;

/**
 * Cartridge: The unit of commerce.
 * An IR tree plus metadata. Nothing more.
 * The marketplace never creates IR - it only stores and serves it.
 */
typedef Cartridge = {
    var id:String;
    var title:String;
    var creatorId:String;
    var ir:IRNode;
    var priceCents:Int;
    var tier:MembershipTier;
    var salesCount:Int;
    var rating:Float;
    var tags:Array<String>;
    var createdAt:Int;
}

/**
 * Storefront: Browse, search, filter, sort.
 * Local-first. localStorage. No auth server needed yet.
 */
class Storefront {
    public var cartridges:Array<Cartridge>;
    public var communityFundTotal:Int;

    public function new() {
        this.cartridges = [];
        this.communityFundTotal = 0;
    }

    /**
     * Add a cartridge to the store.
     */
    public function list(cart:Cartridge):Void {
        cartridges.push(cart);
    }

    /**
     * Search by title or tags. Case-insensitive substring match.
     * Boring. Proven. No fuzzy matching, no stemming.
     */
    public function search(query:String):Array<Cartridge> {
        var q = StringTools.trim(query).toLowerCase();
        if (q.length == 0) return cartridges.copy();
        var results = [];
        for (c in cartridges) {
            if (c.title.toLowerCase().indexOf(q) != -1) {
                results.push(c);
                continue;
            }
            for (tag in c.tags) {
                if (tag.toLowerCase().indexOf(q) != -1) {
                    results.push(c);
                    break;
                }
            }
        }
        return results;
    }

    /**
     * Filter by tier.
     */
    public function filterByTier(tier:MembershipTier):Array<Cartridge> {
        return cartridges.filter(function(c) return c.tier == tier);
    }

    /**
     * Filter by price range.
     */
    public function filterByPrice(minCents:Int, maxCents:Int):Array<Cartridge> {
        return cartridges.filter(function(c) return c.priceCents >= minCents && c.priceCents <= maxCents);
    }

    /**
     * Sort by a field. Stable sort. Boring.
     */
    public function sort(by:SortField, ascending:Bool = true):Array<Cartridge> {
        var sorted = cartridges.copy();
        sorted.sort(function(a, b) {
            var cmp = switch (by) {
                case Price: a.priceCents - b.priceCents;
                case Sales: a.salesCount - b.salesCount;
                case Rating: a.rating > b.rating ? 1 : (a.rating < b.rating ? -1 : 0);
                case Newest: b.createdAt - a.createdAt;
            }
            return ascending ? cmp : -cmp;
        });
        return sorted;
    }

    /**
     * Get all unique tags across all cartridges.
     */
    public function allTags():Array<String> {
        var tagSet = new Map<String, Bool>();
        for (c in cartridges) for (t in c.tags) tagSet.set(t, true);
        var tags = [];
        for (t in tagSet.keys()) tags.push(t);
        tags.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));
        return tags;
    }

    /**
     * Simulate a purchase. Returns the revenue split.
     * Pure function: same cartridge + tier -> same split.
     */
    public function purchase(cartridgeId:String):Null<RevenueSplit> {
        for (c in cartridges) {
            if (c.id == cartridgeId) {
                c.salesCount++;
                var split = Revenue.calculateSplit(c.priceCents, c.tier);
                communityFundTotal = Revenue.accumulateCommunity(communityFundTotal, split);
                return split;
            }
        }
        return null;
    }
}

enum SortField {
    Price;
    Sales;
    Rating;
    Newest;
}
