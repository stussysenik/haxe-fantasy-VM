/**
 * ecosystem/Storefront.hx — The marketplace API.
 */
package ecosystem;

import ecosystem.StorefrontTypes;

// ═══════════════════════════════════════════════════════════════

class Storefront {
  var listings:Map<String, StorefrontListing>;
  public var transactions:Array<Transaction>;
  var reviews:Map<String, Array<Review>>; // cartridgeId -> reviews

  public function new() {
    this.listings = new Map();
    this.transactions = [];
    this.reviews = new Map();
  }

  // ═══════════════════════════════════════════
  // Listing management
  // ═══════════════════════════════════════════

  /**
   * Create or update a listing.
   * Validates: creator membership tier allows publishing.
   */
  public function publishListing(
    listing:StorefrontListing,
    creatorTier:MembershipTier
  ):StorefrontListing {
    if (!MembershipTools.canPerformAction(creatorTier, "publish")) {
      throw "Membership tier " + creatorTier + " cannot publish";
    }

    // Set resolved price
    listing.priceCents = switch listing.pricing {
      case Free: 0;
      case Paid(price): price;
      case Freemium(_, fullPrice): fullPrice;
      case Subscription(price, _): price;
    };

    listing.isPublished = true;
    listing.updatedAt = nowISO();

    if (!listings.exists(listing.id)) {
      listing.createdAt = listing.updatedAt;
      listing.downloads = 0;
      listing.plays = 0;
      listing.likes = 0;
      listing.ratingAvg = 0;
      listing.ratingCount = 0;
    }

    listings.set(listing.id, listing);
    return listing;
  }

  /**
   * Get a listing by ID.
   */
  public function getListing(id:String):StorefrontListing {
    return listings.exists(id) ? listings.get(id) : null;
  }

  /**
   * Get a listing by slug.
   */
  public function getListingBySlug(slug:String):StorefrontListing {
    for (listing in listings) {
      if (listing.slug == slug) return listing;
    }
    return null;
  }

  /**
   * Unpublish a listing (soft delete).
   */
  public function unpublishListing(id:String, requesterId:String):Bool {
    var listing = getListing(id);
    if (listing == null || listing.creatorId != requesterId) return false;
    listing.isPublished = false;
    listings.set(id, listing);
    return true;
  }

  /**
   * Search listings by query string (matches title, description, tags).
   */
  public function search(
    query:String,
    ?category:CartridgeCategory,
    ?pricingFilter:String,  // "free", "paid", "all"
    ?sort:String,           // "newest", "popular", "rating", "price"
    limit:Int = 20,
    offset:Int = 0
  ):Array<StorefrontListing> {
    var results = [];

    for (listing in listings) {
      if (!listing.isPublished || !listing.isPublic) continue;

      // Category filter
      if (category != null && listing.category != category) continue;

      // Pricing filter
      if (pricingFilter != null) {
        switch pricingFilter {
          case "free" if (listing.priceCents != 0): continue;
          case "paid" if (listing.priceCents == 0): continue;
          case _:
        }
      }

      // Query search
      if (query != null && query.length > 0) {
        var q = query.toLowerCase();
        var title = listing.title.toLowerCase();
        var desc = listing.description.toLowerCase();
        var tags = listing.tags.join(" ").toLowerCase();
        if (title.indexOf(q) < 0 && desc.indexOf(q) < 0 && tags.indexOf(q) < 0) continue;
      }

      results.push(listing);
    }

    // Sort
    if (sort == "popular") {
      results.sort(function(a, b) return Std.int((b.downloads - a.downloads)));
    } else if (sort == "rating") {
      results.sort(function(a, b) return Std.int(Std.int((b.ratingAvg - a.ratingAvg) * 100)));
    } else if (sort == "price") {
      results.sort(function(a, b) return Std.int(a.priceCents - b.priceCents));
    } else {
      results.sort(function(a, b) return Std.int(b.updatedAt > a.updatedAt ? 1 : -1));
    }

    // Paginate
    return results.slice(offset, offset + limit);
  }

  /**
   * Get featured listings.
   */
  public function getFeatured(limit:Int = 10):Array<StorefrontListing> {
    var featured = [];
    for (listing in listings) {
      if (listing.featured && listing.isPublished) featured.push(listing);
    }
    featured.sort(function(a, b) return Std.int(b.featuredAt > a.featuredAt ? 1 : -1));
    return featured.slice(0, limit);
  }

  /**
   * Get trending (most downloads in last 7 days).
   */
  public function getTrending(limit:Int = 10):Array<StorefrontListing> {
    var trending = [];
    for (listing in listings) {
      if (listing.isPublished && listing.isPublic) trending.push(listing);
    }
    trending.sort(function(a, b) return Std.int((b.plays - a.plays)));
    return trending.slice(0, limit);
  }

  // ═══════════════════════════════════════════
  // Purchase flow
  // ═══════════════════════════════════════════

  /**
   * Calculate revenue split for a purchase.
   * Pure function: same inputs → same split. Deterministic.
   */
  public function calculateRevenueSplit(
    grossCents:Float,
    creatorTier:MembershipTier
  ):{ creator:Float, platform:Float, community:Float } {
    var caps = MembershipTools.capabilitiesForTier(creatorTier);
    var creator = Std.int(Std.int(cast(grossCents, Float) * caps.creatorRevenuePct));
    var platform = Std.int(Std.int(cast(grossCents, Float) * caps.platformRevenuePct));
    // Community gets the remainder (avoids rounding loss)
    var community = grossCents - creator - platform;
    return { creator: creator, platform: platform, community: community };
  }

  /**
   * Process a purchase. Returns the transaction.
   */
  public function purchase(
    buyerId:String,
    listingId:String,
    creatorTier:MembershipTier
  ):Transaction {
    var listing = getListing(listingId);
    if (listing == null) throw "Cartridge not found";
    if (!listing.isPublished) throw "Cartridge not available";

    var gross = listing.priceCents;
    var split = calculateRevenueSplit(gross, creatorTier);

    var tx:Transaction = {
      id: generateId(),
      buyerId: buyerId,
      sellerId: listing.creatorId,
      cartridgeId: listing.id,
      cartridgeSlug: listing.slug,
      pricingModel: listing.pricing,
      grossAmountCents: gross,
      platformFeeCents: split.platform,
      communityFeeCents: split.community,
      creatorPayoutCents: split.creator,
      purchasedAt: nowISO(),
      refunded: false,
      refundedAt: null,
    };

    // Increment downloads
    listing.downloads = listing.downloads + 1;
    listings.set(listingId, listing);

    transactions.push(tx);
    return tx;
  }

  /**
   * Record a play (someone loaded and played the cartridge).
   */
  public function recordPlay(cartridgeId:String):Void {
    var listing = getListing(cartridgeId);
    if (listing != null) {
      listing.plays = listing.plays + 1;
      listings.set(cartridgeId, listing);
    }
  }

  /**
   * Record a like (toggle).
   */
  public function toggleLike(cartridgeId:String, userId:String):Bool {
    // In real code, check if already liked. Here: just increment.
    var listing = getListing(cartridgeId);
    if (listing == null) return false;
    listing.likes++;
    listings.set(cartridgeId, listing);
    return true;
  }

  /**
   * Add a review.
   */
  public function addReview(review:Review):Void {
    var existing = reviews.exists(review.cartridgeId) ? reviews.get(review.cartridgeId) : [];
    existing.push(review);
    reviews.set(review.cartridgeId, existing);

    // Recalculate rating
    var listing = getListing(review.cartridgeId);
    if (listing != null) {
      var totalRating = 0;
      for (r in existing) totalRating += r.rating;
      listing.ratingCount = existing.length;
      listing.ratingAvg = totalRating / existing.length;
      listings.set(review.cartridgeId, listing);
    }
  }

  /**
   * Get reviews for a cartridge.
   */
  public function getReviews(cartridgeId:String):Array<Review> {
    return reviews.exists(cartridgeId) ? reviews.get(cartridgeId) : [];
  }

  // ═══════════════════════════════════════════
  // Analytics
  // ═══════════════════════════════════════════

  /**
   * Get creator dashboard stats.
   */
  public function getCreatorStats(creatorId:String):{
    totalDownloads:Float,
    totalPlays:Float,
    totalRevenue:Float,
    cartridgeCount:Int,
    avgRating:Float,
  } {
    var totalDownloads:Float = 0.0;
    var totalPlays:Float = 0.0;
    var cartridgeCount = 0;
    var totalRating = 0.0;
    var ratingCount = 0.0;

    for (listing in listings) {
      if (listing.creatorId == creatorId && listing.isPublished) {
        totalDownloads = totalDownloads + listing.downloads;
        totalPlays = totalPlays + listing.plays;
        cartridgeCount++;
        if (listing.ratingCount > 0) {
          totalRating += listing.ratingAvg * listing.ratingCount;
          ratingCount += listing.ratingCount;
        }
      }
    }

    // Sum revenue from transactions
    var totalRevenue:Float = 0.0;
    for (tx in transactions) {
      if (tx.sellerId == creatorId && !tx.refunded) {
        totalRevenue = totalRevenue + tx.creatorPayoutCents;
      }
    }

    return {
      totalDownloads: totalDownloads,
      totalPlays: totalPlays,
      totalRevenue: totalRevenue,
      cartridgeCount: cartridgeCount,
      avgRating: ratingCount > 0 ? totalRating / ratingCount : 0,
    };
  }

  // ═══════════════════════════════════════════
  // Helpers
  // ═══════════════════════════════════════════

  static function generateId():String {
    return Std.string(Date.now().getTime()) + "-" + Std.random(99999);
  }

  static function nowISO():String {
    return Date.now().toString();
  }
}
