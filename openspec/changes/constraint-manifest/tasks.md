# Constraint Manifest — Tasks

- [x] Batch 1: `src/constraint/ConstraintManifest.hx` — manifest typedef, TypeScale enum,
      sealed defaults, size-resolution per scale.
- [x] Batch 1: Add `constraints:ConstraintManifest` to `Cartridge` typedef + `CartridgeBuilder`
      (default manifest).
- [x] Batch 1: Parser `(constraints ...)` block at screen level; palette key also sets the
      screen palette.
- [x] Batch 2: `src/constraint/ConstraintValidator.hx` — `validate(cart, manifest)`
      returning `Array<ConstraintRefusal>`; rules palette / type-scale / spacing.
- [x] Batch 2: `tests/TestConstraint.hx` — compliant pass, per-rule refusal, multi-refusal,
      parse tests. Register in `TestRunner`.
- [x] Batch 2: `Main64` — `window.haxeValidate64` exposure.
- [x] Gate: `haxe test.hxml` green (all suites), `haxe build64.hxml` clean.
