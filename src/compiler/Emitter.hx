/**
 * Emitter.hx — IR (Cartridge) → Bytecode.
 *
 * Walks the Cartridge from Ir.hx and emits bytecode into a Chunk.
 * Pure function: same IR → same bytes. Deterministic.
 *
 * The IR is the source of truth. No intermediate types.
 */
package compiler;

import ir.Ir;
import ir.Value;
import compiler.Opcode;

class Emitter {
  var chunk:Chunk;

  public function new() {
    this.chunk = new Chunk();
  }

  // Emit bytecode for a Cartridge (from Ir.hx)
  public function emitCartridge(cart:Cartridge):Chunk {
    chunk = new Chunk();

    // Emit screen setup
    emitScreen(cart.screen);

    // Emit layers (sorted by z-index)
    var sortedLayers = cart.layers.copy();
    sortedLayers.sort((a, b) -> a.zIndex - b.zIndex);
    for (layer in sortedLayers) {
      emitLayer(layer);
    }

    // Emit tilemaps (background elements)
    for (tilemap in cart.tilemaps) {
      emitTilemap(tilemap);
    }

    // Emit sprites
    for (sprite in cart.sprites) {
      emitSprite(sprite);
    }

    // Emit texts
    for (text in cart.texts) {
      emitText(text);
    }

    // Emit layout calculations
    for (layout in cart.layouts) {
      emitLayout(layout);
    }

    // Emit effects
    for (effect in cart.effects) {
      emitEffect(effect);
    }

    chunk.emit(Return);
    return chunk;
  }

  // ═══════════════════════════════════════════
  // Screen → clear + setup
  // ═══════════════════════════════════════════

  function emitScreen(screen:ScreenNode):Void {
    // Push screen dimensions as constants for the VM to read
    chunk.addConstant(VInt(screen.width));
    chunk.addConstant(VInt(screen.height));
    // Clear screen to color index 0 (background)
    chunk.emit(Cls(0));
  }

  // ═══════════════════════════════════════════
  // Layer → layer setup
  // ═══════════════════════════════════════════

  function emitLayer(layer:LayerNode):Void {
    chunk.addConstant(VString(layer.name));
    chunk.emit(Const(chunk.addConstant(VBool(layer.visible))));
    chunk.emit(Const(chunk.addConstant(VInt(layer.zIndex))));
  }

  // ═══════════════════════════════════════════
  // Tilemap → draw tiles
  // ═══════════════════════════════════════════

  function emitTilemap(tilemap:TilemapNode):Void {
    chunk.addConstant(VString(tilemap.name));
    chunk.emit(Const(chunk.addConstant(VInt(tilemap.x))));
    chunk.emit(Const(chunk.addConstant(VInt(tilemap.y))));
    chunk.emit(Const(chunk.addConstant(VInt(tilemap.cols))));
    chunk.emit(Const(chunk.addConstant(VInt(tilemap.rows))));
    chunk.emit(Const(chunk.addConstant(VInt(tilemap.tileSize))));

    // Emit tile data
    for (tile in tilemap.tiles) {
      chunk.emit(Const(chunk.addConstant(VInt(tile))));
    }

    // Emit tilemap draw call
    chunk.emit(HostCall("tilemap", 5));
  }

  // ═══════════════════════════════════════════
  // Sprite → draw sprite
  // ═══════════════════════════════════════════

  function emitSprite(sprite:SpriteNode):Void {
    // Push sprite data onto the stack
    chunk.emit(Const(chunk.addConstant(VString(sprite.name))));
    chunk.emit(Const(chunk.addConstant(VInt(sprite.x))));
    chunk.emit(Const(chunk.addConstant(VInt(sprite.y))));
    chunk.emit(Const(chunk.addConstant(VInt(sprite.width))));
    chunk.emit(Const(chunk.addConstant(VInt(sprite.height))));
    chunk.emit(Const(chunk.addConstant(VInt(sprite.frame))));

    // Emit sprite draw call
    // Use frame index as sprite number for now
    chunk.emit(Spr(sprite.frame, sprite.x, sprite.y));
  }

  // ═══════════════════════════════════════════
  // Text → draw text
  // ═══════════════════════════════════════════

  function emitText(text:TextNode):Void {
    chunk.emit(Const(chunk.addConstant(VString(text.content))));
    chunk.emit(Const(chunk.addConstant(VInt(text.x))));
    chunk.emit(Const(chunk.addConstant(VInt(text.y))));
    chunk.emit(Print(text.content, text.x, text.y, text.color));
  }

  // ═══════════════════════════════════════════
  // Layout → emit layout setup bytecode
  // ═══════════════════════════════════════════

  function emitLayout(layout:LayoutNode):Void {
    // Emit layout direction as int
    var dirVal = switch layout.dir {
      case Row: 0;
      case Column: 1;
      case Stack: 2;
      case Grid: 3;
    };
    chunk.emit(Const(chunk.addConstant(VInt(dirVal))));

    // Emit layout dimensions
    var widthVal = switch layout.width {
      case Fixed(px): px;
      case Fill: -1;
      case Fit: -2;
      case Fr(f): f;
    };
    var heightVal = switch layout.height {
      case Fixed(px): px;
      case Fill: -1;
      case Fit: -2;
      case Fr(f): f;
    };
    chunk.emit(Const(chunk.addConstant(VInt(widthVal))));
    chunk.emit(Const(chunk.addConstant(VInt(heightVal))));

    // Emit padding and gap
    chunk.emit(Const(chunk.addConstant(VInt(layout.padding))));
    chunk.emit(Const(chunk.addConstant(VInt(layout.gap))));

    // Emit align/justify
    var alignVal = switch layout.align {
      case Start: 0;
      case Center: 1;
      case End: 2;
      case Stretch: 3;
      case SpaceBetween: 4;
    };
    var justifyVal = switch layout.justify {
      case Start: 0;
      case Center: 1;
      case End: 2;
      case Stretch: 3;
      case SpaceBetween: 4;
    };
    chunk.emit(Const(chunk.addConstant(VInt(alignVal))));
    chunk.emit(Const(chunk.addConstant(VInt(justifyVal))));

    // Emit children count
    chunk.emit(Const(chunk.addConstant(VInt(layout.children.length))));

    // Emit child nodes
    for (child in layout.children) {
      switch child {
        case LLayout(l):
          emitLayout(l);
        case LSprite(s):
          emitSprite(s);
        case LText(t):
          emitText(t);
        case LTilemap(t):
          emitTilemap(t);
      }
    }

    // Emit layout resolve call
    chunk.emit(HostCall("layout_resolve", 8));
  }

  // ═══════════════════════════════════════════
  // Effect → emit effect setup
  // ═══════════════════════════════════════════

  function emitEffect(effect:EffectNode):Void {
    switch effect.effect {
      case Shader(name, params):
        chunk.addConstant(VString(name));
        chunk.emit(HostCall("shader", 1));
      case Transition(name, duration, ease):
        chunk.addConstant(VString(name));
        chunk.emit(Const(chunk.addConstant(VInt(duration))));
        var easeVal = switch ease {
          case Linear: 0;
          case EaseIn: 1;
          case EaseOut: 2;
          case EaseInOut: 3;
        };
        chunk.emit(Const(chunk.addConstant(VInt(easeVal))));
        chunk.emit(HostCall("transition", 3));
      case Particle(count, speed, life):
        chunk.emit(Const(chunk.addConstant(VInt(count))));
        chunk.emit(Const(chunk.addConstant(VInt(speed))));
        chunk.emit(Const(chunk.addConstant(VInt(life))));
        chunk.emit(HostCall("particle", 3));
    }
  }
}
