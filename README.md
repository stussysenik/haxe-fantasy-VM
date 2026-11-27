# Haxe Fantasy VM

Fantasy console whose pixels all descend from a typed Haxe IR.

**Reviewed 2026-11-27** · 2026-08-17 → 2026-08-20 · 7 commits

- **What it is** — Haxe VM with tokenizer, parser, bytecode emitter, stack machine, integer-only layout, and a PHP API
- **Focus** — Practice generative UI by making every rendered pixel trace back to a typed intermediate representation
- **Learning outcome** — Build a compiler pipeline you can test stage by stage, then emit to canvas or CRT shaders
- **Innovation** — Layout is a compiler pass (`IR → Constraints → Box Tree`) with integer-only math, so no float reaches a pixel
- **Build** — 3 days, 7 commits

## Screenshots / evidence

No captured visual surface — compiler and VM repo with no committed screenshots

## Run

```bash
brew install haxe
cd haxe-fantasy-vm
haxe build.hxml
php -S localhost:8080 router.php
curl http://localhost:8080/api/health
curl http://localhost:8080/api/cartridges
curl http://localhost:8080/api/cartridge/demo
```

## Details

Seven closed IR node kinds; `VNull` replaces `null`; the token seam fixes 12 colors, 6 types, 9 spacings, 5 radii and 5 motions; `untyped`, floats in layout and hex literals are refused by name
