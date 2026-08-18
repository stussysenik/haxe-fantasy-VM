# Technical Design — Cartridge Marketplace Launch

## Architecture

```
www/
  storefront.html          # Marketplace browse/search
  js/storefront.js         # Frontend wiring
  css/storefront.css       # Token-resolved styling
  creator-dashboard.html   # Creator profile + analytics
  js/creator-dashboard.js  # Frontend wiring
  cartridge-player.html    # Standalone cartridge player
  js/cartridge-player.js   # Player wiring
  vm64.js                  # Compiled 64-bit VM

src/ecosystem/
  CartridgeStorefront.hx   # Marketplace API (exists, needs JS exposure)
  Membership.hx            # Tier capabilities (exists, needs JS exposure)
  Creator.hx               # Creator profiles (exists, needs JS exposure)
  Revenue.hx               # Revenue engine (exists, needs JS exposure)
```

## Storefront UI (www/storefront.html)

### Layout (60/30/10)

```
┌─────────────────────────────────────────────────────────────────┐
│  GenConsole | Search...        | [Pro] [Studio] [Enterprise]   │ ← 10: header
├───────────────────────────────────────┬─────────────────────────┤
│                                       │  Categories             │
│  Featured                             │  ─────────────────────  │
│  ┌─────────────────────────────────┐  │  ■ Arcade              │
│  │  Pixel Jumper                   │  │  □ Puzzle              │
│  │  [Play] $2.99 ★4.5             │  │  □ Platformer          │
│  │  by creator-a | 1.2K plays      │  │  □ RPG                 │
│  └─────────────────────────────────┘  │  □ Shooter             │
│                                       │  □ Simulation          │
│  Trending This Week                   │  □ Strategy            │
│  ┌──────┐ ┌──────┐ ┌──────┐          │  □ Educational         │
│  │Game A│ │Game B│ │Game C│          │  □ Art                 │
│  │$1.99 │ │ FREE │ │$4.99 │          │  □ Music               │
│  │★4.2  │ │★4.8  │ │★3.9  │          │  □ Tool                │
│  └──────┘ └──────┘ └──────┘          │  □ Demo                │
│                                       │                         │
│  All Cartridges                       │  Sort: [Newest ▼]       │
│  [Grid of cartridges...]              │  Price: [All ▼]         │
│                                       │                         │
├───────────────────────────────────────┴─────────────────────────┤
│  © GenConsole | Terms | Privacy | Community Fund                │ ← 10: footer
└─────────────────────────────────────────────────────────────────┘
         ↑ 60: main content              ↑ 30: sidebar
```

### Cartridge Card

Each cartridge listing shows:
- Thumbnail (512×480 screenshot from VM render)
- Title
- Price (or "FREE")
- Rating (stars + count)
- Creator name
- Play count
- "Play" button (always visible)
- "Buy" button (if paid and not owned)

## Cartridge Player (www/cartridge-player.html)

### Layout

```
┌─────────────────────────────────────────────────────────────────┐
│  ← Back to Store | Pixel Jumper | by creator-a | ★4.5          │ ← 10: header
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│                                                                 │
│              Canvas (256×240 @ 2× = 512×480)                   │
│              The cartridge runs here                            │
│              64-bit VM + Canvas2DHost64                         │
│                                                                 │
│                                                                 │
│                                                                 │
├─────────────────────────────────────────────────────────────────┤
│  [▶ Play] [↻ Restart] [⛶ Fullscreen] | Plays: 1,234          │ ← 10: controls
└─────────────────────────────────────────────────────────────────┘
```

### Player Features
- Runs the 64-bit VM (`VM64`) with `Canvas2DHost64`
- Keyboard input (arrow keys, WASD, Z/X, Space, Shift, Escape)
- Mouse input (for cartridges that use mouse)
- Play/Pause/Restart controls
- Fullscale mode (integer scale: 1×, 2×, 3×)
- Share link (URL with cartridge ID)

## Creator Dashboard (www/creator-dashboard.html)

### Layout

```
┌─────────────────────────────────────────────────────────────────┐
│  ← Back to Store | Creator Dashboard | Pro Member               │ ← 10: header
├───────────────────────────────────────┬─────────────────────────┤
│                                       │  Profile                │
│  Overview                             │  ─────────────────────  │
│  ┌──────────┐ ┌──────────┐            │  [Avatar]               │
│  │Downloads │ │  Plays   │            │  creator-a              │
│  │  1,234   │ │  5,678   │            │  Pro since 2026         │
│  └──────────┘ └──────────┘            │  3 cartridges           │
│  ┌──────────┐ ┌──────────┐            │  Badges: 🏆 ⭐ 💰       │
│  │ Revenue  │ │  Rating  │            │                         │
│  │ $123.45  │ │  ★4.5    │            │  [Edit Profile]          │
│  └──────────┘ └──────────┘            │                         │
│                                       │  Membership             │
│  My Cartridges                        │  ─────────────────────  │
│  ┌─────────────────────────────────┐  │  Tier: Pro ($9.99/mo)   │
│  │ Pixel Jumper | 500 plays | Edit │  │  Revenue: 70/20/10      │
│  │ Space Shooter | 300 plays | Edit│  │  [Upgrade to Studio]     │
│  │ Puzzle Box | 100 plays | Edit   │  │                         │
│  └─────────────────────────────────┘  │  Uploads Left: 7/10     │
│                                       │                         │
│  [+ New Cartridge]                    │                         │
├───────────────────────────────────────┴─────────────────────────┤
│  Analytics | Revenue | Settings                                  │ ← 10: tabs
└─────────────────────────────────────────────────────────────────┘
```

## Integration with Main64.hx

```haxe
// In Main64.hx boot():
untyped window.haxeMarketplace = {
  storefront: storefront,
  creators: creatorSystem,
  revenue: revenueEngine,
  membership: MembershipTools,
};

// Expose purchase flow
untyped window.haxePurchase = purchaseCartridge;

// Expose cartridge loading for player page
untyped window.haxeLoadCartridge = loadCartridgeForPlayer;
```

## Local-First Data Model

All data stored in browser localStorage:
- `genconsole_cartridges` — published cartridges (JSON)
- `genconsole_creators` — creator profiles (JSON)
- `genconsole_memberships` — membership state (JSON)
- `genconsole_purchases` — purchase history (JSON)
- `genconsole_api_key` — Cerebras API key (string)

Future change: replace localStorage with SQLite backend (PHP) for multi-device sync.

## Revenue Split Flow

1. Player buys cartridge for $2.99 (298 cents)
2. System looks up creator's membership tier
3. `Revenue.calculateSplit(298, Pro)` → `{ creator: 208, platform: 59, community: 31 }`
4. Transaction recorded in localStorage
5. Creator's `totalRevenue` updated
6. Community fund balance updated

## Purchase Flow (Simulated)

```javascript
function purchaseCartridge(cartridgeId) {
  const listing = storefront.getListing(cartridgeId);
  const creator = creators.getProfile(listing.creatorId);
  const split = revenue.calculateSplit(
    Int64.ofInt(listing.priceCents),
    creator.tier
  );
  
  // Record transaction
  const tx = storefront.purchase(currentUserId, cartridgeId, creator.tier);
  
  // Update creator stats
  creators.recordStats(
    listing.creatorId,
    Int64.ofInt(1),  // download
    Int64.ofInt(0),  // play (separate)
    split.creator,
    0  // likes
  );
  
  // Grant access
  localStorage.setItem(`purchased_${cartridgeId}`, 'true');
  
  return tx;
}
```

## Membership Tier Gating

| Feature | Free | Pro | Studio | Enterprise |
|---------|------|-----|--------|------------|
| Browse marketplace | ✅ | ✅ | ✅ | ✅ |
| Play free cartridges | ✅ | ✅ | ✅ | ✅ |
| Play paid cartridges | Buy | Buy | Buy | Buy |
| Publish cartridges | ❌ | ✅ | ✅ | ✅ |
| Set custom price | ❌ | ✅ | ✅ | ✅ |
| Custom branding | ❌ | ❌ | ✅ | ✅ |
| Team seats | 1 | 1 | 10 | 999 |
| Revenue split | N/A | 70% | 85% | 95% |
| Monthly uploads | 0 | 10 | 999 | 99999 |
| Analytics | ❌ | ✅ | ✅ | ✅ |
| Priority listing | ❌ | ❌ | ✅ | ✅ |
| Custom domain | ❌ | ❌ | ✅ | ✅ |
