# Cerebras Generative Cartridge Engine

## Why

The product is not the compiler — the product is the **cartridge you can play**. Currently cartridges are written by hand in the DSL. That's the practice surface (good for us), but the **sellable surface** is: describe a game in plain English → a working cartridge runs in the VM. Cerebras AI generates the cartridge DSL from natural language. The 64-bit VM executes it deterministically. The marketplace sells it.

Without generative AI, every cartridge is a hand-authored document — one author, one cartridge, one day. With Cerebras, one natural language prompt → one cartridge → one marketplace listing → infinite shelf.

## What Changes

- New `src/generator/CerebrasClient.hx` — Cerebras API client (BYOK, local-first)
- New `src/generator/CartridgeGenerator.hx` — prompt → DSL → IR validation → refusal
- New `src/generator/PromptGrammar.hx` — closed grammar sent to Cerebras as context (token seam, node kinds, opcodes)
- New `src/generator/GeneratedCartridge.hx` — wrapper for AI-generated cartridge with provenance
- New `www/generator.html` — the generative studio UI (prompt → preview → refine → publish)
- New `www/js/generator.js` — frontend wiring for the generative studio
- Integration with `Main64.hx` — expose `window.haxeGenerate(prompt)` alongside `window.haxeCompile64(source)`
- Integration with `ecosystem/CartridgeStorefront.hx` — generated cartridges flow directly to marketplace

## Capabilities

1. User types a natural language description of a game
2. System sends prompt + grammar context to Cerebras API
3. Cerebras generates valid cartridge DSL source
4. System tokenizes → parses → IR (full pipeline validation)
5. If IR is valid: layout resolve → emit → VM → canvas (instant preview)
6. If IR is invalid: refusal with specific rule broken, sent back to Cerebras for repair
7. User refines: "make the player red", "add three enemies", "score goes up by 10"
8. User publishes: cartridge flows to marketplace with auto-generated metadata

## Non-Goals

- No visual drag-and-drop cartridge editor (that's the Haxe tree's job in Valoric)
- No training/fine-tuning Cerebras (prompt-only, grammar-constrained)
- No multi-player or networked cartridges (single-player only)
- No audio synthesis (audio is a future change)
- No 32-bit VM integration (64-bit only)

## Decision Dependencies

- 64-bit pipeline is the shipping target (`build64.hxml`, `Main64.hx`)
- Cerebras API key is BYOK (stored in browser localStorage, never server-side)
- The closed grammar constrains generation — Cerebras cannot invent node kinds, opcodes, or token values
- Refusal is specific: every rejection names the broken rule and the token/line

## Cerebras Integration Details

- API: Cerebras Inference API (https://api.cerebras.ai)
- Model: llama3.1-70b (default), user-selectable
- Prompt structure: system prompt (grammar context) + user prompt (game description) + repair prompt (refusal context)
- Temperature: 0.1 (deterministic generation, low creativity)
- Max tokens: 2048 (cartridge DSL is compact)
- Retry: 3 attempts with repair feedback before refusal

## LevelsIO Fit

LevelsIO sells tiny, opinionated, pixel-perfect games. The generative engine must produce:
- Constrained output (closed grammar, no creative freedom in structure)
- Pixel-perfect rendering (integer-only, no sub-pixel drift)
- Deterministic execution (same prompt → same cartridge, always)
- Opinionated identity (pico-8 palette, 256×240, retro aesthetic)

The generative engine is the **factory**. The marketplace is the **storefront**. The VM is the **console**. The product is the **cartridge**.
