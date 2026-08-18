/**
 * Chunk64.hx — 64-bit bytecode chunk format.
 *
 * A chunk is a sequence of opcodes plus a constant pool (64-bit capable).
 * Also tracks line numbers for debugging.
 */
package engine64;

import engine64.Value64;

class Chunk64 {
  public var code:Array<Opcode64>;       // The opcode stream
  public var constants:Array<Value64>;   // Constant pool (any value type)
  public var lines:Array<Int>;           // Line number per opcode
  public var names:Array<String>;        // Global name table
  public var functions:Array<VMFunction64>; // Function prototypes (for closures)

  // Debug info
  public var sourceFile:String;
  public var sourceLines:Array<String>;  // Original source lines for error messages

  public function new() {
    code = [];
    constants = [];
    lines = [];
    names = [];
    functions = [];
    sourceFile = "<unknown>";
    sourceLines = [];
  }

  // Emit an opcode, return its index
  public function emit(op:Opcode64, line:Int = 0):Int {
    code.push(op);
    lines.push(line);
    return code.length - 1;
  }

  // Emit and return the opcode index (for patching)
  public function emitOp(op:Opcode64, line:Int = 0):Int {
    return emit(op, line);
  }

  // Add a constant to the pool, return its index
  public function addConstant(v:Value64):Int {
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

  // Add a function prototype, return its index
  public function addFunction(fn:VMFunction64):Int {
    functions.push(fn);
    return functions.length - 1;
  }

  // Patch a jump target at the given index
  public function patchJump(idx:Int, target:Int):Void {
    var offset = target - idx - 1;
    code[idx] = switch code[idx] {
      case Jump(_): Jump(offset);
      case JumpIfFalse(_): JumpIfFalse(offset);
      case JumpIfTrue(_): JumpIfTrue(offset);
      case JumpIfNull(_): JumpIfNull(offset);
      case Loop(_): Loop(-offset); // Loops go backward
      case _: throw "Cannot patch non-jump opcode at index " + idx;
    };
  }

  // Get the count of opcodes
  public var length(get, never):Int;
  function get_length() return code.length;

  // Get line number for an opcode index
  public function getLine(idx:Int):Int {
    return idx >= 0 && idx < lines.length ? lines[idx] : 0;
  }

  // Disassemble a single opcode at index (returns string)
  public function disassembleAt(idx:Int):String {
    if (idx < 0 || idx >= code.length) return "<out of bounds>";
    var op = code[idx];
    var line = lines[idx];
    var lineStr = idx > 0 && lines[idx - 1] == line ? "   " : StringTools.lpad(Std.string(line), " ", 4);
    return '$lineStr | ${disassembleOp(op)}';
  }

  // Disassemble an opcode to string
  public function disassembleOp(op:Opcode64):String {
    return switch op {
      case Const(idx): 'CONST        @$idx (${Value64Tools.toString(constants[idx])})';
      case ConstInt64(h, l): 'CONST64       $h:$l';
      case ConstFloat64(idx): 'CONSTF        @$idx (${Value64Tools.toString(constants[idx])})';
      case Pop: "POP";
      case PopN(n): 'POPN         $n';
      case Dup: "DUP";
      case Swap: "SWAP";
      case Rotate(n): 'ROTATE       $n';
      case GetLocal(slot): 'GET_LOCAL    $slot';
      case SetLocal(slot): 'SET_LOCAL    $slot';
      case GetGlobal(name): 'GET_GLOBAL   "$name"';
      case SetGlobal(name): 'SET_GLOBAL   "$name"';
      case GetUpvalue(slot): 'GET_UPVALUE  $slot';
      case SetUpvalue(slot): 'SET_UPVALUE  $slot';
      case CloseUpvalue(slot): 'CLOSE_UPVAL  $slot';
      case I64Add: "I64ADD"; case I64Sub: "I64SUB"; case I64Mul: "I64MUL";
      case I64Div: "I64DIV"; case I64Mod: "I64MOD"; case I64Neg: "I64NEG";
      case I32Add: "I32ADD"; case I32Sub: "I32SUB"; case I32Mul: "I32MUL";
      case I32Div: "I32DIV"; case I32Mod: "I32MOD"; case I32Neg: "I32NEG";
      case FAdd: "FADD"; case FSub: "FSUB"; case FMul: "FMUL";
      case FDiv: "FDIV"; case FMod: "FMOD"; case FNeg: "FNEG";
      case Add: "ADD"; case Sub: "SUB"; case Mul: "MUL";
      case Div: "DIV"; case Mod: "MOD"; case Neg: "NEG";
      case Shl: "SHL"; case Shr: "SHR"; case UShr: "USHR";
      case BitAnd: "AND"; case BitOr: "OR"; case BitXor: "XOR"; case BitNot: "NOT";
      case Eq: "EQ"; case Ne: "NE"; case Lt: "LT"; case Gt: "GT"; case Le: "LE"; case Ge: "GE";
      case Not: "NOTL"; case And: "LAND"; case Or: "LOR";
      case Int64ToFloat: "I2F"; case FloatToInt64: "F2I";
      case Int32ToInt64: "I32I64"; case Int64ToInt32: "I64I32";
      case Int32ToFloat: "I32F"; case FloatToInt32: "FI32";
      case ToString: "TOSTR"; case ToNumber: "TONUM"; case TypeOf: "TYPEOF";
      case Jump(offset): 'JUMP          -> ${offset >= 0 ? "+" : ""}$offset';
      case JumpIfFalse(offset): 'JMP_FALSE     -> ${offset >= 0 ? "+" : ""}$offset';
      case JumpIfTrue(offset): 'JMP_TRUE      -> ${offset >= 0 ? "+" : ""}$offset';
      case JumpIfNull(offset): 'JMP_NULL      -> ${offset >= 0 ? "+" : ""}$offset';
      case Loop(offset): 'LOOP          -> ${offset >= 0 ? "+" : ""}$offset';
      case Call(arity): 'CALL          $arity';
      case Invoke(name, arity): 'INVOKE        "$name" $arity';
      case Return: "RETURN";
      case TailCall(arity): 'TAIL_CALL    $arity';
      case Closure(fnIdx): 'CLOSURE       $fnIdx';
      case CloseUpvalues(slot): 'CLOSE_UPVALS $slot';
      case NewArray(size): 'NEW_ARRAY    $size';
      case NewMap: "NEW_MAP";
      case GetIndex: "GET_INDEX"; case SetIndex: "SET_INDEX";
      case GetField(name): 'GET_FIELD    "$name"';
      case SetField(name): 'SET_FIELD    "$name"';
      case HasField(name): 'HAS_FIELD    "$name"';
      case ArrayPush: "ARRAY_PUSH"; case ArrayPop: "ARRAY_POP";
      case ArrayLen: "ARRAY_LEN"; case MapKeys: "MAP_KEYS";
      case Concat: "CONCAT";
      case HostCall(name, arity): 'HOST_CALL     "$name" $arity';
      case Halt: "HALT"; case Nop: "NOP";
      case op: Std.string(op); // Catch remaining for display
    }
  }

  // Full disassembly as string
  public function disassemble():String {
    var buf = new StringBuf();
    buf.add('=== Chunk: ${sourceFile} ===\n');
    buf.add('Constants: ${constants.length}\n');
    buf.add('Functions: ${functions.length}\n');
    buf.add('Code length: ${code.length}\n\n');

    for (i in 0...code.length) {
      buf.add(StringTools.lpad(Std.string(i), "0", 6));
      buf.add(": ");
      buf.add(disassembleAt(i));
      buf.add("\n");
    }

    return buf.toString();
  }
}
