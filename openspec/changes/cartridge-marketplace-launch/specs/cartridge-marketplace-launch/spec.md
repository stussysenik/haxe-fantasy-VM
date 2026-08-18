# Spec: Cartridge Marketplace Launch

## ADDED Requirements

### Requirement: Marketplace Browse
SHALL the marketplace display cartridges in featured, trending, and category views.

#### Scenario: Featured listings
- GIVEN at least one published cartridge with `featured: true`
- WHEN the user opens the storefront
- THEN the featured section shows the featured cartridge with title, thumbnail, price, rating, creator

#### Scenario: Trending listings
- GIVEN multiple published cartridges with varying play counts
- WHEN the user views the trending section
- THEN cartridges are sorted by play count descending

#### Scenario: Category filter
- GIVEN published cartridges in different categories
- WHEN the user selects "Arcade" from the category sidebar
- THEN only cartridges with category `Arcade` are shown

#### Scenario: Search
- GIVEN a cartridge titled "Pixel Jumper"
- WHEN the user searches for "pixel"
- THEN "Pixel Jumper" appears in the search results

#### Scenario: Price filter
- GIVEN free and paid cartridges
- WHEN the user selects "Free" from the price filter
- THEN only cartridges with `priceCents: 0` are shown

### Requirement: Cartridge Player
SHALL a player load and run a cartridge on the dedicated player page.

#### Scenario: Load cartridge by ID
- GIVEN a published cartridge with ID "cart-123"
- WHEN the user opens `/cartridge-player.html?id=cart-123`
- THEN the cartridge source is fetched, compiled, loaded into VM64, and rendered on canvas

#### Scenario: Input handling
- GIVEN a running cartridge that uses arrow key input
- WHEN the user presses the right arrow key
- THEN `host.btn("right")` returns true and the cartridge responds

#### Scenario: Pause and restart
- GIVEN a running cartridge in the player
- WHEN the user clicks "Pause"
- THEN the VM halts execution and the canvas stops updating

#### Scenario: Restart
- GIVEN a paused cartridge
- WHEN the user clicks "Restart"
- THEN the cartridge reloads from scratch and begins executing

#### Scenario: Fullscreen
- GIVEN a cartridge running in the player
- WHEN the user clicks "Fullscreen"
- THEN the canvas expands to fill the viewport while maintaining integer scale

### Requirement: Purchase Flow
SHALL a player be able to purchase a paid cartridge.

#### Scenario: Purchase paid cartridge
- GIVEN a cartridge priced at $2.99 (298 cents) and a player with sufficient funds
- WHEN the user clicks "Buy" and confirms
- THEN a transaction is recorded, the creator's revenue is updated, and the cartridge is added to the user's library

#### Scenario: Revenue split calculated
- GIVEN a Pro creator's cartridge sold for $2.99
- WHEN the purchase completes
- THEN the revenue split is `{ creator: 208, platform: 59, community: 31 }` (70/20/10 for Pro tier)

#### Scenario: Free cartridge no purchase needed
- GIVEN a cartridge priced at $0
- WHEN the user clicks "Play"
- THEN the cartridge loads immediately without purchase

#### Scenario: Already owned cartridge
- GIVEN a user who has already purchased a cartridge
- WHEN they navigate to the cartridge page
- THEN the button shows "Play" instead of "Buy"

### Requirement: Creator Dashboard
SHALL a creator view their profile, cartridges, and analytics.

#### Scenario: View profile
- GIVEN a creator with profile "creator-a"
- WHEN the creator opens the dashboard
- THEN their display name, avatar, tier, join date, and badges are shown

#### Scenario: View cartridges
- GIVEN a creator with 3 published cartridges
- WHEN the creator opens the dashboard
- THEN all 3 cartridges are listed with play count and edit button

#### Scenario: View analytics
- GIVEN a creator with cartridges that have 1000 total downloads
- WHEN the creator opens the dashboard
- THEN the overview shows total downloads, plays, revenue, and average rating

#### Scenario: Edit profile
- GIVEN a creator on the dashboard
- WHEN the creator edits their display name and saves
- THEN the profile is updated and the new name is shown

#### Scenario: Upgrade membership
- GIVEN a Free tier creator
- WHEN the creator clicks "Upgrade to Pro"
- THEN the membership tier changes to Pro and new capabilities unlock

### Requirement: Badge System
SHALL creators earn badges based on their activity.

#### Scenario: First cartridge badge
- GIVEN a creator publishes their first cartridge
- THEN they receive the `FirstCartridge` badge

#### Scenario: 100 plays badge
- GIVEN a creator's total plays reach 100
- THEN they receive the `HundredPlays` badge

#### Scenario: Revenue milestone badge
- GIVEN a creator's total revenue reaches $100 (10000 cents)
- THEN they receive the `RevenueHundred` badge

#### Scenario: Badge display
- GIVEN a creator with 5 badges
- WHEN viewing their profile or dashboard
- THEN all 5 badges are displayed with their icon

### Requirement: Community Fund
SHALL a percentage of every sale go to a community fund.

#### Scenario: Community fund accumulates
- GIVEN 10 cartridges sold at $2.99 each by Pro creators
- WHEN all purchases complete
- THEN the community fund balance is at least 10% of total gross (≈ $2.99)

#### Scenario: Fund balance visible
- GIVEN a community fund with accumulated balance
- WHEN viewing the marketplace footer
- THEN the community fund balance is displayed

### Requirement: Face Law Compliance
SHALL the marketplace render as a curated, opinionated store.

#### Scenario: Pixel-perfect thumbnails
- GIVEN a cartridge with a 256×240 resolution
- WHEN the thumbnail is displayed on the storefront
- THEN it renders at integer scale (2× = 512×480) with no distortion

#### Scenario: No broken cartridges
- GIVEN a cartridge that fails IR validation
- WHEN a creator attempts to publish it
- THEN publication is refused with the specific validation error

#### Scenario: Token-only styling
- GIVEN any marketplace page
- WHEN inspected for colors and sizes
- THEN all values resolve from the closed token set (no hex literals, no raw px)

#### Scenario: Deterministic rendering
- GIVEN the same cartridge loaded twice
- WHEN rendered in the player
- THEN both renders produce byte-identical frames

### Requirement: 64-bit VM Execution in Player
SHALL the cartridge player use the 64-bit VM.

#### Scenario: VM64 execution
- GIVEN a cartridge in the player
- WHEN the cartridge runs
- THEN the 64-bit VM (`VM64`) executes the bytecode via `Canvas2DHost64`

#### Scenario: Camera support
- GIVEN a cartridge with a camera offset
- WHEN rendered in the player
- THEN the camera offset is applied to all draw calls

#### Scenario: Input via HostAPI64
- GIVEN a cartridge running in the player
- WHEN the user presses a key
- THEN the input is routed through `HostAPI64.btn()` / `HostAPI64.keyDown()`
