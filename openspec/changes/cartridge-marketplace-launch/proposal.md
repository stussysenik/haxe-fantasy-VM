# Cartridge Marketplace Launch — The Storefront

## Why

The product is the cartridge you can play. The marketplace is where cartridges are sold. Without a marketplace, the VM is a practice substrate with no distribution. With a marketplace, every generated or hand-authored cartridge becomes a sellable product.

This change takes the existing `ecosystem/CartridgeStorefront.hx`, `ecosystem/Membership.hx`, `ecosystem/Creator.hx`, and `ecosystem/Revenue.hx` and wires them into a functioning marketplace UI. The ecosystem code exists. What's missing is the frontend that players and creators actually use.

## What Changes

- New `www/storefront.html` — the marketplace UI (browse, search, play, buy)
- New `www/js/storefront.js` — frontend wiring for the marketplace
- New `www/css/storefront.css` — token-resolved styling
- New `www/creator-dashboard.html` — creator profile, analytics, cartridge management
- New `www/js/creator-dashboard.js` — frontend wiring for creator dashboard
- New `www/cartridge-player.html` — standalone cartridge player (embed-friendly)
- New `www/js/cartridge-player.js` — player wiring (runs VM64, handles input)
- Integration with `Main64.hx` — expose marketplace API to JS
- Integration with `Membership.hx` — tier-gated features
- Integration with `Revenue.hx` — purchase flow, revenue splits
- Integration with `Creator.hx` — profile management, badge display

## Capabilities

1. Player browses the marketplace (featured, trending, category, search)
2. Player previews a cartridge (screenshot + description + rating)
3. Player clicks "Play" → cartridge loads in the 64-bit VM → runs on canvas
4. Player buys a cartridge (if paid) → revenue split calculated → creator paid
5. Creator publishes a cartridge → marketplace listing created
6. Creator views dashboard → analytics (downloads, plays, revenue, badges)
7. Creator manages cartridges (edit, unpublish, set pricing)
8. Membership tier gates what creators can do (Free/Pro/Studio/Enterprise)

## Non-Goals

- No real payment processing (Stripe integration is a future change — for now, purchases are simulated)
- No user authentication system (local-first: creator profiles stored in localStorage, future change adds accounts)
- No multiplayer or social features (future change)
- No review moderation (future change)
- No search backend (in-memory search over listings, future change adds SQLite)

## LevelsIO Fit

The marketplace must embody what LevelsIO sells:
- **Curated, not infinite**: quality over quantity. Every listing must pass validation.
- **Pixel-perfect preview**: the cartridge player renders at integer scale, no distortion
- **Opinionated categories**: the 12 closed categories (Arcade, Puzzle, Platformer, RPG, Shooter, Simulation, Strategy, Educational, Art, Music, Tool, Demo)
- **Creator-first**: revenue splits favor creators (70-95% depending on tier)
- **Community fund**: a percentage of every sale goes to a community fund (grants, events, infrastructure)
