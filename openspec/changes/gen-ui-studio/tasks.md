# Tasks: Generative UI Studio

## Implementation Order

- [x] 1. Write OpenSpec (proposal + design + spec + tasks)
- [ ] 2. Build `src/layout/LayoutSerializer.hx` — serialize/deserialize IR to/from JSON and DSL
- [ ] 3. Build `src/layout/LayoutEditor.hx` — visual layout editor (IR generation from manipulation)
- [ ] 4. Build `www/studio.html` — gen UI studio HTML structure
- [ ] 5. Build `www/js/studio.js` — frontend wiring (canvas interaction, drag/resize, layer panel)
- [ ] 6. Build `www/css/studio.css` — token-resolved styling (60/30/10 layout)
- [ ] 7. Integrate with `Main64.hx` — expose layout editor to JS
- [ ] 8. Implement constraint enforcement (integer-only, bounds checking, token-only)
- [ ] 9. Implement visual ↔ text sync (DSL ↔ canvas bidirectional update)
- [ ] 10. Implement layer management (add, toggle, select, z-index)
- [ ] 11. Implement save/load (localStorage serialization)
- [ ] 12. Implement publish to marketplace
- [ ] 13. Test: create layout visually
- [ ] 14. Test: constraint enforcement (float snap, bounds clamp, invalid size)
- [ ] 15. Test: visual ↔ text sync (both directions, invalid text blocks switch)
- [ ] 16. Test: save/load round-trip fidelity
- [ ] 17. Test: 64-bit VM rendering
- [ ] 18. Test: Face Law compliance
