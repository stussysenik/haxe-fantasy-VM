# Generation Refusal Loop — Spec

> Amends `cerebras-gen-cartridge`, Requirement: Repair Loop: the retry budget is **2 total
> attempts (1 regeneration)**, superseding the 3-attempt budget.

## ADDED: CartridgeGenerator

### Requirement: The prompt carries the register

- GIVEN a request `{ prompt: "a platformer with one enemy", manifest: game-boy manifest }`
  WHEN the generation prompt is composed
  THEN it contains the manifest DSL block `(constraints (palette game-boy) (type standard)
  (spacing 8))` alongside the game description.
- GIVEN a request with the default manifest (pico-8 / standard / step 8)
  WHEN the generation prompt is composed
  THEN it contains `(constraints (palette pico-8) (type standard) (spacing 8))`.

### Requirement: Output is validated against the request manifest

- GIVEN a generated DSL that passes tokenize/parse and whose every text color is a sealed
  color token or a game-boy palette member, every text size is in the standard scale, and
  every layout gap/padding is a sealed spacing token multiple of 8
  WHEN the loop validates
  THEN the outcome is `Generated` with zero refusals and `repaired = false`.
- GIVEN a generated DSL with text size 28 under a compact request manifest
  WHEN the loop validates
  THEN the outcome refuses with rule `type-scale` naming the offending size and scale —
  e.g. `type-scale: text "TITLE" size 28 not in type scale "compact"`.
- GIVEN a generated DSL with text color 0xFF004D under a game-boy request manifest
  WHEN the loop validates
  THEN the outcome refuses with rule `palette` naming the color and manifest palette.
- GIVEN a generated DSL with layout gap 7 under a step-8 request manifest
  WHEN the loop validates
  THEN the outcome refuses with rule `spacing` and detail
  `layout gap 7 not a sealed spacing token and multiple of step 8`.

### Requirement: Named refusals are fed back verbatim

- GIVEN attempt 1 refuses with `spacing: layout gap 7 not a sealed spacing token and
  multiple of step 8`
  WHEN the regeneration prompt is composed
  THEN the refusal line `<rule>: <detail>` is appended to the original prompt (which still
  carries the manifest block).
- GIVEN attempt 1 refuses with multiple refusals
  WHEN the regeneration prompt is composed
  THEN ALL refusals are appended, one per line, in validator order.

### Requirement: One regeneration attempt, then refusal

- GIVEN attempt 1 refuses and attempt 2 (original prompt + refusals) produces
  register-compliant DSL
  THEN the outcome is `Generated` with `repaired = true`.
- GIVEN attempt 1 is register-compliant
  THEN the outcome is `Generated` with `repaired = false` and the producer is called
  exactly once — the budget is spent only on failure.
- GIVEN attempt 1 and attempt 2 both refuse
  THEN the outcome is `Refused` with `attempts = 2` carrying the attempt-2 refusals, and
  no third call to the producer is made.
- GIVEN the final refusal
  THEN it is returned as named `{ rule, detail }` pairs — never a bare "generation failed".

### Requirement: The register is creator-set — manifest identity

- GIVEN a generated DSL without a `(constraints ...)` block
  WHEN the loop parses it
  THEN the request manifest block is injected before parsing, so the cartridge validates
  under the request register (never the parser default when they differ).
- GIVEN a generated DSL whose constraints block resolves to the request manifest
  THEN no `manifest` refusal is returned.
- GIVEN a generated DSL whose constraints block resolves to a different manifest than the
  request (e.g. request pico-8, generated `(constraints (palette grayscale) ...)`)
  THEN the outcome refuses with rule `manifest` naming both manifests — the model cannot
  loosen the register.

### Requirement: The loop is pure

- GIVEN any sequence of attempts
  THEN the loop makes no network calls itself; every DSL is obtained from the injected
  `dslProducer(prompt, manifest)` function.
- GIVEN two loops with identical producer outputs and identical requests
  THEN both produce identical outcomes — deterministic, no hidden state.