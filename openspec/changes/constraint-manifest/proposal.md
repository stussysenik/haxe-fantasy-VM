# Constraint Manifest — The Register the Creator Sets

## Why

GenConsole's defensible core is the design constraint as a **typed, enforceable artifact**:
the creator sets the register (palette, type scale, spacing grid), and cartridges may only
express designs inside it. A generated cartridge that violates the manifest is refused with
the specific rule broken. Today the token seam exists (`Token.hx`) but nothing enforces it —
a cartridge can use any hex color, any size, any spacing. This change makes the constraint
a first-class IR citizen: embedded in the cartridge DSL, validated by a named-rule refusal
gate. Storefront taxonomy by register is a later consumer; this change is the contract itself.

## What Changes

- New `ConstraintManifest` IR type (sealed composition: palette preset, type scale, spacing step).
- `(constraints ...)` block in the cartridge DSL, parsed by the existing Parser.
- New `ConstraintValidator` producing `Array<ConstraintRefusal>` — `{ rule, detail }` pairs
  naming the broken rule and the offending value.
- `window.haxeValidate64` exposure on the 64-bit entry point (API only — compileSource is
  not wired to refuse yet; the generator change consumes the refusal loop).
- Test suite: compliant cartridges pass; each rule refuses with the rule named.

## Capabilities (verified)

- Given a cartridge and manifest, the validator returns every refusal — zero refusals means
  the cartridge is register-compliant.
- Rules: `palette` (text color must be a member of the manifest palette), `type-scale`
  (text size must be in the manifest scale), `spacing` (layout padding/gap must be a sealed
  spacing value AND a multiple of the manifest step).
- The manifest itself is refuse-proof by construction: palette name is a sealed 4-preset set,
  type scale is a sealed 3-way enum, spacing step is a sealed spacing token.
- No manifest block → default manifest (pico-8, Standard scale, step 8) — existing
  cartridges remain valid under the default.

## Non-goals

- No Cerebras/generation integration (separate change).
- No refusal wiring into `compileSource` runtime (separate change).
- No color-slot remapping (studio-phase).
- No storefront taxonomy by register (marketplace change).
