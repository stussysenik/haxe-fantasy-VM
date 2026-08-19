# Constraint Manifest — Spec

## ADDED: ConstraintManifest

### Requirement: The cartridge declares a constraint manifest

The cartridge DSL accepts a `(constraints ...)` block at screen level with sealed keys:

```
(constraints
  (palette game-boy)   ; pico-8 | nes | game-boy | grayscale
  (type compact)       ; compact | standard | large
  (spacing 4))         ; a sealed spacing token: 2|4|8|12|16|24|32|48|64
```

- GIVEN a cartridge source with `(constraints (palette game-boy))`
  WHEN the parser parses it
  THEN the cartridge's manifest has paletteName `"game-boy"` and the screen palette is the
  Game Boy palette.

- GIVEN a cartridge source without a constraints block
  WHEN the parser parses it
  THEN the manifest is the default: pico-8 palette, Standard type scale, spacing step 8.

- GIVEN a constraints block with an unknown palette name
  WHEN the parser parses it
  THEN the palette falls back to pico-8 (matches existing palette resolution).

### Requirement: Type scales are a sealed set

- GIVEN a type scale of `compact`
  THEN the legal text sizes are 11 and 12.
- GIVEN a type scale of `standard`
  THEN the legal text sizes are 11, 12, 13, 15, 20, 28.
- GIVEN a type scale of `large`
  THEN the legal text sizes are 15, 20, 28.

## ADDED: ConstraintValidator

### Requirement: Palette rule

Text colors are sealed by construction in the DSL (12 color tokens only); IR-constructed
cartridges may carry arbitrary ints. The register therefore admits sealed color tokens
always, plus members of the manifest palette.

- GIVEN a cartridge whose text color is neither a sealed color token nor a member of the
  manifest palette
  WHEN validated
  THEN the validator returns a refusal with rule `palette` whose detail names the offending
  color and the manifest palette name.

- GIVEN a text color that is a sealed color token
  WHEN validated
  THEN no `palette` refusal is returned.

- GIVEN a text color that is a member of the manifest palette
  WHEN validated
  THEN no `palette` refusal is returned.

- GIVEN the same cartridge with color 0xFF004D (a pico-8 member, not game-boy)
  WHEN validated under the pico-8 manifest and under the game-boy manifest
  THEN it passes under pico-8 and is refused under game-boy — the register is creator-set.

### Requirement: Type-scale rule

- GIVEN a cartridge whose text size is not in the manifest type scale
  WHEN validated
  THEN the validator returns a refusal with rule `type-scale` naming the offending size.

- GIVEN a cartridge whose text sizes are all in the manifest type scale
  WHEN validated
  THEN no `type-scale` refusal is returned.

### Requirement: Spacing rule

- GIVEN a layout whose padding or gap is not a sealed spacing token or not a multiple of the
  manifest spacing step
  WHEN validated
  THEN the validator returns a refusal with rule `spacing` naming the offending value.

- GIVEN a layout whose padding and gap are sealed spacing tokens and multiples of the step
  WHEN validated
  THEN no `spacing` refusal is returned.

### Requirement: Complete validation

- GIVEN a cartridge with multiple violations
  WHEN validated
  THEN the validator returns ALL refusals (not just the first).

- GIVEN a fully compliant cartridge
  WHEN validated
  THEN the validator returns zero refusals.

## ADDED: 64-bit exposure

### Requirement: haxeValidate64

- GIVEN the 64-bit entry point loaded in a browser
  THEN `window.haxeValidate64(source)` returns an array of refusals (possibly empty) without
  refusing or altering compilation.
