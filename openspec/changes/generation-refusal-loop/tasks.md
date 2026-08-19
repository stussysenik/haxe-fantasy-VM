# Generation Refusal Loop — Tasks

- [ ] Batch 1: `src/generator/CartridgeGenerator.hx` — `GenerationResult` sealed enum
      (`Generated(cart, repaired)` | `Refused(refusals, attempts)`), `manifestToDsl`,
      `generate(request, dslProducer)`: inject missing constraints block, parse, grammar +
      `ConstraintValidator.validate`, manifest-identity rule, append refusals to prompt,
      one regeneration attempt, refuse with named refusals.
- [ ] Batch 2: `tests/TestGeneratorRefusal.hx` — compliant pass (producer called once),
      per-rule refusals (palette / type-scale / spacing), refusal line format
      `<rule>: <detail>` fed back verbatim, regeneration heals with `repaired = true`,
      budget exhausted → `Refused` with `attempts = 2` (producer called exactly twice),
      manifest-smuggle refused, missing-block injection. Register in `TestRunner`.
- [ ] Gate: `haxe test.hxml` green (all suites), `haxe build64.hxml` clean.