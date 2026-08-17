/**
 * Chunk.hx — Bytecode chunk format.
 *
 * A chunk is a sequence of opcodes plus a constant pool.
 * The VM executes chunks. The compiler emits chunks.
 */
package compiler;

import ir.Value;

// ═══════════════════════════════════════════════════════════════
// Chunk — A block of bytecode
// ═══════════════════════════════════════════════════════════════

class Chunk {
  public var code:Array<Opcode>;          // The opcode stream
  public var constants:Array<Value>;      // Constant pool
  public var names:Array<String>;         // Global name table

  public function new() {
    code = [];
    constants = [];
    names = [];
  }

  // Emit an opcode, return its index
  public function emit(op:Opcode):Int {
    code.push(op);
    return code.length - 1;
  }

  // Add a constant to the pool, return its index
  public function addConstant(v:Value):Int {
    constants.push(v);
    return constants.length - 1;
  }

  // Add a global name, return its index
  public function addName(name:String):Int {
    var idx = names.indexOf(name);
    if (idx >= 0) return idx;
    names.push(name);
    return names.length - 1;
  }

  // Patch a jump target
  public function patchJump(idx:Int, target:Int) {
    code[idx] = Jump(target - idx - 1);
  }

  // Get the count of opcodes
  public var length(get, never):Int;
  function get_length() return code.length;
}
