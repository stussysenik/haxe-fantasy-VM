/**
 * Emitter.hx — IR → Bytecode.
 *
 * Walks the parsed IR and emits bytecode into a Chunk.
 * Pure function: same IR → same bytes. Deterministic.
 */
package compiler;

import ir.Ir;
import ir.Value;
import compiler.Parser.ParsedCartridge;
import compiler.Parser.ParsedNode;

class Emitter {
  var chunk:Chunk;

  public function new() {
    this.chunk = new Chunk();
  }

  // Emit bytecode for a parsed cartridge
  public function emitCartridge(cart:ParsedCartridge):Chunk {
    // Emit metadata as constants
    chunk.addConstant(VString(cart.meta.title));
    chunk.addConstant(VString(cart.meta.author));

    // Emit each node
    for (node in cart.nodes) {
      emitNode(node);
    }

    chunk.emit(Return);
    return chunk;
  }

  function emitNode(node:ParsedNode):Void {
    switch node {
      case PScreen(w, h, palette):
        // Screen setup: push dimensions as constants
        chunk.addConstant(VInt(w));
        chunk.addConstant(VInt(h));

      case PLayer(name, visible, zIndex):
        chunk.addConstant(VString(name));
        chunk.emit(Const(chunk.addConstant(VBool(visible))));

      case PSprite(name, x, y, w, h):
        chunk.addConstant(VString(name));
        chunk.emit(Const(chunk.addConstant(VInt(x))));
        chunk.emit(Const(chunk.addConstant(VInt(y))));
        chunk.emit(Spr(0, x, y));  // Emit sprite draw

      case PTilemap(name, x, y, cols, rows):
        chunk.addConstant(VString(name));
        chunk.emit(Const(chunk.addConstant(VInt(cols))));
        chunk.emit(Const(chunk.addConstant(VInt(rows))));

      case PText(content, x, y, size, color):
        chunk.emit(Const(chunk.addConstant(VString(content))));
        chunk.emit(Const(chunk.addConstant(VInt(x))));
        chunk.emit(Const(chunk.addConstant(VInt(y))));
        chunk.emit(Print(content, x, y, color));

      case PLayout(dir, width, height, padding, gap, align, justify, children):
        // Layout nodes emit layout setup bytecode
        var dirVal = switch dir {
          case Row: 0;
          case Column: 1;
          case Stack: 2;
          case Grid: 3;
        };
        chunk.emit(Const(chunk.addConstant(VInt(dirVal))));
        // Emit children
        for (child in children) {
          emitNode(child);
        }
    }
  }
}
