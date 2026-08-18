/**
 * ecosystem/StorefrontTypes.hx — Storefront type definitions.
 *
 * Enums and typedefs for the cartridge marketplace.
 */
package ecosystem;


// ═══════════════════════════════════════════════════════════════
// Pricing models — closed enum
// ═══════════════════════════════════════════════════════════════

enum PricingModel {
  Free;
  Paid(priceCents:Int);
  Freemium(trialSeconds:Int, fullPriceCents:Int);
  Subscription(priceCents:Int, periodDays:Int);
}

// ═══════════════════════════════════════════════════════════════
// Cartridge category — closed enum for storefront organization
// ═══════════════════════════════════════════════════════════════

enum CartridgeCategory {
  Arcade;
  Puzzle;
  Platformer;
  RPG;
  Shooter;
  Simulation;
  Strategy;
  Educational;
  Art;
  Music;
  Tool;
  Demo;
}

// ═══════════════════════════════════════════════════════════════
// Storefront listing — a published cartridge with metadata
// ═══════════════════════════════════════════════════════════════

typedef StorefrontListing = {
  id:String,
  slug:String,
  title:String,
  description:String,
  creatorId:String,
  creatorName:String,
  category:CartridgeCategory,
  tags:Array<String>,
  pricing:PricingModel,
  priceCents:Int,
  trialSeconds:Int,
  version:String,
  resolution:{ width:Int, height:Int },
  palette:String,
  screenshots:Array<String>,
  thumbnail:String,
  cartridgeSource:String,
  cartridgeIR:String,
  downloads:Float,
  plays:Float,
  likes:Int,
  ratingAvg:Float,
  ratingCount:Int,
  isPublished:Bool,
  isPublic:Bool,
  createdAt:String,
  updatedAt:String,
  featured:Bool,
  featuredAt:String,
}

// ═══════════════════════════════════════════════════════════════
// A transaction — someone bought a cartridge
// ═══════════════════════════════════════════════════════════════

typedef Transaction = {
  id:String,
  buyerId:String,
  sellerId:String,
  cartridgeId:String,
  cartridgeSlug:String,
  pricingModel:PricingModel,
  grossAmountCents:Float,
  platformFeeCents:Float,
  communityFeeCents:Float,
  creatorPayoutCents:Float,
  purchasedAt:String,
  refunded:Bool,
  refundedAt:String,
}

// ═══════════════════════════════════════════════════════════════
// Review / rating
// ═══════════════════════════════════════════════════════════════

typedef Review = {
  id:String,
  cartridgeId:String,
  userId:String,
  userName:String,
  rating:Int,
  body:String,
  helpful:Int,
  createdAt:String,
  editedAt:String,
}
