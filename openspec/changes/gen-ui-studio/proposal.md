# Generative UI Studio — Layout-First Cartridge Authoring

## Why

The layout engine is the moat. It transforms IR layout nodes into absolute pixel positions using a flex-inspired integer-only algorithm. Right now it's hidden behind the cartridge DSL — authors must hand-write layout IR. The **gen UI studio** makes the layout engine a visual, interactive surface: drag, drop, resize, align — and the IR is generated from the visual manipulation. Every pixel is still described in IR (compiler-first), but the authoring surface is visual, not textual.

This is the **practice surface** made into a product. LevelsIO sells the opinionated constraints. The gen UI studio is where those constraints become visible, tangible, and interactive.

## What Changes

- New `src/layout/LayoutEditor.hx` — visual layout editor that generates IR from visual manipulation
- New `src/layout/LayoutSerializer.hx` — serialize/deserialize layout IR to/from JSON (for save/load)
- New `www/studio.html` — the gen UI studio (visual layout editor)
- New `www/js/studio.js` — frontend wiring for the studio
- New `www/css/studio.css` — token-resolved styling
- Integration with `Main64.hx` — expose `window.haxeLayoutEditor()` for studio mode
- Layout validation feedback in real-time (constraint violations shown visually)

## Capabilities

1. User opens the gen UI studio in the browser
2. A blank 256×240 canvas is shown with a layer panel
3. User drags to create layout containers (row, column, stack, grid)
4. User adds children: sprites, text, tilemaps — each gets a layout box
5. User resizes, repositions, aligns — all changes update the IR in real-time
6. The IR compiles to bytecode and runs in the 64-bit VM — instant preview
7. User can switch between visual and text (DSL) views — both edit the same IR
8. User saves the cartridge (serializes IR to JSON, stores in localStorage or publishes)
9. Layout constraints are enforced visually: no float positions, no out-of-bounds, no invalid sizes

## Non-Goals

- No freeform pixel painting (this is layout, not pixel art)
- No animation timeline (future change)
- No 32-bit VM support (64-bit only)
- No audio editing (future change)
- No visual sprite sheet editor (sprites are represented as colored rects in the studio)

## LevelsIO Fit

The gen UI studio embodies what LevelsIO sells:
- **Opinionated constraints**: the layout engine refuses float positions, enforces integer grid
- **Pixel-perfect**: every position is exact, no sub-pixel drift
- **Deterministic**: same layout → same pixels, always
- **Visible constraints**: the studio shows the author exactly what the layout engine sees
- **Tiny surface**: one canvas, one layer panel, one property inspector — 60/30/10 split
