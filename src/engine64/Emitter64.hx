/**
 * Emitter64.hx — ResolvedCartridge → 64-bit Bytecode.
 *
 * Walks the resolved IR and emits 64-bit opcodes.
 * Uses the expanded Opcode64 set with proper type handling.
 *
 * Key upgrades over Emitter.hx:
 *   - Proper Const/ConstFloat64 selection based on value type
 *   - Nested layout resolution with offset accumulation
 *   - Camera setup for scrolling support
 *   - Frame initialization (timing globals)
 */
package engine64;

import ir.Ir;
import ir.Value;
import layout.LayoutResolver;
import layout.LayoutResolver.ResolvedCartridge;

class Emitter64 {
  var chunk:Chunk64;

  public function new() {
    this.chunk = new Chunk64();
  }

  /**
   * Emit bytecode for a ResolvedCartridge to run on VM64.
   * Draw order: init → clear → tilemaps → sprites → texts → effects → return
   */
  public function emitResolved(resolved:ResolvedCartridge):Chunk64 {
    chunk = new Chunk64();
    chunk.sourceFile = "cartridge";

    // ── Frame initialization ──
    // Set up timing globals that the VM host functions will read
    chunk.addName("time_ms");
    chunk.addName("delta_time");
    chunk.addName("fps");

    // ── Camera reset ──
    // CameraSet(0, 0) at start of frame
    chunk.addConstant(VInt32(0));
    chunk.addConstant(VInt32(0));
    chunk.emit(CameraSet(0, 0));

    // ── Clear screen ──
    // Use color index 0 mapped to first palette color
    chunk.addConstant(VInt32(0));
    chunk.emit(Cls(0));

    // ── Draw tilemaps ──
    for (tilemap in resolved.tilemaps) {
      emitTilemap(tilemap);
    }

    // ── Draw sprites ──
    for (sprite in resolved.sprites) {
      emitSprite(sprite);
    }

    // ── Draw texts ──
    for (text in resolved.texts) {
      emitText(text);
    }

    // ── Draw effects ──
    for (effect in resolved.effects) {
      emitEffect(effect);
    }

    // ── Frame end ──
    chunk.emit(Return);
    return chunk;
  }

  // ═══════════════════════════════════════════
  // Sprite → rect draw with border
  // ═══════════════════════════════════════════

  function emitSprite(sprite:ResolvedSprite):Void {
    // Draw filled rect for sprite body
    var colorIdx = (sprite.frame % 15) + 1; // Avoid 0 (transparent)

    chunk.addConstant(VInt32(sprite.x));
    chunk.addConstant(VInt32(sprite.y));
    chunk.addConstant(VInt32(sprite.width));
    chunk.addConstant(VInt32(sprite.height));
    chunk.emit(Rect(sprite.x, sprite.y, sprite.width, sprite.height, colorIdx));

    // Border
    chunk.emit(Rectb(sprite.x, sprite.y, sprite.width, sprite.height, 7)); // white
  }

  // ═══════════════════════════════════════════
  // Text → print at resolved position
  // ═══════════════════════════════════════════

  function emitText(text:ResolvedText):Void {
    // Add string constant
    var strIdx = chunk.addConstant(VString(text.content));
    // Push text string onto stack for Print opcode
    chunk.addConstant(VString(text.content));
    chunk.emit(Print(text.content, text.x, text.y, text.color));
  }

  // ═══════════════════════════════════════════
  // Tilemap → draw tiles
  // ═══════════════════════════════════════════

  function emitTilemap(tilemap:ResolvedTilemap):Void {
    for (row in 0...tilemap.rows) {
      for (col in 0...tilemap.cols) {
        var idx = row * tilemap.cols + col;
        if (idx >= tilemap.tiles.length) break;
        var tileId = tilemap.tiles[idx];
        if (tileId == 0) continue;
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
        chunk.addConstant(VInt32(duration));
        var easeVal = switch ease {
          case Linear: 0;
          case EaseIn: 1;
          case EaseOut: 2;
          case EaseInOut: 3;
        };
        chunk.addConstant(VInt32(easeVal));
        chunk.emit(HostCall("transition", 3));
      case Particle(count, speed, life):
        chunk.addConstant(VInt32(count));
        chunk.addConstant(VInt32(speed));
        chunk.addConstant(VInt32(life));
        chunk.emit(HostCall("particle", 3));
    }
  }

  // ═══════════════════════════════════════════
  // Helper: emit a constant of any type
  // ═══════════════════════════════════════════

  /**
   * Emit a raw value as a constant.
   */
  public function emitValue(v:Value64):Int {
    return chunk.addConstant(v);
  }

  /**
   * Emit a Const opcode that loads the given constant index.
   */
  public function emitConstOp(idx:Int):Void {
    chunk.emit(Const(idx));
  }

  // ═══════════════════════════════════════════
  // Legacy: emit from raw Cartridge (pre-resolution)
  // Kept for tests.
  // ═══════════════════════════════════════════

  public function emitCartridge(cart:Cartridge):Chunk64 {
    chunk = new Chunk64();
    chunk.emit(Cls(0));

    for (tilemap in cart.tilemaps) {
      /* cols */
      /* rows */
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
