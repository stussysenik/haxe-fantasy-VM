/**
 * Ir.hx — Core Intermediate Representation types.
 *
 * The IR is the single source of truth. Every pixel, layout, and
 * interaction descends from these types. Seven node kinds, closed set.
 * Adding one is a decision, not a convenience.
 *
 * Matt Pocock mandate: discriminated unions, exhaustive matching, no `any`.
 */
package ir;

// ═══════════════════════════════════════════════════════════════
// Node Kinds — The Seven Primitives (closed set)
// ═══════════════════════════════════════════════════════════════

enum NodeKind {
  Screen;       // Root node — the display surface
  Layer;        // A composited layer (background, game, UI, overlay)
  Sprite;       // A drawable image/animation
  Tilemap;      // A grid of tiles
  Text;         // Rendered text with typography
  Layout;       // A container that positions children (flex-like)
  Effect;       // A visual effect (shader, transition, particle)
}

// ═══════════════════════════════════════════════════════════════
// Layout IR
// ═══════════════════════════════════════════════════════════════

enum LayoutDir {
  Row;          // Horizontal flow
  Column;       // Vertical flow
  Stack;        // Absolute overlap (z-index)
  Grid;         // Row × Column grid
}

enum Align {
  Start;        // flex-start
  Center;       // center
  End;          // flex-end
  Stretch;      // stretch to fill
  SpaceBetween; // space-between
}

enum Size {
  Fixed(px:Int);        // Exact pixel size
  Fill;                 // Fill parent
  Fit;                  // Fit content
  Fr(fraction:Int);     // Fractional unit (1fr, 2fr, etc.)
}

// ═══════════════════════════════════════════════════════════════
// Cartridge IR — The top-level document
// ═══════════════════════════════════════════════════════════════

typedef CartridgeMeta = {
  title:String,
  author:String,
  version:String,
  slug:String,
  resolution:{ width:Int, height:Int },
  palette:Array<Int>,
}

typedef Cartridge = {
  meta:CartridgeMeta,
  screen:ScreenNode,
  layers:Array<LayerNode>,
  sprites:Array<SpriteNode>,
  tilemaps:Array<TilemapNode>,
  texts:Array<TextNode>,
  layouts:Array<LayoutNode>,
  effects:Array<EffectNode>,
  constraints:ConstraintManifest,
}

class CartridgeBuilder {
  public var meta:CartridgeMeta;
  public var screen:ScreenNode;
  public var layers:Array<LayerNode>;
  public var sprites:Array<SpriteNode>;
  public var tilemaps:Array<TilemapNode>;
  public var texts:Array<TextNode>;
  public var layouts:Array<LayoutNode>;
  public var effects:Array<EffectNode>;
  public var constraints:ConstraintManifest;

  public function new() {
    meta = {
      title: "Untitled",
      author: "Anonymous",
      version: "1.0.0",
      slug: "untitled",
      resolution: { width: 256, height: 240 },
      palette: [],
    };
    screen = {
      kind: Screen,
      width: 256,
      height: 240,
      palette: [],
    };
    layers = [];
    sprites = [];
    tilemaps = [];
    texts = [];
    layouts = [];
    effects = [];
    constraints = ConstraintManifestFactory.defaultManifest();
  }

  public function build():Cartridge {
    return {
      meta: meta,
      screen: screen,
      layers: layers,
      sprites: sprites,
      tilemaps: tilemaps,
      texts: texts,
      layouts: layouts,
      effects: effects,
      constraints: constraints,
    };
  }

  public function addSprite(s:SpriteNode) {
    sprites.push(s);
    return s;
  }

  public function addTilemap(t:TilemapNode) {
    tilemaps.push(t);
    return t;
  }

  public function addText(t:TextNode) {
    texts.push(t);
    return t;
  }

  public function addLayout(l:LayoutNode) {
    layouts.push(l);
    return l;
  }

  public function addLayer(l:LayerNode) {
    l.zIndex = layers.length;
    layers.push(l);
    return l;
  }

  public function addEffect(e:EffectNode) {
    effects.push(e);
    return e;
  }
}

// ═══════════════════════════════════════════════════════════════
// Screen Node
// ═══════════════════════════════════════════════════════════════

typedef ScreenNode = {
  kind:NodeKind,    // Must be Screen
  width:Int,
  height:Int,
  palette:Array<Int>,
}

// ═══════════════════════════════════════════════════════════════
// Layer Node
// ═══════════════════════════════════════════════════════════════

typedef LayerNode = {
  kind:NodeKind,    // Must be Layer
  name:String,
  visible:Bool,
  zIndex:Int,
}

// ═══════════════════════════════════════════════════════════════
// Sprite Node
// ═══════════════════════════════════════════════════════════════

typedef SpriteNode = {
  kind:NodeKind,    // Must be Sprite
  name:String,
  x:Int,
  y:Int,
  width:Int,
  height:Int,
  sheet:String,     // Reference to sprite sheet
  frame:Int,        // Animation frame index
  flipX:Bool,
  flipY:Bool,
}

// ═══════════════════════════════════════════════════════════════
// Tilemap Node
// ═══════════════════════════════════════════════════════════════

typedef TilemapNode = {
  kind:NodeKind,    // Must be Tilemap
  name:String,
  x:Int,
  y:Int,
  cols:Int,
  rows:Int,
  tileSize:Int,
  tiles:Array<Int>, // Flat array of tile indices
}

// ═══════════════════════════════════════════════════════════════
// Text Node
// ═══════════════════════════════════════════════════════════════

typedef TextNode = {
  kind:NodeKind,    // Must be Text
  content:String,
  x:Int,
  y:Int,
  size:Int,         // Token-resolved size (Body, Label, etc.)
  color:Int,        // Token-resolved color
}

// ═══════════════════════════════════════════════════════════════
// Layout Node — The gen UI practice surface
// ═══════════════════════════════════════════════════════════════

enum LayoutChild {
  LLayout(node:LayoutNode);
  LSprite(node:SpriteNode);
  LText(node:TextNode);
  LTilemap(node:TilemapNode);
}

typedef LayoutNode = {
  kind:NodeKind,    // Must be Layout
  dir:LayoutDir,
  width:Size,
  height:Size,
  padding:Int,
  gap:Int,
  align:Align,
  justify:Align,
  children:Array<LayoutChild>,
}

// ═══════════════════════════════════════════════════════════════
// Effect Node
// ═══════════════════════════════════════════════════════════════

enum EffectKind {
  Shader(name:String, params:Map<String, Float>);
  Transition(name:String, duration:Int, ease:Ease);
  Particle(count:Int, speed:Int, life:Int);
}

typedef EffectNode = {
  kind:NodeKind,    // Must be Effect
  effect:EffectKind,
}

// Easing — closed set (matches Valoric kernel/ir/Anim.hx)
enum Ease {
  Linear;
  EaseIn;
  EaseOut;
  EaseInOut;
}
