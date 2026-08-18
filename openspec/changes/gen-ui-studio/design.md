# Technical Design — Generative UI Studio

## Architecture

```
www/
  studio.html            # Gen UI studio (visual layout editor)
  js/studio.js           # Frontend wiring
  css/studio.css         # Token-resolved styling

src/
  layout/
    LayoutEditor.hx      # Visual layout editor (generates IR from manipulation)
    LayoutSerializer.hx  # Serialize/deserialize IR to/from JSON
```

## LayoutEditor.hx

The visual layout editor operates on the same `LayoutNode` IR that `LayoutEngine` consumes. The difference: instead of the author writing DSL, the studio generates IR from visual manipulation.

```haxe
class LayoutEditor {
  var cartridge:CartridgeBuilder;
  var selectedLayer:String;
  var selectedNode:Int;  // Index into current layer's children

  public function new();

  // Visual manipulation operations (each generates/updates IR)
  public function addLayer(name:String):Void;
  public function addLayout(dir:LayoutDir):LayoutNode;
  public function addSprite(name:String, x:Int, y:Int, w:Int, h:Int):SpriteNode;
  public function addText(content:String, x:Int, y:Int):TextNode;
  public function addTilemap(name:String, cols:Int, rows:Int, tileSize:Int):TilemapNode;

  // Layout operations
  public function setLayoutDir(node:LayoutNode, dir:LayoutDir):Void;
  public function setLayoutGap(node:LayoutNode, gap:Int):Void;
  public function setLayoutAlign(node:LayoutNode, align:Align):Void;
  public function setLayoutPadding(node:LayoutNode, padding:Int):Void;
  public function setChildSize(child:LayoutChild, size:Size):Void;

  // Move/resize (enforces constraints)
  public function moveNode(node:LayoutChild, x:Int, y:Int):Void;
  public function resizeNode(node:LayoutChild, w:Int, h:Int):Void;

  // Validation (real-time constraint checking)
  public function validate(node:LayoutChild):ValidationResult;

  // Get current IR
  public function getCartridge():Cartridge;

  // Switch to text view
  public function toDSL():String;
}
```

## LayoutSerializer.hx

Serializes the cartridge IR to/from JSON for save/load.

```haxe
class LayoutSerializer {
  public static function toJSON(cart:Cartridge):String;
  public static function fromJSON(json:String):Cartridge;
  public static function toDSL(cart:Cartridge):String;
  public static function fromDSL(source:String):Cartridge;
}
```

## Constraint Enforcement

The studio enforces the same constraints as the layout engine:

1. **Integer-only positions**: x, y, w, h must be integers (no floats)
2. **Token-only sizes**: size values must resolve from the type/spacing token seam
3. **Bounds checking**: positions must be within screen bounds (0-255 x, 0-239 y)
4. **Layout sizing**: every layout child must have a valid size (fixed, fill, fit, or fr)
5. **No overlap in row/column**: children are positioned by the layout engine, not freely placed

Constraint violations are shown visually:
- Red outline on invalid elements
- Tooltip with the specific constraint broken
- The canvas refuses to render until all constraints pass

## Studio UI Layout (60/30/10)

```
┌─────────────────────────────────────────────────────────────────┐
│  Status: Layer "game" selected | 3 sprites | 1 layout | 60fps   │ ← 10: status strip
├───────────────────────────────────────┬─────────────────────────┤
│                                       │  Properties             │
│                                       │  ─────────────────────  │
│         Canvas (256×240 @ 2×)        │  Layer: [game ▼]        │
│         ┌─────────────────────┐       │                         │
│         │  Layout: row        │       │  Selected: sprite       │
│         │  ┌───┐ ┌───┐ ┌───┐ │       │  x: [128] y: [120]     │
│         │  │ a │ │ b │ │ c │ │       │  w: [16]  h: [16]      │
│         │  └───┘ └───┘ └───┘ │       │  frame: [0]            │
│         └─────────────────────┘       │  color: [accent ▼]     │
│                                       │                         │
│                                       │  Layout Props           │
│                                       │  dir: [row ▼]          │
│  Layers: [+ Add Layer]                │  gap: [8]               │
│  □ background                         │  align: [center ▼]      │
│  ■ game                             │  padding: [0]            │
│  □ ui                                 │                         │
│                                       │  [Delete] [Duplicate]   │
├───────────────────────────────────────┴─────────────────────────┤
│  [Visual] [Text]  |  Save | Load | Publish                     │ ← 10: toolbar
└─────────────────────────────────────────────────────────────────┘
         ↑ 60: canvas                    ↑ 30: properties panel
```

## Visual ↔ Text Sync

The studio maintains one source of truth: the `Cartridge` IR.

- **Visual mode**: the author manipulates the canvas → IR is updated → canvas re-renders
- **Text mode**: the author edits DSL → IR is re-parsed → canvas re-renders
- Switching modes is instant: both modes read/write the same IR
- If text mode produces invalid IR, the studio refuses to switch back to visual mode until fixed

## Integration with Main64.hx

```haxe
// In Main64.hx boot():
untyped window.haxeLayoutEditor = layoutEditor;
untyped window.haxeStudioSerialize = LayoutSerializer.toJSON;
untyped window.haxeStudioDeserialize = LayoutSerializer.fromJSON;
untyped window.haxeStudioToDSL = LayoutSerializer.toDSL;
```

## Canvas Rendering in Studio

The studio uses `Canvas2DHost64` to render the cartridge, with additional overlay:
- Selection highlights (blue outline on selected element)
- Constraint violation highlights (red outline on invalid elements)
- Layout guidelines (showing row/column flow, gap, padding)
- Grid overlay (8-point grid for alignment reference)
