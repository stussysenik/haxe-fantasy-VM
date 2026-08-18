/**
 * ecosystem/Creator.hx — Creator profiles and analytics.
 *
 * A creator is a user who publishes cartridges. Their profile includes:
 *   - Display name, bio, avatar
 *   - Membership tier
 *   - Published cartridges
 *   - Revenue stats
 *   - Follower count
 *   - Verified badge
 *
 * The creator profile is also an IR document — it compiles to a
 * storefront page the same way a cartridge compiles to a canvas.
 */
package ecosystem;

import ecosystem.MembershipTier;

// ═══════════════════════════════════════════════════════════════
// Creator profile
// ═══════════════════════════════════════════════════════════════

typedef CreatorProfile = {
  id:String,
  userId:String,
  displayName:String,
  slug:String,
  bio:String,
  avatarUrl:String,
  websiteUrl:String,
  twitterHandle:String,
  githubHandle:String,
  tier:MembershipTier,
  isVerified:Bool,
  featuredCartridgeId:String,
  followerCount:Int,
  followingCount:Int,
  joinedAt:String,
  lastActiveAt:String,
  totalDownloads:Float,
  totalPlays:Float,
  totalRevenue:Float,
  totalLikes:Int,
  cartridgeCount:Int,
  badges:Array<CreatorBadge>,
}

// ═══════════════════════════════════════════════════════════════
// Creator badges — achievements
// ═══════════════════════════════════════════════════════════════

enum CreatorBadge {
  FirstCartridge;          // Published first cartridge
  HundredPlays;            // 100 total plays
  ThousandPlays;           // 1,000 total plays
  TenThousandPlays;        // 10,000 total plays
  HundredDownloads;        // 100 downloads
  ThousandDownloads;       // 1,000 downloads;
  FiveStarReview;          // Received a 5-star review;
  RevenueFirst;            // First dollar earned;
  RevenueHundred;          // $100 earned;
  RevenueThousand;         // $1,000 earned;
  RevenueTenThousand;      // $10,000 earned;
  CommunityFavorite;       // 50+ likes on a cartridge;
  Prolific;                // 10+ cartridges published;
  Veteran;                 // 1+ year on platform;
  Featured;                // Featured by staff;
  Verified;                // Identity verified;
}

// ═══════════════════════════════════════════════════════════════
// Creator analytics — time-series data
// ═══════════════════════════════════════════════════════════════

typedef DailyStats = {
  date:String,
  downloads:Float,
  plays:Float,
  likes:Int,
  revenue:Float,
  uniquePlayers:Int,
}

typedef CreatorAnalytics = {
  creatorId:String,
  dailyStats:Array<DailyStats>,
  topCartridges:Array<{ slug:String, plays:Float, revenue:Float }>,
  playerRetention:Array<Float>,  // Day 1, 3, 7, 30 retention %
  avgSessionMinutes:Float,
  peakConcurrentPlayers:Int,
}

// ═══════════════════════════════════════════════════════════════
// Creator — profile management
// ═══════════════════════════════════════════════════════════════

class Creator {
  var profiles:Map<String, CreatorProfile>;
  var analytics:Map<String, CreatorAnalytics>;

  public function new() {
    this.profiles = new Map();
    this.analytics = new Map();
  }

  /**
   * Create a new creator profile.
   */
  public function createProfile(
    userId:String,
    displayName:String,
    tier:MembershipTier = Free
  ):CreatorProfile {
    var profile:CreatorProfile = {
      id: generateId(),
      userId: userId,
      displayName: displayName,
      slug: slugify(displayName),
      bio: "",
      avatarUrl: "",
      websiteUrl: "",
      twitterHandle: "",
      githubHandle: "",
      tier: tier,
      isVerified: false,
      featuredCartridgeId: null,
      followerCount: 0,
      followingCount: 0,
      joinedAt: nowISO(),
      lastActiveAt: nowISO(),
      totalDownloads: 0,
      totalPlays: 0,
      totalRevenue: 0,
      totalLikes: 0,
      cartridgeCount: 0,
      badges: [],
    };

    profiles.set(userId, profile);
    return profile;
  }

  /**
   * Get a creator profile by user ID.
   */
  public function getProfile(userId:String):CreatorProfile {
    return profiles.exists(userId) ? profiles.get(userId) : null;
  }

  /**
   * Get a creator profile by slug.
   */
  public function getProfileBySlug(slug:String):CreatorProfile {
    for (p in profiles) {
      if (p.slug == slug) return p;
    }
    return null;
  }

  /**
   * Update profile fields.
   */
  public function updateProfile(
    userId:String,
    updates:PartialProfile
  ):CreatorProfile {
    var profile = getProfile(userId);
    if (profile == null) return null;

    if (updates.displayName != null) profile.displayName = updates.displayName;
    if (updates.bio != null) profile.bio = updates.bio;
    if (updates.avatarUrl != null) profile.avatarUrl = updates.avatarUrl;
    if (updates.websiteUrl != null) profile.websiteUrl = updates.websiteUrl;
    if (updates.twitterHandle != null) profile.twitterHandle = updates.twitterHandle;
    if (updates.githubHandle != null) profile.githubHandle = updates.githubHandle;
    if (updates.featuredCartridgeId != null) profile.featuredCartridgeId = updates.featuredCartridgeId;

    profile.lastActiveAt = nowISO();
    profiles.set(userId, profile);
    return profile;
  }

  /**
   * Upgrade membership tier.
   */
  public function upgradeTier(userId:String, newTier:MembershipTier):CreatorProfile {
    var profile = getProfile(userId);
    if (profile == null) return null;
    profile.tier = newTier;
    profiles.set(userId, profile);
    return profile;
  }

  /**
   * Update stats after a cartridge event.
   */
  public function recordStats(
    userId:String,
    downloadsDelta:Float,
    playsDelta:Float,
    revenueDelta:Float,
    likesDelta:Int
  ):Void {
    var profile = getProfile(userId);
    if (profile == null) return;

    profile.totalDownloads = profile.totalDownloads + downloadsDelta;
    profile.totalPlays = profile.totalPlays + playsDelta;
    profile.totalRevenue = profile.totalRevenue + revenueDelta;
    profile.totalLikes += likesDelta;

    // Check for new badges
    checkBadges(profile);
    profiles.set(userId, profile);
  }

  /**
   * Check and award badges based on stats.
   */
  function checkBadges(profile:CreatorProfile):Void {
    var badges = profile.badges;

    // FirstCartridge
    if (profile.cartridgeCount >= 1 && !containsBadge(badges, FirstCartridge)) {
      badges.push(FirstCartridge);
    }

    // Play milestones
    if ((profile.totalPlays > 100 ? 1 : (profile.totalPlays < 100 ? -1 : 0)) >= 0 && !containsBadge(badges, HundredPlays)) {
      badges.push(HundredPlays);
    }
    if ((profile.totalPlays > 1000 ? 1 : (profile.totalPlays < 1000 ? -1 : 0)) >= 0 && !containsBadge(badges, ThousandPlays)) {
      badges.push(ThousandPlays);
    }
    if ((profile.totalPlays > 10000 ? 1 : (profile.totalPlays < 10000 ? -1 : 0)) >= 0 && !containsBadge(badges, TenThousandPlays)) {
      badges.push(TenThousandPlays);
    }

    // Download milestones
    if ((profile.totalDownloads > 100 ? 1 : (profile.totalDownloads < 100 ? -1 : 0)) >= 0 && !containsBadge(badges, HundredDownloads)) {
      badges.push(HundredDownloads);
    }
    if ((profile.totalDownloads > 1000 ? 1 : (profile.totalDownloads < 1000 ? -1 : 0)) >= 0 && !containsBadge(badges, ThousandDownloads)) {
      badges.push(ThousandDownloads);
    }

    // Revenue milestones
    if ((profile.totalRevenue > 100 ? 1 : (profile.totalRevenue < 100 ? -1 : 0)) >= 0 && !containsBadge(badges, RevenueFirst)) {
      badges.push(RevenueFirst);
    }
    if ((profile.totalRevenue > 10000 ? 1 : (profile.totalRevenue < 10000 ? -1 : 0)) >= 0 && !containsBadge(badges, RevenueHundred)) {
      badges.push(RevenueHundred);
    }
    if ((profile.totalRevenue > 100000 ? 1 : (profile.totalRevenue < 100000 ? -1 : 0)) >= 0 && !containsBadge(badges, RevenueThousand)) {
      badges.push(RevenueThousand);
    }

    // Prolific
    if (profile.cartridgeCount >= 10 && !containsBadge(badges, Prolific)) {
      badges.push(Prolific);
    }

    profile.badges = badges;
  }

  function containsBadge(badges:Array<CreatorBadge>, badge:CreatorBadge):Bool {
    for (b in badges) {
      if (Type.enumEq(b, badge)) return true;
    }
    return false;
  }

  /**
   * Get top creators by downloads.
   */
  public function getTopCreators(limit:Int = 20):Array<CreatorProfile> {
    var all = [];
    for (p in profiles) all.push(p);
    all.sort(function(a, b) return (b.totalDownloads > a.totalDownloads ? 1 : (b.totalDownloads < a.totalDownloads ? -1 : 0)));
    return all.slice(0, limit);
  }

  /**
   * Get top creators by revenue.
   */
  public function getTopCreatorsByRevenue(limit:Int = 20):Array<CreatorProfile> {
    var all = [];
    for (p in profiles) all.push(p);
    all.sort(function(a, b) return (b.totalRevenue > a.totalRevenue ? 1 : (b.totalRevenue < a.totalRevenue ? -1 : 0)));
    return all.slice(0, limit);
  }

  /**
   * Follow a creator.
   */
  public function follow(followerId:String, targetId:String):Void {
    var target = getProfile(targetId);
    if (target != null) {
      target.followerCount++;
      profiles.set(targetId, target);
    }
  }

  /**
   * Unfollow a creator.
   */
  public function unfollow(followerId:String, targetId:String):Void {
    var target = getProfile(targetId);
    if (target != null && target.followerCount > 0) {
      target.followerCount--;
      profiles.set(targetId, target);
    }
  }

  // ═══════════════════════════════════════════
  // Helpers
  // ═══════════════════════════════════════════

  static function slugify(name:String):String {
    var r = ~/[\W_]+/g;
    return r.replace(name.toLowerCase(), "-");
  }

  static function generateId():String {
    return Std.string(Date.now().getTime()) + "-" + Std.random(99999);
  }

  static function nowISO():String {
    return Date.now().toString();
  }
}

// Partial update type
typedef PartialProfile = {
  ?displayName:String,
  ?bio:String,
  ?avatarUrl:String,
  ?websiteUrl:String,
  ?twitterHandle:String,
  ?githubHandle:String,
  ?featuredCartridgeId:String,
}
