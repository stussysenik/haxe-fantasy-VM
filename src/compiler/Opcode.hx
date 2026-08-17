/**
 * Opcode.hx — VM opcodes.
 *
 * Closed enum. Exhaustive match in VM dispatch.
 */
package compiler;

import ir.Value;

enum Opcode {
  // Stack ops
  Const(idx:Int);         // Push constant from pool
  Pop;                    // Discard top

  // Variable ops
  GetLocal(slot:Int);     // Read local
  SetLocal(slot:Int);     // Write local
  GetGlobal(name:String); // Read global
  SetGlobal(name:String); // Write global

  // Arithmetic (pops two, pushes one)
  Add; Sub; Mul; Div; Mod;
  Neg;                    // Unary negate

  // Comparison (pops two, pushes bool)
  Eq; Ne; Lt; Gt; Le; Ge;

  // Logical
  Not; And; Or;

  // Control flow
  Jump(offset:Int);       // Unconditional
  JumpIfFalse(offset:Int);// Conditional
  Call(arity:Int);        // Call function

  // Host API
  HostCall(name:String, arity:Int);  // Call host function

  // Return
  Return;                 // Return from function

  // Graphics (resolved at compile time to host calls)
  Cls(color:Int);         // Clear screen
  Pset(x:Int, y:Int, c:Int);  // Set pixel
  Line(x0:Int, y0:Int, x1:Int, y1:Int, c:Int);
  Rect(x:Int, y:Int, w:Int, h:Int, c:Int);
  Rectb(x:Int, y:Int, w:Int, h:Int, c:Int);
  Circ(cx:Int, cy:Int, r:Int, c:Int);
  Circb(cx:Int, cy:Int, r:Int, c:Int);
  Print(text:String, x:Int, y:Int, c:Int);
  Spr(n:Int, x:Int, y:Int);   // Draw sprite
}
