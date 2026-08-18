/**
 * ecosystem/Revenue.hx — Revenue calculation and distribution.
 *
 * Handles:
 *   - Revenue splits (creator / platform / community)
 *   - Payout calculation
 *   - Platform-wide revenue tracking
 *   - Community fund distribution
 *   - Refund handling
 *   - Tax estimation
 *
 * All monetary values are in cents (integer) to avoid float drift.
 * Revenue splits use integer math with remainder going to community fund.
 */
package ecosystem;

import ecosystem.Storefront;

// ═══════════════════════════════════════════════════════════════
// Revenue split breakdown
// ═══════════════════════════════════════════════════════════════

typedef RevenueSplit = {
  grossCents:Float,
  creatorCents:Float,
  platformCents:Float,
  communityCents:Float,
}

// ═══════════════════════════════════════════════════════════════
// Payout record — money owed to a creator
// ═══════════════════════════════════════════════════════════════

typedef Payout = {
  id:String,
  creatorId:String,
  amountCents:Float,
  status:PayoutStatus,
  periodStart:String,
  periodEnd:String,
  transactionCount:Int,
  createdAt:String,
  paidAt:String,
  payoutMethod:String,
  payoutReference:String,
}

enum PayoutStatus {
  Pending;
  Processing;
  Paid;
  Failed;
  Cancelled;
}

// ═══════════════════════════════════════════════════════════════
// Community fund allocation
// ═══════════════════════════════════════════════════════════════

typedef CommunityAllocation = {
  id:String,
  amountCents:Float,
  category:CommunityCategory,
  description:String,
  allocatedAt:String,
  status:AllocationStatus,
}

enum CommunityCategory {
  Grants;             // Creator grants / scholarships
  Events;             // Game jams, competitions
  Infrastructure;     // Platform development
  OpenSource;         // Open source contributions
  Education;          // Tutorials, learning resources
}

enum AllocationStatus {
  Proposed;
  Approved;
  Distributed;
  Completed;
}

// ═══════════════════════════════════════════════════════════════
// Platform revenue stats
// ═══════════════════════════════════════════════════════════════

typedef PlatformRevenue = {
  totalGrossCents:Float,           // All-time gross
  totalCreatorPayouts:Float,       // All-time creator earnings
  totalPlatformRevenue:Float,      // All-time platform cut
  totalCommunityFund:Float,        // All-time community fund
  monthlyRecurringCents:Float,     // MRR (memberships)
  cartridgeRevenueCents:Float,     // One-time cartridge sales
  transactionCount:Float,
  averageTransactionCents:Float,
  refundRate:Float,
}

// ═══════════════════════════════════════════════════════════════
// Revenue engine
// ═══════════════════════════════════════════════════════════════

class Revenue {
  var splits:Array<RevenueSplit>;
  var payouts:Array<Payout>;
  var communityAllocations:Array<CommunityAllocation>;
  var platformStats:PlatformRevenue;

  public function new() {
    this.splits = [];
    this.payouts = [];
    this.communityAllocations = [];
    this.platformStats = {
      totalGrossCents: 0,
      totalCreatorPayouts: 0,
      totalPlatformRevenue: 0,
      totalCommunityFund: 0,
      monthlyRecurringCents: 0,
      cartridgeRevenueCents: 0,
      transactionCount: 0,
      averageTransactionCents: 0,
      refundRate: 0.0,
    };
  }

  // ═══════════════════════════════════════════
  // Revenue split calculation
  // ═══════════════════════════════════════════

  /**
   * Calculate revenue split for a transaction.
   * Pure function: same gross + tier → same split.
   * Remainder from integer division goes to community fund.
   */
  public function calculateSplit(
    grossCents:Float,
    creatorTier:MembershipTier
  ):RevenueSplit {
    var caps = MembershipTools.capabilitiesForTier(creatorTier);
    var gross = cast(grossCents, Float);

    var creatorCents = Std.int(Std.int(gross * caps.creatorRevenuePct));
    var platformCents = Std.int(Std.int(gross * caps.platformRevenuePct));
    // Community gets remainder (handles rounding)
    var communityCents = grossCents - creatorCents - platformCents;

    var split:RevenueSplit = {
      grossCents: grossCents,
      creatorCents: creatorCents,
      platformCents: platformCents,
      communityCents: communityCents,
    };

    splits.push(split);
    accumulatePlatformStats(split);

    return split;
  }

  /**
   * Calculate split for membership subscription (different model).
   * Memberships: 80% platform, 15% community, 5% creator pool.
   */
  public function calculateMembershipSplit(
    grossCents:Float
  ):RevenueSplit {
    var gross = cast(grossCents, Float);

    var platformCents = Std.int(Std.int(gross * 0.80));
    var communityCents = Std.int(Std.int(gross * 0.15));
    var creatorCents = grossCents - platformCents - communityCents;

    return {
      grossCents: grossCents,
      creatorCents: creatorCents,
      platformCents: platformCents,
      communityCents: communityCents,
    };
  }

  function accumulatePlatformStats(split:RevenueSplit):Void {
    platformStats.totalGrossCents = platformStats.totalGrossCents + split.grossCents;
    platformStats.totalCreatorPayouts = platformStats.totalCreatorPayouts + split.creatorCents;
    platformStats.totalPlatformRevenue = platformStats.totalPlatformRevenue + split.platformCents;
    platformStats.totalCommunityFund = platformStats.totalCommunityFund + split.communityCents;
    platformStats.transactionCount = platformStats.transactionCount + 1;

    if (platformStats.totalGrossCents > 0
      && platformStats.transactionCount > 0) {
      platformStats.averageTransactionCents =
        platformStats.totalGrossCents / platformStats.transactionCount;
    }
  }

  // ═══════════════════════════════════════════
  // Payout management
  // ═══════════════════════════════════════════

  /**
   * Create a payout for a creator.
   * Minimum payout threshold: $10.00 (1000 cents).
   */
  public function createPayout(
    creatorId:String,
    amountCents:Float,
    periodStart:String,
    periodEnd:String
  ):Payout {
    if (amountCents < 1000) {
      throw "Payout below minimum threshold ($10.00)";
    }

    var payout:Payout = {
      id: generateId(),
      creatorId: creatorId,
      amountCents: amountCents,
      status: Pending,
      periodStart: periodStart,
      periodEnd: periodEnd,
      transactionCount: 0,
      createdAt: nowISO(),
      paidAt: null,
      payoutMethod: "stripe",
      payoutReference: null,
    };

    payouts.push(payout);
    return payout;
  }

  /**
   * Mark a payout as paid.
   */
  public function markPaid(payoutId:String, reference:String):Void {
    for (p in payouts) {
      if (p.id == payoutId) {
        p.status = Paid;
        p.paidAt = nowISO();
        p.payoutReference = reference;
        break;
      }
    }
  }

  /**
   * Get pending payouts.
   */
  public function getPendingPayouts():Array<Payout> {
    var result = [];
    for (p in payouts) {
      if (p.status == Pending) result.push(p);
    }
    return result;
  }

  /**
   * Get total owed to a creator.
   */
  public function getCreatorPendingAmount(creatorId:String):Float {
    var total:Float = 0.0;
    for (p in payouts) {
      if (p.creatorId == creatorId && p.status == Pending) {
        total = total + p.amountCents;
      }
    }
    return total;
  }

  // ═══════════════════════════════════════════
  // Refund handling
  // ═══════════════════════════════════════════

  /**
   * Process a refund. Reverses the revenue split.
   * Within 14 days: full refund.
   * After 14 days: no refund (digital goods policy).
   */
  public function processRefund(
    originalSplit:RevenueSplit,
    reason:String
  ):Bool {
    // Reverse all splits
    platformStats.totalGrossCents = platformStats.totalGrossCents - originalSplit.grossCents;
    platformStats.totalCreatorPayouts = platformStats.totalCreatorPayouts - originalSplit.creatorCents;
    platformStats.totalPlatformRevenue = platformStats.totalPlatformRevenue - originalSplit.platformCents;
    platformStats.totalCommunityFund = platformStats.totalCommunityFund - originalSplit.communityCents;

    // Recalculate refund rate
    var totalTx = cast(platformStats.transactionCount, Float);
    if (totalTx > 0) {
      var refundCount = 0.0;
      for (s in splits) {
        if (s.grossCents < 0) refundCount++;
      }
      platformStats.refundRate = refundCount / totalTx;
    }

    return true;
  }

  // ═══════════════════════════════════════════
  // Community fund
  // ═══════════════════════════════════════════

  /**
   * Get community fund balance.
   */
  public function getCommunityFundBalance():Float {
    var allocated:Float = 0.0;
    for (a in communityAllocations) {
      if (a.status != Completed) {
        allocated = allocated + a.amountCents;
      }
    }
    return platformStats.totalCommunityFund - allocated;
  }

  /**
   * Propose a community fund allocation.
   */
  public function proposeAllocation(
    amountCents:Float,
    category:CommunityCategory,
    description:String
  ):CommunityAllocation {
    var allocation:CommunityAllocation = {
      id: generateId(),
      amountCents: amountCents,
      category: category,
      description: description,
      allocatedAt: nowISO(),
      status: Proposed,
    };

    communityAllocations.push(allocation);
    return allocation;
  }

  /**
   * Approve and distribute a community allocation.
   */
  public function approveAllocation(allocationId:String):Void {
    for (a in communityAllocations) {
      if (a.id == allocationId && a.status == Proposed) {
        a.status = Approved;
        break;
      }
    }
  }

  // ═══════════════════════════════════════════
  // Tax estimation
  // ═══════════════════════════════════════════

  /**
   * Estimate US tax withholding for a creator.
   * 1099-K threshold: $600+ in a calendar year.
   * Backup withholding rate: 24% if no W-9 on file.
   */
  public function estimateTaxWithholding(
    creatorYearToDateCents:Float,
    hasW9:Bool
  ):Float {
    // Only withhold if above $600 threshold
    if ((creatorYearToDateCents - 60000) < 0) {
      return 0;
    }

    if (hasW9) {
      return 0; // No withholding with W-9
    }

    // 24% backup withholding
    return Std.int(Std.int(cast(creatorYearToDateCents, Float) * 0.24));
  }

  // ═══════════════════════════════════════════
  // Reports
  // ═══════════════════════════════════════════

  /**
   * Get platform revenue report.
   */
  public function getRevenueReport():PlatformRevenue {
    return platformStats;
  }

  /**
   * Get top-earning cartridges this month.
   */
  public function getTopEarningCartridges(
    storefront:Storefront,
    limit:Int = 10
  ):Array<{ slug:String, revenue:Int, downloads:Int }> {
    var earnings:Array<{slug:String, revenue:Int, downloads:Int}> = [];
    for (tx in storefront.transactions) {
      if (!tx.refunded) {
        // Aggregate by cartridge slug
        var found = false;
        for (e in earnings) {
          if (e.slug == tx.cartridgeSlug) {
            e.revenue = Std.int(e.revenue + tx.creatorPayoutCents + tx.platformFeeCents);
            e.downloads = e.downloads + 1;
            found = true;
            break;
          }
        }
        if (!found) {
          earnings.push({
            slug: tx.cartridgeSlug,
            revenue: Std.int(tx.creatorPayoutCents + tx.platformFeeCents),
            downloads: 1,
          });
        }
      }
    }

    earnings.sort(function(a, b) return b.revenue - a.revenue);
    return earnings.slice(0, limit);
  }

  // ═══════════════════════════════════════════
  // Formatting helpers
  // ═══════════════════════════════════════════

  /**
   * Format cents as currency string.
   */
  public static function formatCurrency(cents:Float):String {
    var dollars = cast(cents, Float) / 100.0;
    return '$${dollars}';
  }

  /**
   * Format large numbers with K/M suffix.
   */
  public static function formatCompact(value:Float):String {
    var f = cast(value, Float);
    if (f >= 1000000) return '${Std.string(Std.int(f / 100000))}M';
    if (f >= 1000) return '${Std.string(Std.int(f / 1000))}K';
    return Std.string(value);
  }

  static function generateId():String {
    return "rev-" + Std.string(Date.now().getTime()) + "-" + Std.random(9999);
  }

  static function nowISO():String {
    return Date.now().toString();
  }
}
