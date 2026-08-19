# Generation Refusal Loop — Named-Rule Feedback into the Register

## Why

The constraint manifest (8af2b63) is the register the creator sets, and `ConstraintValidator`
names the broken rule — but nothing consumes it yet. The generator change
(`cerebras-gen-cartridge`) must not emit cartridges that violate the register, and a refusal
that names no rule is useless to the model that has to fix it. The refusal loop is where the
two meet: the prompt includes the manifest, the validator runs on the output, and each named
refusal — e.g. `spacing: layout gap 7 not a sealed spacing token and multiple of step 4` —
is appended to the prompt for exactly one regeneration attempt before the cartridge is
refused outright. This change builds that loop as a pure, testable unit.

## What Changes

- New `src/generator/CartridgeGenerator.hx` — the pure refusal loop:
  `generate(request, dslProducer)` → sealed `GenerationResult` (`Generated` | `Refused`).
  The API client is an injected `dslProducer` function; the loop itself has no network.
- `manifestToDsl(ConstraintManifest):String` — serializes the register as the
  `(constraints (palette X) (type Y) (spacing Z))` block used in prompt context.
- **Manifest-identity rule**: a generated cartridge may not declare constraints different
  from the request manifest (refusal rule `manifest` — the model cannot loosen the
  register). A generated DSL without a constraints block gets the request block injected
  before parsing.
- **One regeneration attempt**: attempt-1 refusals appended to the prompt in
  `<rule>: <detail>` form; attempt-2 failure → `Refused` with the named refusals and
  `attempts: 2`.
- New `tests/TestGeneratorRefusal.hx` — compliant pass, per-rule refusal, feedback
  verbatim, regeneration heals, budget exhausted, manifest-smuggle refused.
- **Amends** `cerebras-gen-cartridge`, Requirement: Repair Loop — the retry budget is
  **2 total attempts (1 regeneration)**, superseding the 3-attempt budget.

## Capabilities (verified)

- Given a prompt and manifest, generation returns either a register-compliant cartridge
  (possibly repaired) or refusals naming the exact rule and offending value.
- The register is creator-set end-to-end: the same generated cartridge passes under
  pico-8 and is refused under game-boy, and the refusal text is exactly what the model
  sees on regeneration.
- The producer is called exactly once on success, exactly twice on failure — the budget
  is spent only on failure.

## Non-goals

- No Cerebras API client (`CerebrasClient.hx` — cerebras-gen-cartridge).
- No `window.haxeGenerate` wiring on the shipping entry point (cerebras-gen-cartridge).
- No refinement of valid cartridges ("make the player red" loop — separate change).
- No color-slot remapping (studio-phase), no storefront taxonomy by register (marketplace).