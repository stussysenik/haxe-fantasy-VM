# 32-bi Haxe Fantasy VM ◈

> A fantasy console built the **compiler-first** way — every pixel, layout,
> and interaction descends from a typed IR. Not a jQuery toy. A machine for
> practicing generative UI, layout construction, and visual frontend
> understanding.

![IR](https://img.shields.io/badge/IR-typed%20Haxe-7c3aed?style=flat-square) ![VM](https://img.shields.io/badge/VM-stack%20machine-16a34a?style=flat-square) ![Layout](https://img.shields.io/badge/layout-integer%20flex-f59e0b?style=flat-square) ![PHP](https://img.shields.io/badge/backend-vanilla%20PHP-777BB4?style=flat-square)

---

## The Thesis

**Every pixel the VM paints descends from a typed IR.** The pipeline is:

```
Cartridge Source → Tokenize → Parse → IR → Compiler → Bytecode → VM → Framebuffer → Canvas
                                           ↘
                                            Layout Engine → Layout Tree → Pixels
```

No pixel is invented at render time. No magic numbers. No floats in layout.
No `any`, no `as` outside parser boundaries. Compiler-first or it didn't happen.

---

## Quick Start

### VM + Compiler (Haxe → JS)

```bash
# Install Haxe (if not already)
brew install haxe

# Build
cd haxe-fantasy-vm
haxe build.hxml

# Output: www/vm.js
```

### Backend (PHP + SQLite)

```bash
cd haxe-fantasy-vm
php -S localhost:8080 router.php
```

Then open **http://localhost:8080**. That's it.

### Verify

```bash
# API health
curl http://localhost:8080/api/health

# List cartridges
curl http://localhost:8080/api/cartridges

# Get one
curl http://localhost:8080/api/cartridge/demo
```

---

## What's Inside

### The IR (Intermediate Representation)
Seven node kinds. Closed set. Discriminated unions. Matt Pocock style:
- `Screen`, `Layer`, `Sprite`, `Tilemap`, `Text`, `Layout`, `Effect`
- Exhaustive pattern matching. No `default` branches hiding missing cases.

### The Compiler Pipeline
Five pure functions, each independently testable:
1. **Tokenizer** — Source → tokens
2. **Parser** — Tokens → IR
3. **Optimizer** — IR → optimized IR (future)
4. **Emitter** — IR → bytecode
5. **Chunk** — Bytecode container with constant pool

### The VM Runtime
Stack-based machine. Integer-only arithmetic. No floats. No `null` (uses `VNull`).
All I/O through the `HostAPI` interface — the VM never touches canvas or DOM.

### The Layout Engine
Flex-inspired, integer-only. `IR → Constraints → Box Tree`.
Supports Row, Column, Stack, Grid. This is the gen UI practice surface.

### Render Targets
- **Canvas2DHost** — Pixel-perfect canvas blitting
- **CRTGLHost** — WebGL CRT shader (scanlines, curvature, vignette)
- **ReactHost** — Future: IR → React (Valoric integration)

### Token Seam
Closed sets for colors (12), type (6), spacing (9), radius (5), motion (5).
No hex literals. No px literals outside the seam.

---

## Cartridge DSL

```lisp
; @title My Cartridge
; @author you
; @resolution 256 240

(screen 256 240
  (palette pico-8)

  (layer game
    (sprite "player" :x 128 :y 120)
    (layout row :gap 8 :align center
      (sprite "enemy1" :x 50 :y 40)
      (sprite "enemy2" :x 100 :y 40)))

  (layer ui
    (text "HELLO" :x 4 :y 4 :size label)))
```

---

## Project Structure

```
haxe-fantasy-vm/
├── README.md                     # This file
├── build.hxml                    # Haxe build config
├── router.php                    # PHP front controller
│
├── src/                          # Haxe source
│   ├── Main.hx                   # Entry point
│   ├── ir/
│   │   ├── Ir.hx                 # Core IR types
│   │   ├── Token.hx              # Token seam
│   │   └── Value.hx              # VM values
│   ├── compiler/
│   │   ├── Tokenizer.hx          # Source → tokens
│   │   ├── Parser.hx             # Tokens → IR
│   │   ├── Emitter.hx            # IR → bytecode
│   │   └── Chunk.hx              # Bytecode format
│   ├── vm/
│   │   ├── VM.hx                 # Stack machine
│   │   ├── HostAPI.hx            # I/O interface
│   │   └── Framebuffer.hx        # Pixel buffer
│   ├── layout/
│   │   └── LayoutEngine.hx       # Gen UI engine
│   └── host/
│       └── Canvas2DHost.hx       # Canvas target
│
├── www/                          # Browser output
│   ├── index.html                # Console UI
│   ├── vm.js                     # Compiled Haxe → JS
│   ├── css/console.css           # Token-resolved styling
│   └── js/ui.js                  # Console chrome wiring
│
├── api/
│   └── index.php                 # REST API
│
├── sqlite/
│   └── schema.php                # Schema + init
│
└── SPEC.md                       # Full specification
```

---

## The Practice Value

This project practices the exact skills that win in generative UI:

1. **IR-first thinking** — Describe, don't write. Compile intent to UI.
2. **Layout as a compiler pass** — `IR → Constraints → Box Tree`.
3. **Multi-target emission** — Same IR → canvas, React, or native.
4. **Token-only design** — No magic numbers. Every pixel accounted for.
5. **Deterministic everything** — Same input → same output. Always.

---

## Refusal List

These are refused by name:
- `untyped` in VM dispatch
- Floats in layout
- Hex literals in component code
- Px literals in layout code
- `null` in VM state (use `VNull`)
- `default` branches in exhaustive switches
- jQuery (this is a Haxe project)

---

*Built to practice the skills that matter. Not a toy — a gym.*
