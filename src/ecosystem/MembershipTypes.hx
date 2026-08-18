/**
 * ecosystem/MembershipTypes.hx — Membership-related typedefs.
 */
package ecosystem;

typedef TierCapabilities = {
  maxSavedCartridges:Int,
  maxPublishedCartridges:Int,
  maxTeamSeats:Int,
  canPublish:Bool,
  canSell:Bool,
  canBrand:Bool,
  creatorRevenuePct:Float,
  platformRevenuePct:Float,
  communityRevenuePct:Float,
  maxAssetStorageMB:Int,
  hasPriorityListing:Bool,
  hasAnalytics:Bool,
  hasVersionControl:Bool,
  hasCustomDomain:Bool,
  monthlyCartridgeUploads:Int,
}

typedef Membership = {
  tier:MembershipTier,
  userId:String,
  startedAt:String,
  expiresAt:String,
  isActive:Bool,
  autoRenew:Bool,
  paymentMethod:String,
  capabilities:TierCapabilities,
}
