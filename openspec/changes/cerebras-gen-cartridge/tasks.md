# Tasks: Cerebras Generative Cartridge Engine

## Implementation Order

- [x] 1. Write OpenSpec (proposal + design + spec + tasks)
- [ ] 2. Build `src/generator/PromptGrammar.hx` — closed grammar context for Cerebras system prompt
- [ ] 3. Build `src/generator/CerebrasClient.hx` — BYOK API client with retry
- [ ] 4. Build `src/generator/CartridgeGenerator.hx` — prompt → DSL → validate → repair loop
- [ ] 5. Build `src/generator/GeneratedCartridge.hx` — wrapper with provenance
- [ ] 6. Build `www/generator.html` — generative studio UI
- [ ] 7. Build `www/js/generator.js` — frontend wiring
- [ ] 8. Build `www/css/generator.css` — token-resolved styling
- [ ] 9. Integrate with `Main64.hx` — expose `window.haxeGenerate()` and `window.haxeRefine()`
- [ ] 10. Integrate with `CartridgeStorefront.hx` — auto-publish generated cartridges
- [ ] 11. Test: generate a cartridge from prompt
- [ ] 12. Test: refuse an invalid generation
- [ ] 13. Test: repair loop (invalid → valid)
- [ ] 14. Test: refinement loop (modify existing cartridge)
- [ ] 15. Test: publish to marketplace
- [ ] 16. Test: BYOK key persistence
- [ ] 17. Test: Face Law compliance (integer-only, deterministic, token-only)
