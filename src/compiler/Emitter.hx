/**
 * Emitter.hx — ResolvedCartridge → Bytecode.
 *
 * Walks the resolved IR (absolute positions) and emits bytecode.
 * Pure function: same IR → same bytes. Deterministic.
 *
 * The resolver already positioned everything. The emitter just translates
 * positions into draw calls.
 */
package compiler;

import ir.Ir;
import ir.Value;
import layout.LayoutResolver;
import compiler.Opcode;

class Emitter {
  var chunk:Chunk;

  public function new() {
    this.chunk = new Chunk();
  }

  /**
   * Emit bytecode for a ResolvedCartridge.
   * Draw order: clear → tilemaps → sprites → texts → effects.
   */
  public function emitResolved(resolved:ResolvedCartridge):Chunk {
    chunk = new Chunk();

    // Clear screen to color index 0
    chunk.emit(Cls(0));

    // Draw tilemaps (background layer)
    for (tilemap in resolved.tilemaps) {
      emitTilemap(tilemap);
    }

    // Draw sprites (at resolved positions)
    for (sprite in resolved.sprites) {
      emitSprite(sprite);
    }

    // Draw texts (at resolved positions)
    for (text in resolved.texts) {
      emitText(text);
    }

    // Draw effects
    for (effect in resolved.effects) {
      emitEffect(effect);
    }

    chunk.emit(Return);
    return chunk;
  }

  // ═══════════════════════════════════════════
  // Sprite → draw call at resolved position
  // ═══════════════════════════════════════════

  function emitSprite(sprite:ResolvedSprite):Void {
    // Draw sprite as a colored rect block (placeholder for real sprite sheet)
    // Color index based on frame, position from resolver
    var colorIdx = (sprite.frame % 15) + 1; // Avoid 0 (transparent)
    chunk.emit(Const(chunk.addConstant(VInt(sprite.x))));
    chunk.emit(Const(chunk.addConstant(VInt(sprite.y))));
    chunk.emit(Const(chunk.addConstant(VInt(sprite.width))));
    chunk.emit(Const(chunk.addConstant(VInt(sprite.height))));
    chunk.emit(Rect(sprite.x, sprite.y, sprite.width, sprite.height, colorIdx));

    // Draw a border to make it visible
    chunk.emit(Rectb(sprite.x, sprite.y, sprite.width, sprite.height, 7)); // white border
  }

  // ═══════════════════════════════════════════
  // Text → print at resolved position
  // ═══════════════════════════════════════════

  function emitText(text:ResolvedText):Void {
    chunk.emit(Print(text.content, text.x, text.y, text.color));
  }

  // ═══════════════════════════════════════════
  // Tilemap → draw tiles at resolved position
  // ═══════════════════════════════════════════

  function emitTilemap(tilemap:ResolvedTilemap):Void {
    // Draw each tile as a small rect
    for (row in 0...tilemap.rows) {
      for (col in 0...tilemap.cols) {
        var idx = row * tilemap.cols + col;
        if (idx >= tilemap.tiles.length) break;
        var tileId = tilemap.tiles[idx];
        if (tileId == 0) continue; // 0 = empty
        var tx = tilemap.x + col * tilemap.tileSize;
        var ty = tilemap.y + row * tilemap.tileSize;
        var colorIdx = (tileId % 15) + 1;
        chunk.emit(Rect(tx, ty, tilemap.tileSize, tilemap.tileSize, colorIdx));
      }
    }
  }

  // ═══════════════════════════════════════════
  // Effect → emit effect bytecode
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

  // ═══════════════════════════════════════════
  // Legacy: emit from raw Cartridge (pre-resolution)
  // Kept for tests but not used in main pipeline.
  // ═══════════════════════════════════════════

  public function emitCartridge(cart:Cartridge):Chunk {
    chunk = new Chunk();
    chunk.emit(Cls(0));

    for (tilemap in cart.tilemaps) {
      var resolved:TilemapNode = tilemap;
      // Draw as generic rects
      chunk.emit(Const(chunk.addConstant(VInt(tilemap.cols))));
      chunk.emit(Const(chunk.addConstant(VInt(tilemap.rows))));
    }

    for (sprite in cart.sprites) {
      chunk.emit(Spr(sprite.frame, sprite.x, sprite.y));
      chunk.emit(Rect(sprite.x, sprite.y, sprite.width, sprite.height, 3));
      chunk.emit(Rectb(sprite.x, sprite.y, sprite.width, sprite.height, 7));
    }

    for (text in cart.texts) {
      chunk.emit(Print(text.content, text.x, text.y, text.color));
    }

    chunk.emit(Return);
    return chunk;
  }
}
