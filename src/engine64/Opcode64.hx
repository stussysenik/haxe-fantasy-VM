/**
 * Opcode64.hx — 64-bit VM opcodes.
 *
 * Extended opcode set supporting:
 *   - 64-bit integer arithmetic (I64Add, I64Sub, etc.)
 *   - 64-bit float arithmetic (FAdd, FSub, etc.)
 *   - Bitwise ops (Shl, Shr, And, Or, Xor, Not)
 *   - Type conversions (IntToFloat, FloatToInt, Int64ToInt32)
 *   - Comparison (works on all numeric types)
 *   - Memory access (Load, Store — for the 64-bit address space)
 *   - Table operations (GetIndex, SetIndex)
 *
 * Closed enum. Exhaustive match in VM dispatch.
 */
package engine64;

import engine64.Value64;

enum Opcode64 {
  // ── Stack ops ──
  Const(idx:Int);              // Push constant from pool
  ConstInt64(high:Int, low:Int); // Push Int64 constant (split for Haxe compat)
  ConstFloat64(idx:Int);       // Push Float64 constant from pool
  Pop;                         // Discard top
  PopN(count:Int);             // Discard top N values
  Dup;                         // Duplicate top of stack
  Swap;                        // Swap top two stack values
  Rotate(count:Int);           // Rotate top N values

  // ── Variable access ──
  GetLocal(slot:Int);          // Read local variable
  SetLocal(slot:Int);          // Write local variable
  GetGlobal(name:String);      // Read global
  SetGlobal(name:String);      // Write global
  GetUpvalue(slot:Int);         // Read upvalue
  SetUpvalue(slot:Int);        // Write upvalue
  CloseUpvalue(above:Int);     // Close upvalue at or above slot

  // ── 64-bit integer arithmetic ──
  I64Add;                      // Int64 + Int64 → Int64
  I64Sub;                      // Int64 - Int64 → Int64
  I64Mul;                      // Int64 * Int64 → Int64
  I64Div;                      // Int64 / Int64 → Int64
  I64Mod;                      // Int64 % Int64 → Int64
  I64Neg;                      // -Int64 → Int64

  // ── 32-bit integer arithmetic ──
  I32Add;                      // Int32 + Int32 → Int32
  I32Sub;                      // Int32 - Int32 → Int32
  I32Mul;                      // Int32 * Int32 → Int32
  I32Div;                      // Int32 / Int32 → Int32
  I32Mod;                      // Int32 % Int32 → Int32
  I32Neg;                      // -Int32 → Int32

  // ── 64-bit float arithmetic ──
  FAdd;                        // Float64 + Float64 → Float64
  FSub;                        // Float64 - Float64 → Float64
  FMul;                        // Float64 * Float64 → Float64
  FDiv;                        // Float64 / Float64 → Float64
  FMod;                        // Float64 % Float64 → Float64
  FNeg;                        // -Float64 → Float64

  // ── Generic arithmetic (type-dispatch at runtime) ──
  Add;                         // Pop two, push sum (widens to float if either is float)
  Sub;                         // Pop two, push difference
  Mul;                         // Pop two, push product
  Div;                         // Pop two, push quotient (always float)
  Mod;                         // Pop two, push remainder
  Neg;                         // Negate top of stack

  // ── Bitwise operations (on Int64) ──
  Shl;                         // Shift left
  Shr;                         // Shift right (arithmetic)
  UShr;                        // Shift right (unsigned/logical)
  BitAnd;                      // Bitwise AND
  BitOr;                       // Bitwise OR
  BitXor;                      // Bitwise XOR
  BitNot;                      // Bitwise NOT (unary)

  // ── Comparison ──
  Eq;                          // Pop two, push bool (equal)
  Ne;                          // Pop two, push bool (not equal)
  Lt;                          // Pop two, push bool (less than)
  Gt;                          // Pop two, push bool (greater than)
  Le;                          // Pop two, push bool (less or equal)
  Ge;                          // Pop two, push bool (greater or equal)
  Compare(op:String);          // Generic comparison with explicit operator

  // ── Type-specific comparison (faster, no dispatch) ──
  I64Eq; I64Ne; I64Lt; I64Gt; I64Le; I64Ge;
  FEq; FNe; FLt; FGt; FLe; FGe;
  I32Eq; I32Ne; I32Lt; I32Gt; I32Le; I32Ge;

  // ── Logical ──
  Not;                         // Logical NOT
  And;                         // Logical AND (short-circuit handled at compile)
  Or;                          // Logical OR

  // ── Type conversions ──
  Int64ToFloat;                // VInt64 → VFloat64
  FloatToInt64;                // VFloat64 → VInt64
  Int32ToInt64;                // VInt32 → VInt64
  Int64ToInt32;                // VInt64 → VInt32
  Int32ToFloat;                // VInt32 → VFloat64
  FloatToInt32;                // VFloat64 → VInt32
  ToString;                    // Any → VString
  ToNumber;                    // VString → numeric (int64 or float64)
  TypeOf;                      // Push type name as string

  // ── Control flow ──
  Jump(offset:Int);            // Unconditional jump
  JumpIfFalse(offset:Int);     // Conditional jump (pop + test)
  JumpIfTrue(offset:Int);      // Conditional jump (pop + test truthy)
  JumpIfNull(offset:Int);      // Jump if top is null
  Loop(offset:Int);            // Jump backward (loop)
  Call(arity:Int);             // Call function (pop callee + args)
  Invoke(name:String, arity:Int); // Method call (pop receiver + args)
  Return;                      // Return from function
  TailCall(arity:Int);         // Tail-call optimization

  // ── Closures ──
  Closure(fnIdx:Int);          // Create closure from function proto
  CloseUpvalues(above:Int);    // Close all upvalues at or above slot

  // ── Composite types ──
  NewArray(size:Int);          // Create array with pre-allocated size
  NewMap;                      // Create empty map
  GetIndex;                    // array[index] or map[key]
  SetIndex;                    // array[index] = value or map[key] = value
  GetField(name:String);       // obj.field
  SetField(name:String);       // obj.field = value
  HasField(name:String);       // push bool: does field exist?
  ArrayPush;                   // Push element onto array
  ArrayPop;                    // Pop element from array
  ArrayLen;                    // Push array length
  MapKeys;                     // Push array of map keys
  Concat;                      // String concatenation (pop two, push result)

  // ── Memory access (64-bit address space) ──
  MemLoad8;                    // Load 8-bit value from memory address
  MemLoad16;                   // Load 16-bit value
  MemLoad32;                   // Load 32-bit value
  MemLoad64;                   // Load 64-bit value
  MemStore8;                   // Store 8-bit value to address
  MemStore16;                  // Store 16-bit value
  MemStore32;                  // Store 32-bit value
  MemStore64;                  // Store 64-bit value
  MemMove;                     // memcpy(dest, src, count)

  // ── Host API calls ──
  HostCall(name:String, arity:Int);  // Call host function
  HostCallFast(name:String, arity:Int); // Inlined host call (no dispatch)

  // ── Graphics (high-level, compile-time resolved) ──
  Cls(color:Int);                       // Clear screen
  Pset(x:Int, y:Int, c:Int);           // Set pixel
  Pget(x:Int, y:Int);                  // Get pixel (pushes result)
  Line(x0:Int, y0:Int, x1:Int, y1:Int, c:Int);
  Rect(x:Int, y:Int, w:Int, h:Int, c:Int);
  Rectb(x:Int, y:Int, w:Int, h:Int, c:Int);
  Circ(cx:Int, cy:Int, r:Int, c:Int);
  Circb(cx:Int, cy:Int, r:Int, c:Int);
  Tri(x0:Int, y0:Int, x1:Int, y1:Int, x2:Int, y2:Int, c:Int); // Filled triangle
  Trib(x0:Int, y0:Int, x1:Int, y1:Int, x2:Int, y2:Int, c:Int); // Triangle border
  Print(text:String, x:Int, y:Int, c:Int);
  Spr(n:Int, x:Int, y:Int);            // Draw sprite
  SprFlip(n:Int, x:Int, y:Int, flipX:Bool, flipY:Bool);
  SprScale(n:Int, x:Int, y:Int, scaleX:Float, scaleY:Float); // Float scale
  PalGet(idx:Int);                     // Push palette color at index
  PalSet(idx:Int, color:Int);          // Set palette color
  CameraSet(x:Int, y:Int);             // Set camera offset
  CameraGetX;                          // Push camera X
  CameraGetY;                          // Push camera Y

  // ── Input ──
  Btn(id:String);                      // Push button state
  Btnp(id:String);                     // Push button pressed (edge)
  MouseX;                              // Push mouse X
  MouseY;                              // Push mouse Y
  MouseBtn(id:String);                 // Push mouse button state
  KeyDown(code:String);                // Push key held state
  KeyPressed(code:String);             // Push key pressed (edge)

  // ── Audio ──
  Sfx(n:Int);                          // Play sound effect
  SfxVol(n:Int, vol:Float);           // Play SFX with volume
  Music(n:Int);                        // Play music
  MusicVol(vol:Float);                 // Set music volume
  AudioStop;                           // Stop all audio

  // ── System / timing ──
  TimeMs;                              // Push milliseconds since boot
  TimeSec;                             // Push seconds since boot (float)
  DeltaTime;                           // Push frame delta (float seconds)
  Fps;                                 // Push current FPS
  Stat(n:Int);                         // Push system stat
  SeedRandom(seed:Float);              // Seed RNG
  RandomInt(max:Int);                  // Push random Int32
  RandomInt64(max:Float);              // Push random Int64
  RandomFloat;                         // Push random Float64 [0,1)
  RandomRange(min:Float, max:Float);   // Push random float in range

  // ── Debug ──
  DebugBreak;                          // Breakpoint (halt in debug mode)
  DebugTrace(msg:String);              // Print debug message
  Assert(condition:Bool, msg:String);  // Assert (halt on failure in debug)

  // ── Misc ──
  Halt;                                // Halt execution
  Nop;                                 // No operation
}
