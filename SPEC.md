# Haxe Fantasy VM — Spec & Build Document

> **Thesis:** A fantasy console built the *compiler-first* way — every pixel, every
> layout, every interaction descends from a typed IR. Not a jQuery toy. Not a
> demo shell. A machine for practicing generative UI, layout construction, and
> visual frontend understanding at the startup speed levelsio can only dream of.
>
> **Falsifier:** If a single screen can be built without passing through the IR,
> the thesis is false. If a layout pixel is invented at render time instead of
> resolved from the token seam, the thesis is false.

---

## 0. The "Grill Me" Stress-Test (Thinking Frameworks Applied)

Before one line of code, the decision grilled from every angle:

### Inversion — What Would Guarantee Failure?
1. **Writing the VM in jQuery/vanilla JS** → joins the boring stack, no IR, no types, no leverage. **Refused.**
2. **Building the UI without an IR pass** → pixels invented at render time, the whole thesis is theater. **Refused.**
3. **A "fantasy VM" that's just a canvas with `drawRect` calls** → that's PICO-8's API, not a compiler. No gen UI practice. **Refused.**
4. **Floats in the layout engine** → fractional accumulation drift, non-deterministic across targets. **Refused.**
5. **An `any` or `as` outside parser boundaries** → the type system has a backdoor, Matt Pocock mandate violated. **Refused.**

### Premortem — The Project Already Failed. Why?
- **Failure A:** "It's a toy, nobody ships a fantasy VM." → *Repair:* The VM is the *practice substrate*. The skill is gen UI + layout + IR. The VM is the gym, not the sport.
- **Failure B:** "Haxe is niche, why not TypeScript?" → *Repair:* Haxe *is* the compiler. Its macro system, pattern matching, and multi-target emission are the practice. TS is a *target* of this compiler (per Valoric D108), not the language the product is written in.
- **Failure C:** "PHP backend is boring." → *Repair:* PHP is the *boring part on purpose*. The backend is CRUD + SQLite. The innovation is all in the Haxe VM and IR. Boring backend = fast iteration.

### Second-Order Thinking
- **First order:** We build a fantasy VM. Cool.
- **Second order:** We now own a pipeline where *any* IR → *any* target. Today it's a fantasy console canvas. Tomorrow it's React, Svelte, or a native surface. The VM is rung 1 of the Valoric APP-LADDER.
- **Third order:** Every cartridge is a document. Every document folds from events. The cartridge format *is* the ledger. We're not building a game console — we're building a *document runtime* that happens to render games.

### Expected Value
| Outcome | Probability | Value |
|---|---|---|
| Ship a working fantasy VM with IR pipeline | 85% | High — practice gen UI + layout |
| Extract the layout engine for Valoric reuse | 60% | Very High — layout is the moat |
| Community adoption | 20% | Medium — nice to have |
| levelsio copies us | 5% | Priceless |

**Verdict: Pursue.** The EV is dominated by the practice value and the reusable layout engine.

---

## 1. Architecture Overview

```
┌─────────────────────────────────────────────────────────────────────┐
│                        HAXE FANTASY VM                             │
│                                                                     │
│  ┌──────────┐    ┌──────────┐    ┌──────────┐    ┌──────────┐      │
│  │ Cartridge│───▶│    IR    │───▶│ Compiler │───▶│ Bytecode │      │
│  │  Source  │    │   (AST)  │    │  (Pass)  │    │  (Chunk) │      │
│  └──────────┘    └──────────┘    └──────────┘    └────┬─────┘      │
│                                                        │            │
│                                                        ▼            │
│  ┌──────────────────────────────────────────────────────────┐      │
│  │                    VM RUNTIME                             │      │
│  │  ┌────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐  │      │
│  │  │  Stack │  │  Memory  │  │  Graphics │  │  Host    │  │      │
│  │  │Machine │  │  (RAM)   │  │  Engine   │  │  API     │  │      │
│  │  └────────┘  └──────────┘  └──────────┘  └──────────┘  │      │
│  └──────────────────────────────────────────────────────────┘      │
│                          │                                          │
│                          ▼                                          │
│  ┌──────────────────────────────────────────────────────────┐      │
│  │                 LAYOUT ENGINE                             │      │
│  │  IR → Layout Tree → Token Resolution → Pixel Grid        │      │
│  └──────────────────────────────────────────────────────────┘      │
│                          │                                          │
│                          ▼                                          │
│  ┌──────────────────────────────────────────────────────────┐      │
│  │              RENDER TARGETS                               │      │
│  │  Canvas 2D │ WebGL CRT │ React │ Svelte │ Native         │      │
│  └──────────────────────────────────────────────────────────┘      │
│                                                                     │
├─────────────────────────────────────────────────────────────────────┤
│                     PHP BACKEND (Vanilla)                           │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐          │
│  │  Router  │  │   API    │  │  SQLite  │  │  Static  │          │
│  │          │  │  (CRUD)  │  │   (PDO)  │  │  Files   │          │
│  └──────────┘  └──────────┘  └──────────┘  └──────────┘          │
└─────────────────────────────────────────────────────────────────────┘
```

### The Compiler-First Principle

**Nothing is drawn that wasn't described in IR.** The pipeline is:

1. **Cartridge source** (a small DSL or JSON) describes what the cartridge *is*
2. **IR** (intermediate representation) is the typed AST — the single source of truth
3. **Compiler** transforms IR → bytecode for the VM
4. **Layout engine** transforms IR → layout tree → pixel grid (for gen UI practice)
5. **VM** executes bytecode, calls host API for graphics/audio/input
6. **Render target** paints pixels (canvas, WebGL, React, whatever)

Every stage is a pure function. `IR → Bytecode`. `IR → Layout`. `Layout → Pixels`. Deterministic. Testable. No side effects until the final paint.

---

## 2. The IR (Intermediate Representation)

The IR is the heart of the system. It's a closed, discriminated-union type — Matt Pocock style. Every node kind is named. Every property is typed. No `any`. No `as` outside the parser.

### 2.1 Node Kinds (The Seven Primitives)

```haxe
// Seven node kinds. A closed set. Adding one is a decision, not a convenience.
enum NodeKind {
  Screen;       // Root node — the display surface
  Layer;        // A composited layer (background, game, UI, overlay)
  Sprite;       // A drawable image/animation
  Tilemap;      // A grid of tiles
  Text;         // Rendered text with typography
  Layout;       // A container that positions children (flex-like)
  Effect;       // A visual effect (shader, transition, particle)
}
```

### 2.2 The Layout IR (The Gen UI Practice Surface)

```haxe
// Layout direction — closed enum, exhaustive match required
enum LayoutDir {
  Row;          // Horizontal flow
  Column;       // Vertical flow
  Stack;        // Absolute overlap (z-index)
  Grid;         // Row × Column grid
}

// Alignment — closed enum
enum Align {
  Start;        // flex-start
  Center;       // center
  End;          // flex-end
  Stretch;      // stretch to fill
  SpaceBetween; // space-between
}

// Sizing — no floats, integer pixels only
enum Size {
  Fixed(px:Int);        // Exact pixel size
  Fill;                 // Fill parent
  Fit;                  // Fit content
  Fr(fraction:Int);     // Fractional unit (1fr, 2fr, etc.)
}

// The layout node — the core of gen UI practice
typedef LayoutNode = {
  kind: NodeKind,       // Must be Layout
  dir: LayoutDir,
  width: Size,
  height: Size,
  padding: Int,         // Token-resolved, integer px
  gap: Int,             // Token-resolved, integer px
  align: Align,
  justify: Align,
  children: Array<LayoutNode>,
}
```

### 2.3 The Cartridge IR

```haxe
// A cartridge is a document — the top-level IR
typedef Cartridge = {
  meta: CartridgeMeta,
  screen: ScreenNode,
  layers: Array<LayerNode>,
  sprites: Array<SpriteNode>,
  tilemaps: Array<TilemapNode>,
  texts: Array<TextNode>,
  layouts: Array<LayoutNode>,
  effects: Array<EffectNode>,
  scripts: Array<ScriptNode>,    // VM bytecode references
}

typedef CartridgeMeta = {
  title: String,
  author: String,
  version: String,
  slug: String,
  resolution:{ width:Int, height:Int },
  palette: Array<Int>,           // Token-resolved colors
}
```

### 2.4 The Token Seam (Matt Pocock Mandate)

```haxe
// Closed token set. No hex literals. No px literals outside this seam.
// Colors are integer 0xRRGGBB — resolved from the token map at compile time.

enum abstract ColorToken(Int) to Int {
  var Bg = 0x0E0E10;
  var Surface = 0x17171C;
  var Surface2 = 0x1F1F26;
  var Border = 0x2C2C35;
  var Text = 0xEDEDF0;
  var TextDim = 0x9A9AA6;
  var Accent = 0x5C7CFF;
  var Danger = 0xFF5C5C;
  // ... closed set, 12 tokens total (matches Valoric DESIGN.md)
}

enum abstract TypeToken(Int) to Int {
  var Display = 28;
  var Title = 20;
  var Heading = 15;
  var Body = 13;
  var Label = 12;
  var Caption = 11;
}

enum abstract SpaceToken(Int) to Int {
  var S2 = 2; var S4 = 4; var S8 = 8; var S12 = 12;
  var S16 = 16; var S24 = 24; var S32 = 32; var S48 = 48; var S64 = 64;
}
```

---

## 3. The Compiler

### 3.1 Compilation Pipeline

```
Source → Tokenize → Parse → IR → Optimize → Emit Bytecode
```

Each stage is a pure function. Each stage is independently testable.

### 3.2 Source Language (Cartridge DSL)

A minimal Lisp-like syntax (inspired by Fennel, homoiconic like Valoric's Lisp.hx):

```lisp
; @title Pixel Jumper
; @author s3nik
; @resolution 256 240

(screen 256 240
  (palette pico-8)
  
  (layer background
    (tilemap "bg-tiles" 32 30))
    
  (layer game
    (sprite "player" :x 128 :y 120)
    (layout row :gap 8 :align center
      (sprite "enemy1" :x 50 :y 40)
      (sprite "enemy2" :x 100 :y 40)))
      
  (layer ui
    (text "SCORE: 0" :x 4 :y 4 :size label)
    (layout row :gap 4
      (text "HP:" :x 200 :y 4)
      (sprite "heart" :x 220 :y 4)
      (sprite "heart" :x 232 :y 4))))
      
  (script on-update
    (if (btn "right")
      (set-x (+ (get-x player) 1))))
```

### 3.3 Bytecode Format

```haxe
// Opcodes — closed enum, exhaustive match in VM
enum Opcode;
  // Stack ops
  Const(value:Value);     // Push constant
  Pop;                    // Discard top
  
  // Variable ops
  GetLocal(slot:Int);     // Read local variable
  SetLocal(slot:Int);     // Write local variable
  GetGlobal(name:String); // Read global
  SetGlobal(name:String); // Write global
  
  // Arithmetic
  Add; Sub; Mul; Div; Mod;
  Neg;                    // Unary negate
  
  // Comparison
  Eq; Ne; Lt; Gt; Le; Ge;
  
  // Logical
  Not; And; Or;
  
  // Control flow
  Jump(offset:Int);       // Unconditional jump
  JumpIfFalse(offset:Int);// Conditional jump
  Call(argc:Int);         // Call function
  
  // Host API (the VM's only I/O)
  HostCall(name:String, argc:Int);  // Call host function (draw, input, audio)
  
  // Stack machine return
  Return;                 // Return from function
  
  // Graphics host calls (resolved at compile time)
  Cls(color:Int);         // Clear screen
  Pset(x:Int, y:Int, c:Int);  // Set pixel
  Line(x0:Int, y0:Int, x1:Int, y1:Int, c:Int);
  Rect(x:Int, y:Int, w:Int, h:Int, c:Int);
  Rectb(x:Int, y:Int, w:Int, h:Int, c:Int);
  Circ(cx:Int, cy:Int, r:Int, c:Int);
  Circb(cx:Int, cy:Int, r:Int, c:Int);
  Print(text:String, x:Int, y:Int, c:Int);
  Spr(n:Int, x:Int, y:Int);   // Draw sprite
```

### 3.4 Value Type (VM Runtime Values)

```haxe
// VM values — discriminated union, no null, no undefined
enum Value;
  VNull;                          // Explicit "no value"
  VBool(b:Bool);
  VInt(i:Int);                    // Integer only — no floats in the VM
  VString(s:String);
  VFunction(fn:VMFunction);       // Callable
  VHostFn(name:String, arity:Int); // Host function reference
  VArray(items:Array<Value>);     // Dynamic array
  VMap(fields:Map<String,Value>); // String-keyed map
```

---

## 4. The VM Runtime

### 4.1 Architecture: Stack-Based, Register-Lite

```haxe
class VM {
  // The value stack — all arithmetic and comparison happens here
  var stack:Array<Value>;
  
  // Call frames — function invocation stack
  var frames:Array<CallFrame>;
  
  // Global namespace
  var globals:Map<String, Value>;
  
  // Host API — the only way the VM touches the outside world
  var host:HostAPI;
  
  // Memory — linear RAM for cartridge data (sprites, maps, sounds)
  var ram:Memory;
  
  // Graphics state
  var framebuffer:Framebuffer;
  
  // Execution
  function execute(chunk:Chunk):Void;
  function dispatch():Void;  // Main opcode dispatch — exhaustive match
}
```

### 4.2 The Host API (The VM's Only I/O Boundary)

The VM is pure. It has no direct access to canvas, audio, keyboard, or network. All I/O goes through the host API — a fixed interface that the render target implements.

```haxe
interface HostAPI {
  // Graphics
  function cls(color:Int):Void;
  function pset(x:Int, y:Int, c:Int):Void;
  function pget(x:Int, y:Int):Int;
  function line(x0:Int, y0:Int, x1:Int, y1:Int, c:Int):Void;
  function rect(x:Int, y:Int, w:Int, h:Int, c:Int):Void;
  function rectb(x:Int, y:Int, w:Int, h:Int, c:Int):Void;
  function circ(cx:Int, cy:Int, r:Int, c:Int):Void;
  function circb(cx:Int, cy:Int, r:Int, c:Int):Void;
  function print(text:String, x:Int, y:Int, c:Int):Void;
  function spr(n:Int, x:Int, y:Int):Void;
  
  // Input
  function btn(id:String):Bool;
  function btnp(id:String):Bool;  // Edge-triggered
  
  // Audio
  function sfx(n:Int):Void;
  function music(n:Int):Void;
  
  // System
  function time():Int;            // ms since cartridge start
  function stat(n:Int):Int;       // System stats
}
```

### 4.3 The Framebuffer

```haxe
// Indexed-color framebuffer — the VM writes pixels, the target reads them
class Framebuffer {
  public var width:Int;
  public var height:Int;
  public var pixels:Array<Int>;      // Color index per pixel
  public var palette:Array<Int>;     // Index → 0xRRGGBB
  
  public function new(width:Int, height:Int, palette:Array<Int>);
  public function clear(color:Int):Void;
  public function setPixel(x:Int, y:Int, color:Int):Void;
  public function getPixel(x:Int, y:Int):Int;
  // Drawing primitives — all integer math, no anti-aliasing
  public function drawLine(x0:Int, y0:Int, x1:Int, y1:Int, c:Int):Void;
  public function drawRect(x:Int, y:Int, w:Int, h:Int, c:Int):Void;
  public function drawRectBorder(x:Int, y:Int, w:Int, h:Int, c:Int):Void;
  public function drawCircle(cx:Int, cy:Int, r:Int, c:Int):Void;
  public function drawCircleBorder(cx:Int, cy:Int, r:Int, c:Int):Void;
}
```

---

## 5. The Layout Engine (The Gen UI Practice Surface)

This is the differentiator. The layout engine takes the IR and produces a concrete layout tree — the same way a browser's layout engine takes CSS box model and produces a box tree.

### 5.1 Layout Algorithm (Flex-Inspired, Integer-Only)

```haxe
class LayoutEngine {
  // The core: IR LayoutNode → measured LayoutBox
  // Pure function. No mutation of input. Returns new tree.
  public function layout(node:LayoutNode, constraints:Constraints):LayoutBox;
  
  // Measure pass: compute intrinsic sizes
  private function measure(node:LayoutNode):SizeSpec;
  
  // Arrange pass: position children within parent
  private function arrange(node:LayoutNode, box:LayoutBox):Void;
  
  // Token resolution: Size → integer pixels
  public function resolveSize(size:Size, available:Int):Int;
}

// A measured, positioned box — the output of the layout engine
typedef LayoutBox = {
  x:Int, y:Int,           // Position (integer px, no sub-pixel)
  width:Int, height:Int,  // Size (integer px)
  node:LayoutNode,        // Back-reference to IR
  children:Array<LayoutBox>,
}

// Layout constraints from parent
typedef Constraints = {
  minWidth:Int, maxWidth:Int,
  minHeight:Int, maxHeight:Int,
}
```

### 5.2 Gen UI: From Intent to Layout

The practice workflow:

1. **Describe** a screen in the cartridge DSL (IR)
2. **Compile** IR → layout tree (the layout engine runs)
3. **Resolve** tokens → concrete pixels
4. **Render** to target (canvas, React, etc.)

The gen UI angle: a prompt or seed can *generate* the IR, and the layout engine handles the rest. Change the IR, the layout re-flows. This is the same pipeline Valoric uses for generative web building — just practiced in a constrained, understandable domain.

### 5.3 Layout Construction Rules

1. **No floats.** All positions and sizes are integers. Fractional units (`Fr`) are resolved to integers with deterministic rounding.
2. **No overflow.** Content that exceeds parent bounds is clipped, not wrapped (unless `wrap` is set).
3. **Deterministic.** Same IR + same constraints = same layout. Always.
4. **Token-only.** Spacing, sizes, and colors come from the token seam. No literals in layout code.
5. **Exhaustive.** Every `LayoutDir`, every `Align`, every `Size` variant must be handled. The compiler enforces this.

---

## 6. Render Targets

### 6.1 Canvas 2D Target (Primary)

```haxe
class Canvas2DHost implements HostAPI {
  var ctx:js.html.CanvasRenderingContext2D;
  var canvas:js.html.CanvasElement;
  var fb:Framebuffer;
  
  // Paints the framebuffer to the canvas at scale
  public function present(scale:Int):Void;
  
  // All HostAPI methods write to the framebuffer
  // present() blits the framebuffer to the canvas
}
```

### 6.2 WebGL CRT Target (The "Glow")

```haxe
class CrtGLHost implements HostAPI {
  var gl:js.html.webglRenderingContext;
  var shader:CRTShader;
  var fb:Framebuffer;
  
  // CRT post-processing: scanlines, curvature, vignette, chromatic aberration
  public function present():Void;
}
```

### 6.3 React Target (Future — Valoric Integration)

```haxe
// The IR → React component tree. Same IR, different target.
// This is where the gen UI practice pays off for Valoric.
class ReactHost implements HostAPI {
  // Layout engine output → React Flexbox
  // Sprites → <img> or <canvas>
  // Text → <span> with token-resolved styles
}
```

---

## 7. PHP Backend (The Boring Part, On Purpose)

### 7.1 Why PHP?

- Zero config. `php -S localhost:8080` and you're running.
- SQLite built in. No database server.
- The innovation is in the Haxe VM, not the backend.
- Boring = fast iteration = startup speed.

### 7.2 API Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| `GET` | `/api/cartridges` | List (filters: type, sort, limit, offset) |
| `POST` | `/api/cartridges` | Create |
| `GET` | `/api/cartridge/{id\|slug}` | Read (increments plays) |
| `PUT` | `/api/cartridge/{id\|slug}` | Update |
| `DELETE` | `/api/cartridge/{id\|slug}` | Delete |
| `GET` | `/api/community?action=feed` | Community feed |
| `GET` | `/api/community?action=trending` | Trending |
| `GET` | `/api/community?action=stats` | Global stats |
| `GET` | `/api/comments?cartridge_id={id}` | Get comments |
| `POST` | `/api/comments` | Add comment |
| `POST` | `/api/likes` | Like |
| `DELETE` | `/api/likes/{id}` | Unlike |
| `POST` | `/api/upload` | File upload |
| `GET` | `/api/health` | Health check |

### 7.3 Database Schema

```sql
CREATE TABLE cartridges (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  slug TEXT UNIQUE NOT NULL,
  title TEXT NOT NULL,
  author TEXT DEFAULT 'Anonymous',
  type TEXT DEFAULT '2d',          -- 1d, 2d, 25d
  description TEXT DEFAULT '',
  code TEXT DEFAULT '',             -- Cartridge DSL source
  ir_json TEXT DEFAULT '',          -- Compiled IR (JSON, for caching)
  bytecode BLOB DEFAULT NULL,       -- Compiled bytecode (binary)
  sprites TEXT DEFAULT '[]',        -- JSON array of sprite refs
  maps TEXT DEFAULT '[]',           -- JSON array of tilemap refs
  sounds TEXT DEFAULT '[]',         -- JSON array of sound refs
  thumbnail TEXT DEFAULT NULL,
  plays INTEGER DEFAULT 0,
  likes INTEGER DEFAULT 0,
  is_public INTEGER DEFAULT 0,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE users (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  username TEXT UNIQUE NOT NULL,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE comments (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  cartridge_id INTEGER NOT NULL,
  user_id INTEGER DEFAULT 0,
  body TEXT NOT NULL,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (cartridge_id) REFERENCES cartridges(id) ON DELETE CASCADE
);

CREATE TABLE likes (
  cartridge_id INTEGER NOT NULL,
  user_id INTEGER NOT NULL,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (cartridge_id, user_id),
  FOREIGN KEY (cartridge_id) REFERENCES cartridges(id) ON DELETE CASCADE
);

CREATE INDEX idx_cartridges_public ON cartridges(is_public, created_at);
CREATE INDEX idx_cartridges_plays ON cartridges(plays);
CREATE INDEX idx_comments_cartridge ON comments(cartridge_id);
```

---

## 8. Project Structure

```
haxe-fantasy-vm/
├── README.md                   # This spec + quick start
├── build.hxml                  # Haxe build config
├── router.php                  # PHP front controller
│
├── src/                        # Haxe source (the VM + compiler + layout)
│   ├── Main.hx                 # Entry point — wires everything together
│   ├── ir/                     # Intermediate Representation
│   │   ├── Ir.hx               # Core IR types (NodeKind, Cartridge, etc.)
│   │   ├── Token.hx            # Token seam (colors, type, spacing)
│   │   ├── LayoutIr.hx         # Layout-specific IR nodes
│   │   └── Value.hx            # VM value type
│   │
│   ├── compiler/               # The compiler pipeline
│   │   ├── Tokenizer.hx        # Source → tokens
│   │   ├── Parser.hx           # Tokens → IR
│   │   ├── Optimizer.hx        # IR → optimized IR
│   │   ├── Emitter.hx          # IR → bytecode
│   │   └── Chunk.hx            # Bytecode chunk format
│   │
│   ├── vm/                     # The VM runtime
│   │   ├── VM.hx               # Core VM (stack machine, dispatch loop)
│   │   ├── HostAPI.hx          # Host interface
│   │   ├── Framebuffer.hx      # Indexed-color pixel buffer
│   │   ├── Memory.hx           # Linear RAM
│   │   └── Palette.hx          # Color palette management
│   │
│   ├── layout/                 # The layout engine (gen UI practice)
│   │   ├── LayoutEngine.hx     # Core layout algorithm
│   │   ├── LayoutBox.hx        # Measured box type
│   │   ├── Constraints.hx      # Layout constraints
│   │   └── Resolve.hx          # Token resolution
│   │
│   ├── host/                   # Render target implementations
│   │   ├── Canvas2DHost.hx     # Canvas 2D target
│   │   ├── CrtGLHost.hx        # WebGL CRT target
│   │   └── DebugHost.hx        # Headless test target
│   │
│   └── cartridge/              # Cartridge management
│       ├── Cartridge.hx        # Cartridge type + lifecycle
│       ├── Library.hx          # Built-in cartridges
│       └── Serializer.hx       # Save/load (JSON + binary)
│
├── www/                        # Browser output (Haxe compiles here)
│   ├── index.html              # Console UI
│   ├── vm.js                   # Compiled Haxe → JS
│   ├── css/
│   │   └── console.css         # Console chrome styling
│   └── assets/
│       ├── palettes/           # Color palette JSON files
│       ├── sprites/            # Default sprite sheets
│       └── fonts/              # Bitmap fonts
│
├── api/                        # PHP API
│   └── index.php               # REST API router + handlers
│
├── sqlite/                     # Database
│   └── schema.php              # Schema + seed data
│
├── data/                       # Runtime data
│   └── cartridges/             # User uploads
│
├── tests/                      # Haxe tests
│   ├── TestIr.hx               # IR type tests
│   ├── TestCompiler.hx         # Compiler pipeline tests
│   ├── TestVM.hx               # VM execution tests
│   ├── TestLayout.hx           # Layout engine tests
│   └── TestFramebuffer.hx      # Framebuffer tests
│
└── docs/
    ├── SPEC.md                 # This document
    ├── CARTRIDGE_DSL.md        # Cartridge language reference
    ├── BYTECODE.md             # Bytecode format reference
    └── LAYOUT.md               # Layout engine reference
```

---

## 9. Type-Safety Mandate (Matt Pocock Rules)

Every Haxe source file follows these rules:

1. **Discriminated unions for all state.** `NodeKind`, `Value`, `Opcode`, `Size`, `Align`, `LayoutDir` — all enums. No `enum abstract` with loose conversions where it matters.
2. **Exhaustive pattern matching.** Every `switch` on an enum must handle every constructor. Haxe's compiler enforces this. No `default` branch where it would hide a missing case.
3. **No `null` in the VM.** The `Value` enum has `VNull` for explicit "no value". No Haxe `null` leaks into VM state.
4. **No floats in layout.** `LayoutBox.x`, `y`, `width`, `height` are all `Int`. The `Size.Fr` fractional unit is resolved to integer at layout time.
5. **Readonly where it matters.** Cartridge IR is immutable after construction. The layout engine returns new trees, never mutates input.
6. **Parse at boundaries.** The tokenizer/parser are the only places that touch raw strings. Everything downstream is typed.
7. **No `untyped` or `Reflect` in production paths.** Haxe's reflection is for debug tools only, never in the VM dispatch loop.

---

## 10. Build Order (Atomic, Red-Before-Green)

### Phase 1: IR + Token Seam (The Foundation)
- [ ] `ir/Ir.hx` — NodeKind, Cartridge, LayoutNode, all IR types
- [ ] `ir/Token.hx` — ColorToken, TypeToken, SpaceToken
- [ ] `ir/Value.hx` — VM Value enum
- [ ] Tests: IR construction, token resolution, value equality

### Phase 2: Compiler Pipeline (Source → IR → Bytecode)
- [ ] `compiler/Tokenizer.hx` — Source → token array
- [ ] `compiler/Parser.hx` — Tokens → IR
- [ ] `compiler/Emitter.hx` — IR → bytecode chunk
- [ ] `compiler/Chunk.hx` — Bytecode chunk format
- [ ] Tests: tokenize known source, parse known tokens, emit known IR

### Phase 3: VM Runtime (Execute Bytecode)
- [ ] `vm/VM.hx` — Stack machine + dispatch loop
- [ ] `vm/Framebuffer.hx` — Indexed-color buffer + drawing
- [ ] `vm/Memory.hx` — Linear RAM
- [ ] `vm/HostAPI.hx` — Host interface
- [ ] Tests: arithmetic, control flow, host calls, drawing ops

### Phase 4: Layout Engine (Gen UI Practice)
- [ ] `layout/LayoutEngine.hx` — Core algorithm
- [ ] `layout/LayoutBox.hx` — Measured box
- [ ] `layout/Resolve.hx` — Token resolution
- [ ] Tests: row layout, column layout, nested layout, grid layout

### Phase 5: Render Targets (Paint Pixels)
- [ ] `host/Canvas2DHost.hx` — Canvas 2D target
- [ ] `host/CrtGLHost.hx` — WebGL CRT target
- [ ] `host/DebugHost.hx` — Headless test target
- [ ] Tests: framebuffer → canvas blit, CRT shader compile

### Phase 6: PHP Backend (Persistence)
- [ ] `router.php` — Front controller
- [ ] `api/index.php` — REST API
- [ ] `sqlite/schema.php` — Schema + seed
- [ ] Tests: API endpoints, CRUD, seed data

### Phase 7: Console UI (The Face)
- [ ] `www/index.html` — Console chrome
- [ ] `www/css/console.css` — Token-resolved styling
- [ ] `src/Main.hx` — Wire VM + layout + host + UI
- [ ] Tests: cartridge load → IR → layout → render

### Phase 8: Cartridges (Content)
- [ ] `src/cartridge/Library.hx` — Built-in cartridges
- [ ] `src/cartridge/Serializer.hx` — Save/load
- [ ] 3+ demo cartridges (1D, 2D, 2.5D)

---

## 11. The "Why This Matters" (Startup Skill Practice)

This project practices the exact skills that win in the generative UI startup space:

1. **IR-first thinking.** Don't write UI. Write a description of UI, then compile it to UI. This is what v0, Lovable, and MagicPatterns do — but done *right*, with a typed IR and exhaustive matching.

2. **Layout as a compiler pass.** Layout isn't CSS. It's a function: `IR → Constraints → Box Tree`. Understanding this at the integer level (no floats, no browser quirks) makes you dangerous.

3. **Multi-target emission.** Today the target is a canvas. Tomorrow it's React. The IR doesn't change. This is Valoric D108 in practice.

4. **Token-only design.** No magic numbers. Every pixel is accounted for. This is what separates professional tools from hobbyist toys (the Face Law).

5. **Deterministic everything.** Same input → same output. Always. This is what makes generative UI *reliable* enough to sell.

6. **Boring backend, innovative frontend.** PHP + SQLite for persistence. All the innovation is in the Haxe compiler pipeline. This is the right resource allocation for a startup.

---

## 12. Refusal List (Named, Zero Bytes)

These constructs are refused by name:

1. **`untyped` in VM dispatch** — the hot path is fully typed
2. **`Reflect.callMethod` in VM** — host calls are direct, not reflective
3. **Floats in layout** — `LayoutBox` fields are `Int` only
4. **Hex literals in component code** — colors come from `ColorToken`
5. **Px literals in layout code** — spacing comes from `SpaceToken`
6. **`null` in VM state** — use `VNull` explicitly
7. **`default` branch in exhaustive enum switches** — Haxe enforces completeness
8. **jQuery** — this is a Haxe project. The DOM is touched only through the host API.
9. **A second token set** — one seam, one source of truth
10. **Sub-pixel rendering** — integer pixels only, no anti-aliasing in the VM

---

*Built to practice the skills that matter. Not a toy — a gym.*
