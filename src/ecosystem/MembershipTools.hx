/**
 * ecosystem/MembershipTools.hx — Membership tier capabilities and pricing.
 *
 * Pure functions for tier-based access control and revenue splits.
 * Same tier → same capabilities. Always. Deterministic.
 */
package ecosystem;

import ecosystem.MembershipTypes;

class MembershipTools {
  /**
   * Get capabilities for a tier.
   * Pure function — same tier → same capabilities. Always.
   */
  public static function capabilitiesForTier(tier:MembershipTier):TierCapabilities {
    return switch tier {
      case Free: {
        maxSavedCartridges: 3,
        maxPublishedCartridges: 0,
        maxTeamSeats: 1,
        canPublish: false,
        canSell: false,
        canBrand: false,
        creatorRevenuePct: 0.0,
        platformRevenuePct: 0.0,
        communityRevenuePct: 0.0,
        maxAssetStorageMB: 10,
        hasPriorityListing: false,
        hasAnalytics: false,
        hasVersionControl: false,
        hasCustomDomain: false,
        monthlyCartridgeUploads: 0,
      };

      case Pro: {
        maxSavedCartridges: 999,
        maxPublishedCartridges: 999,
        maxTeamSeats: 1,
        canPublish: true,
        canSell: true,
        canBrand: false,
        creatorRevenuePct: 0.70,
        platformRevenuePct: 0.20,
        communityRevenuePct: 0.10,
        maxAssetStorageMB: 100,
        hasPriorityListing: false,
        hasAnalytics: true,
        hasVersionControl: true,
        hasCustomDomain: false,
        monthlyCartridgeUploads: 10,
      };

      case Studio: {
        maxSavedCartridges: 9999,
        maxPublishedCartridges: 9999,
        maxTeamSeats: 10,
        canPublish: true,
        canSell: true,
        canBrand: true,
        creatorRevenuePct: 0.85,
        platformRevenuePct: 0.10,
        communityRevenuePct: 0.05,
        maxAssetStorageMB: 1024,
        hasPriorityListing: true,
        hasAnalytics: true,
        hasVersionControl: true,
        hasCustomDomain: true,
        monthlyCartridgeUploads: 999,
      };

      case Enterprise: {
        maxSavedCartridges: 99999,
        maxPublishedCartridges: 99999,
        maxTeamSeats: 999,
        canPublish: true,
        canSell: true,
        canBrand: true,
        creatorRevenuePct: 0.95,
        platformRevenuePct: 0.03,
        communityRevenuePct: 0.02,
        maxAssetStorageMB: 10240,
        hasPriorityListing: true,
        hasAnalytics: true,
        hasVersionControl: true,
        hasCustomDomain: true,
        monthlyCartridgeUploads: 99999,
      };
    };
  }

  /**
   * Check if a membership can perform an action.
   * Exhaustive match — every tier handled for every action.
   */
  public static function canPerformAction(
    tier:MembershipTier,
    action:String
  ):Bool {
    var caps = capabilitiesForTier(tier);
    return switch action {
      case "publish": caps.canPublish;
      case "sell": caps.canSell;
      case "brand": caps.canBrand;
      case "team_seats": caps.maxTeamSeats > 1;
      case "priority_listing": caps.hasPriorityListing;
      case "analytics": caps.hasAnalytics;
      case "version_control": caps.hasVersionControl;
      case "custom_domain": caps.hasCustomDomain;
      case _: false;
    };
  }

  /**
   * Monthly price in cents (Stripe/PayPal format).
   */
  public static function monthlyPriceCents(tier:MembershipTier):Int {
    return switch tier {
      case Free:      0;
      case Pro:       999;
      case Studio:    2999;
      case Enterprise: 29999;
    };
  }

  /**
   * Annual price in cents (2 months free).
   */
  public static function annualPriceCents(tier:MembershipTier):Int {
    var monthly = monthlyPriceCents(tier);
    return Std.int(monthly * 10);
  }

  /**
   * Revenue split as a readable string.
   */
  public static function revenueSplitString(tier:MembershipTier):String {
    var caps = capabilitiesForTier(tier);
    return 'Creator: ${Std.int(caps.creatorRevenuePct * 100)}% | '
         + 'Platform: ${Std.int(caps.platformRevenuePct * 100)}% | '
         + 'Community: ${Std.int(caps.communityRevenuePct * 100)}%';
  }

  /**
   * Check if membership is expired.
   */
  public static function isExpired(m:Membership):Bool {
    if (!m.isActive) return true;
    if (m.expiresAt == null) return false;
    return !m.isActive;
  }

  /**
   * Get the remaining upload budget for this month.
   */
  public static function remainingUploads(
    tier:MembershipTier,
    uploadsThisMonth:Int
  ):Int {
    var caps = capabilitiesForTier(tier);
    var remaining = caps.monthlyCartridgeUploads - uploadsThisMonth;
    return remaining > 0 ? remaining : 0;
  }
}
