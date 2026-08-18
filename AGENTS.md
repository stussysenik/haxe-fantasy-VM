# AGENTS.md — GenConsole 64-bit Factory & Universal Builder Bootstrap

**Every model reads this file first.** Claude, Gemini, GPT, DeepSeek — none is the source of truth. The documents are the source of truth. The gates are the quality enforcement. The model is a replaceable builder. This file + the OpenSpec structure **replaces iterations of staff-level output**. One document and one factory give a solo founder what a team of engineers would produce.

---

## The Product — What We Sell

**GenConsole**: A 64-bit generative game console. Describe a game in natural language → Cerebras AI generates a typed cartridge IR → 64-bit VM executes deterministically → pixel-perfect canvas output. A curated marketplace sells the result.

The user of this product is **not** a Haxe programmer. The user is:
- A **player** who browses the marketplace and plays tiny, polished games
- A **creator** who describes a game in plain English and gets a published cartridge
- A **collector** who values opinionated constraints and pixel-perfect rendering

The product is not the compiler. The product is **the cartridge you can play**.

---

## Repository Map

| Layer | Path | Purpose |
|-------|------|---------|
| **IR** | `src/ir/` | Node kinds, token seam, value types (shared) |
| **Compiler** | `src/compiler/` | Tokenizer, Parser, Emitter (32-bit), Chunk, Opcode |
| **VM (32-bit)** | `src/vm/` | Original integer-only stack machine (legacy reference) |
| **Layout** | `src/layout/` | Gen UI engine — flex-inspired integer layout |
| **Host** | `src/host/` | Canvas 2D render target (32-bit) |
| **VM (64-bit)** | `src/engine64/` | **PRIMARY TARGET** — 64-bit stack machine with Int64, Float64, closures, segmented memory |
| **Emitter (64-bit)** | `src/engine64/Emitter64.hx` | ResolvedCartridge → 64-bit bytecode |
| **Host (64-bit)** | `src/engine64/Canvas2DHost64.hx` | 32-bit RGBA framebuffer, camera, delta time, FPS |
| **Memory (64-bit)** | `src/engine64/Memory64.hx` | Segmented address space: ROM/VRAM/RAM/MMIO |
| **Ecosystem** | `src/ecosystem/` | Membership, storefront, creator profiles, revenue |
| **Entry** | `src/Main64.hx` | 64-bit entry point (the one that ships) |
| **Tests** | `tests/` | TestIr, TestCompiler, TestLayout, TestVM |
| **Build** | `build64.hxml` | Compiles to `www/vm64.js` |
| **OpenSpec** | `openspec/` | Change proposals, specs, tasks |

---

## Boot Sequence — In Order, Every Session

1. **This file** — `AGENTS.md`
2. **`CLAUDE.md`** — working law for this repo
3. **`SPEC.md`** — full specification (archive/evidence)
4. **`OPENSPEC.md`** — the open spec overview
5. **`openspec/changes/<active>/`** — the active change being implemented
6. **Build**: `haxe build64.hxml` → `www/vm64.js`

---

## The 64-bit Pipeline (What Ships)

```
Natural Language → [Cerebras AI] → Cartridge DSL → Tokenize → Parse → IR
                                                                    ↓
                                                            Layout Engine
                                                                    ↓
                                                         ResolvedCartridge
                                                                    ↓
                                                              Emitter64
                                                                    ↓
                                                         64-bit Bytecode
                                                                    ↓
                                                                  VM64
                                                                    ↓
                                                          HostAPI64 → Canvas2DHost64
                                                                    ↓
                                                         Framebuffer → Canvas
```

Every pixel descends from IR. No magic numbers at render time. No floats in layout. No `null` in VM state. Token-only design. Deterministic execution.

---

## Build Law

### Build Command
```bash
haxe build64.hxml    # → www/vm64.js (64-bit VM, the shipping target)
haxe build.hxml      # → www/vm.js (32-bit legacy, reference only)
haxe test.hxml       # → www/test.js (all tests)
```

### What Ships
- `www/vm64.js` is the shipping artifact
- `www/vm.js` is reference/legacy, not shipped to users
- The 64-bit pipeline is the product. The 32-bit pipeline is the proof bench.

### Entry Point
`src/Main64.hx` exposes to JS:
- `window.haxeCompile64(source)` — compile and run a cartridge
- `window.haxeVM64` — direct VM access for tooling
- `window.haxeEcosystem` — storefront + creators + revenue
- `window.haxeHost64` — the 64-bit render target

---

## Primitive Law — The 64-bit IR

### Value64 (closed discriminated union)
```haxe
enum Value64 {
  VNull;
  VBool(b:Bool);
  VInt32(i:Int);           // Layout domain
  VInt64(v:Int64);         // 64-bit integer
  VFloat64(v:Float);       // 64-bit double
  VString(s:String);
  VFunction(fn:VMFunction64);
  VHostFn(name:String, arity:Int);
  VArray(items:Array<Value64>);
  VMap(fields:Map<String, Value64>);
  VClosure(closure:Closure64);
}
```

### NodeKind (seven primitives, closed set — shared with 32-bit)
```haxe
enum NodeKind { Screen; Layer; Sprite; Tilemap; Text; Layout; Effect; }
```

### Layout (the Gen UI practice surface)
```haxe
enum LayoutDir { Row; Column; Stack; Grid; }
enum Align { Start; Center; End; Stretch; SpaceBetween; }
enum Size { Fixed(px:Int); Fill; Fit; Fr(fraction:Int); }
```

### Token Seam (no magic values)
- 12 color tokens (0xRRGGBB)
- 6 type tokens (px)
- 9 spacing tokens (8-point grid)
- 5 radius tokens
- 5 motion tokens (ms)
- 4 palettes: pico-8, nes, game-boy, grayscale

### Opcodes64 (100+, closed enum, exhaustive match)
- Stack: Const, ConstInt64, ConstFloat64, Pop, PopN, Dup, Swap, Rotate
- Variables: GetLocal, SetLocal, GetGlobal, SetGlobal, GetUpvalue, SetUpvalue
- Arithmetic: I64Add/Sub/Mul/Div/Mod/Neg, I32Add/..., FAdd/..., generic Add/Sub/Mul/Div/Mod/Neg
- Bitwise: Shl, Shr, UShr, BitAnd, BitOr, BitXor, BitNot
- Comparison: Eq, Ne, Lt, Gt, Le, Ge (generic + type-specific)
- Logical: Not, And, Or
- Control: Jump, JumpIfFalse, JumpIfTrue, JumpIfNull, Loop, Call, Invoke, Return, TailCall
- Closures: Closure, CloseUpvalues
- Composite: NewArray, NewMap, GetIndex, SetIndex, GetField, SetField, ArrayPush/Pop/Len, Concat
- Memory: MemLoad8/16/32/64, MemStore8/16/32/64, MemMove
- Graphics: Cls, Pset, Pget, Line, Rect, Rectb, Circ, Circb, Tri, Trib, Print, Spr, SprFlip, Scale, PalGet/Set, CameraSet/Get
- Input: Btn, Btnp, MouseX/Y, KeyDown, KeyPressed
- Audio: Sfx, Music, AudioStop
- System: TimeMs, TimeSec, DeltaTime, Fps, Stat, RandomInt/Int64/Float/Range
- Host: HostCall, HostCallFast
- Misc: Halt, Nop, DebugBreak, DebugTrace, Assert

---

## Layout Engine — The Gen UI Practice Surface

The layout engine is the **moat**. It transforms layout IR into absolute pixel positions using a flex-inspired integer-only algorithm.

### Capabilities
- **Row**: horizontal flow with fractional distribution
- **Column**: vertical flow
- **Stack**: absolute overlap (z-index)
- **Grid**: row × column with cell alignment
- **Nested layouts**: offsets accumulate through recursion
- **Alignment**: start, center, end, stretch, space-between
- **Sizing**: fixed, fill, fit, fractional (fr units)

### Constraint-based
```haxe
typedef Constraints = {
  minWidth:Int, maxWidth:Int,
  minHeight:Int, maxHeight:Int,
}
```

### Pure function
`LayoutEngine.layout(node, constraints) → LayoutBox` — same input → same output. Always.

---

## Memory Model (64-bit)

Segmented address space:
```
0x00000000 - 0x0000FFFF  ROM   (64KB cartridge data)
0x00010000 - 0x00FFFFFF  VRAM  (16MB framebuffer)
0x01000000 - 0x7FFFFFFF  RAM   (2GB game RAM)
0x80000000 - 0xFFFFFFFF  MMIO  (2GB host API)
```

All access bounds-checked. ROM is read-only. MMIO uses handler interface.

---

## Render Target (64-bit)

`Canvas2DHost64`:
- 32-bit RGBA framebuffer (not indexed-color)
- Integer pixel coordinates (no anti-aliasing)
- Bresenham line, midpoint circle (integer-only)
- 5x7 bitmap font for text rendering
- Camera offset support
- Delta time measurement
- FPS tracking
- Input: keyboard (arrow keys, WASD, Z/X, Space, Shift, Escape), mouse

---

## Ecosystem — What We Sell

### Cartridge Storefront
- Free / Paid / Freemium / Subscription pricing models
- Categories: Arcade, Puzzle, Platformer, RPG, Shooter, Simulation, Strategy, Educational, Art, Music, Tool, Demo
- Search by title, description, tags
- Sort by newest, popular, rating, price
- Featured and trending listings
- Reviews and ratings
- Download/play tracking

### Membership Tiers
| Tier | Price | Revenue Split | Capabilities |
|------|-------|---------------|--------------|
| Free | $0 | N/A | Play only, 3 saved cartridges |
| Pro | $9.99/mo | 70/20/10 | Publish unlimited, asset hosting |
| Studio | $29.99/mo | 85/10/5 | Custom branding, team seats, priority listing |
| Enterprise | $299.99/mo | 95/3/2 | White-label, private storefront |

### Revenue Engine
- Pure function: same gross + tier → same split
- Remainder from integer division goes to community fund (avoids rounding loss)
- Payouts via Stripe (minimum $10.00)
- Refund handling (14-day window)
- Tax estimation (1099-K threshold, backup withholding)
- Community fund allocation (grants, events, infrastructure, open source, education)

### Creator Profiles
- Display name, bio, avatar, social links
- Badge system (16 badges: FirstCartridge, HundredPlays, ..., Verified)
- Analytics (daily stats, top cartridges, player retention)
- Follow/unfollow

---

## Cerebras Integration — The Generator

Cerebras AI (via API) generates cartridge content from natural language:

### Pipeline
1. User describes a game: "A tiny platformer where you play as a square jumping over triangles"
2. System sends prompt to Cerebras with the cartridge DSL grammar as context
3. Cerebras generates valid cartridge DSL source
4. System tokenizes → parses → IR → layout resolve → emit → VM → canvas
5. User sees the game running, can refine or publish

### Constraint
The Cerebras prompt includes:
- The closed token set (colors, sizes, spacing)
- The seven node kinds
- Valid opcodes
- Resolution constraints (256×240 default)
- Palette options

The generator **must not** produce:
- Hex literals outside the token seam
- Sizes outside the type scale
- Spacing outside the 8-point grid
- Unknown node kinds
- Unknown opcodes

A generated cartridge that violates constraints is refused with the specific rule broken.

---

## Face Law — LevelsIO Standard

The target class is **tiny, opinionated, pixel-perfect indie games** — the Return of the Obra Dinn / Papers Please / Is This Bad Game? register. The output is judged as a finished game, never a prototype.

**The bar:**
- A cartridge must run at 60fps in the VM
- Pixel-perfect rendering (no anti-aliasing, no sub-pixel drift)
- Deterministic: same cartridge → same frames every time
- Opinionated constraints: no magic numbers, no float drift, no `null`
- The cartridge DSL is the source of truth — the VM never invents pixels

**Failure modes:**
- A cartridge that looks like a demo (not a game)
- Generation that produces broken IR
- Layout that drifts across runs
- A cartridge that could have been made by any tool (no opinionated identity)

---

## Token Law — Closed Set, Always

Every surface paints from one token set. A hex literal, a px literal, or a color outside this set is a defect.

**Colors (12):** bg, surface, surface2, border, borderStrong, text, textDim, textFaint, accent, accentHover, accentPressed, danger

**Type (6):** display 28, title 20, heading 15, body 13, label 12, caption 11

**Spacing (9):** 2, 4, 8, 12, 16, 24, 32, 48, 64

**Radius (5):** control 6, card 8, panel 12, dialog 16, pill 999

**Motion (5):** instant 0, fast 100, base 200, slow 400, deliberate 800

---

## Determinism Principle

- Same input → same output. Always.
- The VM is a pure function of its chunk + host state
- The layout engine is a pure function of its IR + constraints
- The emitter is a pure function of its resolved cartridge
- Float operations use Int64 or explicit float, never silent widening
- Integer division floors toward zero (consistent across targets)

---

## Spec-Driven Workflow — OpenSpec is the Default

Every non-trivial change opens an OpenSpec change before code is touched.

### Structure
```
openspec/changes/<name>/
  proposal.md     # Why, What Changes, Capabilities, Non-goals
  design.md       # Technical design (optional, for complex changes)
  specs/<name>/
    spec.md       # ADDED Requirements with GIVEN/WHEN/THEN scenarios
  tasks.md        # Checklist of implementable units
```

### Three Roles
- **Teacher** — brainstorm → converge → write ONE change (proposal + spec + tasks). Zero code.
- **Student** — implement exactly one approved change, task-by-task.
- **Scholar** — study literature → write entries in READINGS.md. No opinions without source.

A spec must be self-contained: implementable by a model that never saw the originating conversation.

---

## Communication Format — Surgical

- Lead with the answer or decision, in one sentence.
- One intention per reply.
- Do not narrate what you are about to do and then do it. Do it, then state the result.
- Bullets and short paragraphs, one load-bearing conclusion each.
- Default ceiling is a short paragraph.
- Answer first, act second.
- ELI19 — explain the mechanism, never the jargon that names it.
- Push back on complexity that costs more than it buys.
- Every reply ends with the user's next move — one fork, recommendation named first.

---

## Session Loss Function

```
L = (tokens × attempts) / units_landed_green    # lower is better
```

- A unit counts when its gate printed exit 0 and its tasks.md box is ticked
- Fewer attempts beats fewer tokens (a second attempt usually means the spec was underwritten)
- Land at a checkbox, never mid-edit
- At ~70% context (~140k), stop opening new files, finish the proof, write the handoff

---

## Git Protocol

- Commit finished work automatically — one closed slice, one commit
- In-flight churn is never committed
- Commits are local and frequent
- A commit that breaks the gate is reverted, not patched

---

## Before Acting — The Five Gates

1. Translate the raw request from `-1 → 0`: user, job, artifact, constraints, approval boundary
2. Translate the brief from `0 → 1`: relevant context, red repro, smallest vertical slice, focused verification
3. State facts, inferences, hypotheses, and `NOT PROVEN` claims separately
4. Ask only a blocking question. Otherwise choose a reversible default and act
5. Never use generated LOC, agent activity, or green internal tests as a substitute for user value

---

## Non-Goals (Refused by Name)

- `untyped` in VM dispatch
- Floats in layout
- Hex literals in component code
- Px literals outside the token seam
- `null` in VM state (use `VNull`)
- `default` branches in exhaustive switches
- jQuery (this is a Haxe project)
- TypeScript (Haxe emits JS, TS is not the language)
- React/Vue/Svelte in the VM (render targets, not source languages)
- Any pixel not described in IR
- A cartridge that invents values at render time

---

## Decision Authority

- Claude decides process (tooling, sequencing, stack mechanics) — user vetoes
- Creative outcomes (look/feel, product shape, cartridge content) always gate on user review
- The user approves OpenSpec changes. Standing approval: a change the roadmap already implies.
- A spec that is ambiguous is a bug in the spec — fix it there, never patch around it in code.

---

## The Compiler-First Principle

**Nothing is drawn that wasn't described in IR.** The cartridge DSL is the source of truth. The VM is the executor. The layout engine is the resolver. The emitter is the translator. Each stage is a pure function. Each stage is independently testable. The pipeline is:

```
DSL → Tokenize → Parse → IR → Layout → Resolved → Emit → Bytecode → VM → Pixels
```

No pixel is invented at render time. No magic numbers. No floats in layout. No `null` in VM state. Compiler-first or it didn't happen.
