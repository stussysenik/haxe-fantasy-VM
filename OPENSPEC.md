# OpenSpec — GenConsole 64-bit

> **Thesis:** A 64-bit generative game console built compiler-first. Every pixel descends from a typed IR. Cerebras AI generates cartridges from natural language. The marketplace sells them. The gen UI studio is the practice surface.

---

## Active Changes

| Change | Status | Purpose |
|--------|--------|---------|
| [cerebras-gen-cartridge](openspec/changes/cerebras-gen-cartridge/) | Draft | Cerebras AI generates cartridges from natural language |
| [gen-ui-studio](openspec/changes/gen-ui-studio/) | Draft | Visual layout editor — the gen UI practice surface |
| [cartridge-marketplace-launch](openspec/changes/cartridge-marketplace-launch/) | Draft | Marketplace where cartridges are sold |
| [generation-refusal-loop](openspec/changes/generation-refusal-loop/) | Draft | Named-rule refusal feedback into the register — one regeneration attempt |

---

## Architecture

```
Natural Language → [Cerebras] → Cartridge DSL → Tokenize → Parse → IR
                                                                    ↓
                                                              Layout Engine
                                                                    ↓
                                                           ResolvedCartridge
                                                                    ↓
                                                                Emitter64
                                                                    ↓
                                                           64-bit Bytecode
                                                                    ↓
                                                                  VM64
                                                                    ↓
                                                          HostAPI64 → Canvas
```

### Three Surfaces

| Surface | User | Purpose |
|---------|------|---------|
| **Generator** | Creator | Describe a game → Cerebras generates cartridge → preview → publish |
| **Studio** | Author | Visual layout editor → IR → preview → save/publish |
| **Marketplace** | Player | Browse → search → play → buy |

---

## What LevelsIO Would Sell

1. **Opinionated constraints** — closed token set, integer-only layout, deterministic rendering
2. **Pixel-perfect output** — no sub-pixel drift, no anti-aliasing, exact pixels
3. **Generative speed** — one prompt → one cartridge, in seconds
4. **Tiny surface** — 256×240, pico-7 palette, retro aesthetic
5. **Creator-first economics** — 70-95% revenue to creators, community fund
6. **Curated marketplace** — quality over quantity, every cartridge validated

---

## Token Law (Closed Set, Every Surface)

- **12 colors**: bg, surface, surface2, border, borderStrong, text, textDim, textFaint, accent, accentHover, accentPressed, danger
- **6 type sizes**: display 28, title 20, heading 15, body 13, label 12, caption 11
- **9 spacing values**: 2, 4, 8, 12, 16, 24, 32, 48, 64
- **5 radii**: control 6, card 8, panel 12, dialog 16, pill 999
- **5 motion durations**: instant 0, fast 100, base 200, slow 400, deliberate 800

A hex literal, a px literal, or a color outside this set is a defect.

---

## Build

```bash
haxe build64.hxml    # → www/vm64.js (shipping artifact)
haxe build.hxml      # → www/vm.js (32-bit reference)
haxe test.hxml       # → www/test.js (all tests)
```

---

## Refusal List

- `untyped` in VM dispatch
- Floats in layout
- Hex literals in component code
- Px literals outside the token seam
- `null` in VM state (use `VNull`)
- `default` branches in exhaustive switches
- Any pixel not described in IR
- A cartridge that invents values at render time

---

*Built to practice generative UI. Not a toy — a gym. Not a demo — a product.*
