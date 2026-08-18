/**
 * VM64.hx — The 64-bit stack machine runtime.
 *
 * Architecture:
 *   - Value stack: 64-bit values (VInt64 = Float with 53-bit integer precision)
 *   - Call stack: function invocation frames with locals
 *   - Instruction pointer: 32-bit
 *   - Exhaustive opcode dispatch
 *
 * The VM is pure — all I/O through HostAPI64.
 */
package engine64;

import engine64.Value64;
import engine64.Value64Tools;
import engine64.Opcode64;
import engine64.Chunk64;
import engine64.Memory64;

typedef CallFrame64 = {
  functionName:String,
  chunk:Chunk64,
  ip:Int,
  slotOffset:Int,
}

class VM64 {
  public var stack:Array<Value64>;
  public var stackTop:Int;
  public var frames:Array<CallFrame64>;
  public var globals:Map<String, Value64>;
  public var host:HostAPI64;
  public var memory:Memory64;

  var currentChunk:Chunk64;
  var currentIp:Int;

  public var halted:Bool;
  public var error:String;

  public var instructionsExecuted:Float;
  public var totalInstructions:Float;
  public var framesExecuted:Int;

  static inline var STACK_SIZE = 65536;
  static inline var MAX_FRAMES = 256;

  public function new(host:HostAPI64, ?memory:Memory64) {
    this.host = host;
    this.memory = memory != null ? memory : new Memory64();
    this.stack = [for (_ in 0...STACK_SIZE) VNull];
    this.stackTop = 0;
    this.frames = [];
    this.globals = new Map();
    this.halted = false;
    this.error = null;
    this.instructionsExecuted = 0;
    this.totalInstructions = 0;
    this.framesExecuted = 0;
  }

  inline function push(v:Value64):Void {
    if (stackTop >= STACK_SIZE) { throwError("Stack overflow"); return; }
    stack[stackTop++] = v;
  }

  inline function pop():Value64 {
    if (stackTop <= 0) { throwError("Stack underflow"); return VNull; }
    return stack[--stackTop];
  }

  inline function peek(offset:Int = 0):Value64 return stack[stackTop - 1 - offset];

  public function load(chunk:Chunk64):Void {
    this.currentChunk = chunk;
    this.currentIp = 0;
    this.halted = false;
  }

  public function execute():Void {
    if (halted || currentChunk == null) return;
    var code = currentChunk.code;
    var len = code.length;
    while (currentIp < len && !halted) {
      dispatch(code[currentIp]);
      currentIp++;
      totalInstructions++;
    }
  }

  public function executeBudgeted(maxInstructions:Float):Void {
    if (halted || currentChunk == null) return;
    var code = currentChunk.code;
    var len = code.length;
    var budget:Float = 0;
    while (currentIp < len && !halted && budget < maxInstructions) {
      dispatch(code[currentIp]);
      currentIp++;
      budget++;
      totalInstructions++;
    }
  }

  public function setGlobal(name:String, value:Value64):Void globals[name] = value;
  public function getGlobal(name:String):Value64 return globals.exists(name) ? globals.get(name) : VNull;
  public function hasGlobal(name:String):Bool return globals.exists(name);

  public function call(callee:Value64, args:Array<Value64>):Value64 {
    switch callee {
      case VFunction(fn): return callFunction(fn, args);
      case VHostFn(name, arity): return hostCall(name, arity, args);
      case VClosure(closure): return callFunction(closure.fn, args);
      case _: throwError('Cannot call ${Value64Tools.toString(callee)}'); return VNull;
    }
  }

  function callFunction(fn:VMFunction64, args:Array<Value64>):Value64 {
    if (frames.length >= MAX_FRAMES) { throwError("Call stack overflow"); return VNull; }
    var frame:CallFrame64 = {
      functionName: fn.name,
      chunk: fn.chunk,
      ip: 0,
      slotOffset: stackTop - args.length,
    };
    for (i in 0...Std.int(Math.min(args.length, fn.arity)))
      stack[frame.slotOffset + i] = args[i];
    for (i in args.length...fn.slotCount)
      stack[frame.slotOffset + i] = VNull;
    frames.push(frame);
    framesExecuted++;
    var savedChunk = currentChunk;
    var savedIp = currentIp;
    currentChunk = frame.chunk;
    currentIp = 0;
    execute();
    frame.ip = currentIp;
    currentChunk = savedChunk;
    currentIp = savedIp;
    frames.pop();
    if (stackTop > frame.slotOffset) return stack[--stackTop];
    return VNull;
  }

  function throwError(msg:String):Void {
    error = msg;
    halted = true;
    throw msg;
  }

  // ═══════════════════════════════════════════
  // DISPATCH — Exhaustive opcode match
  // ═══════════════════════════════════════════

  function dispatch(op:Opcode64):Void {
    switch op {
      case Const(idx): push(currentChunk.constants[idx]);
      case ConstInt64(high, low): push(VInt64(high * 4294967296 + low));
      case ConstFloat64(idx): push(currentChunk.constants[idx]);
      case Pop: pop();
      case PopN(count): stackTop -= count;
      case Dup: push(peek());
      case GetLocal(slot): push(stack[frames[frames.length - 1].slotOffset + slot]);
      case SetLocal(slot): stack[frames[frames.length - 1].slotOffset + slot] = peek();
      case GetGlobal(name): push(hasGlobal(name) ? globals.get(name) : VNull);
      case SetGlobal(name): setGlobal(name, pop());

      // ── Int64 arithmetic (Float-based) ──
      case I64Add: binopI64(function(a, b) return a + b);
      case I64Sub: binopI64(function(a, b) return a - b);
      case I64Mul: binopI64(function(a, b) return a * b);
      case I64Div: binopI64(function(a, b) return Math.floor(a / b));
      case I64Mod: binopI64(function(a, b) return a % b);
      case I64Neg: push(VInt64(-Value64Tools.toInt64(pop())));

      // ── Int32 arithmetic ──
      case I32Add: binopI32(function(a, b) return a + b);
      case I32Sub: binopI32(function(a, b) return a - b);
      case I32Mul: binopI32(function(a, b) return a * b);
      case I32Div: binopI32(function(a, b) return Std.int(a / b));
      case I32Mod: binopI32(function(a, b) return a % b);
      case I32Neg: push(VInt32(-Value64Tools.toInt32(pop())));

      // ── Float arithmetic ──
      case FAdd: binopF(function(a, b) return VFloat64(a + b));
      case FSub: binopF(function(a, b) return VFloat64(a - b));
      case FMul: binopF(function(a, b) return VFloat64(a * b));
      case FDiv: binopF(function(a, b) return VFloat64(a / b));
      case FMod: binopF(function(a, b) return VFloat64(a % b));
      case FNeg: push(VFloat64(-Value64Tools.toFloat64(pop())));

      // ── Generic arithmetic ──
      case Add: genericAdd();
      case Sub: genericSub();
      case Mul: genericMul();
      case Div: genericDiv();
      case Mod: genericMod();
      case Neg: genericNeg();

      // ── Bitwise ──
      case Shl: binopI32(function(a, b) return a << b);
      case Shr: binopI32(function(a, b) return a >> b);
      case BitAnd: binopI32(function(a, b) return a & b);
      case BitOr: binopI32(function(a, b) return a | b);
      case BitXor: binopI32(function(a, b) return a ^ b);
      case BitNot: push(VInt32(~Value64Tools.toInt32(pop())));

      // ── Comparison ──
      case Eq: push(VBool(Value64Tools.equals(pop(), pop())));
      case Ne: push(VBool(!Value64Tools.equals(pop(), pop())));
      case Lt: push(VBool(compareLt(pop(), pop())));
      case Gt: push(VBool(compareGt(pop(), pop())));
      case Le: push(VBool(!compareGt(pop(), pop())));
      case Ge: push(VBool(!compareLt(pop(), pop())));

      // ── Logical ──
      case Not: push(VBool(!Value64Tools.isTruthy(pop())));
      case And: { var b = pop(); var a = pop(); push(VBool(Value64Tools.isTruthy(a) && Value64Tools.isTruthy(b))); }
      case Or: { var b = pop(); var a = pop(); push(VBool(Value64Tools.isTruthy(a) || Value64Tools.isTruthy(b))); }

      // ── Type conversions ──
      case Int64ToFloat: push(VFloat64(Value64Tools.toInt64(pop())));
      case FloatToInt64: push(VInt64(Std.int(Value64Tools.toFloat64(pop()))));
      case Int32ToInt64: push(VInt64(Value64Tools.toInt32(pop())));
      case Int64ToInt32: push(VInt32(Value64Tools.toInt32(pop())));
      case Int32ToFloat: push(VFloat64(Value64Tools.toInt32(pop())));
      case FloatToInt32: push(VInt32(Value64Tools.toInt32(pop())));
      case ToString: push(VString(Value64Tools.toString(pop())));
      case TypeOf: push(VString(switch pop() {
        case VNull: "null"; case VBool(_): "bool"; case VInt32(_): "int32";
        case VInt64(_): "int64"; case VFloat64(_): "float64"; case VString(_): "string";
        case VFunction(_) | VClosure(_): "function"; case VHostFn(_, _): "host";
        case VArray(_): "array"; case VMap(_): "map";
      }));

      // ── Control flow ──
      case Jump(offset): currentIp += offset;
      case JumpIfFalse(offset): if (!Value64Tools.isTruthy(pop())) currentIp += offset;
      case JumpIfTrue(offset): if (Value64Tools.isTruthy(pop())) currentIp += offset;
      case Loop(offset): currentIp -= offset;
      case Call(arity): callValue(arity);
      case Return: { if (frames.length > 0) frames.pop(); if (frames.length == 0) halted = true; }

      // ── Composite types ──
      case NewArray(size): { var arr = []; for (_ in 0...size) arr.unshift(pop()); push(VArray(arr)); }
      case NewMap: push(VMap(new Map()));
      case GetIndex: { var idx = pop(); var obj = pop();
        push(switch [obj, idx] {
          case [VArray(arr), VInt32(i)] if (i >= 0 && i < arr.length): arr[i];
          case [VMap(map), key]: var k = Value64Tools.toStringValue(key); map.exists(k) ? map.get(k) : VNull;
          case _: VNull;
        });
      }
      case ArrayPush: { var val = pop(); switch peek() { case VArray(a): a.push(val); case _: } }
      case ArrayLen: switch pop() { case VArray(a): push(VInt32(a.length)); case _: push(VInt32(0)); }
      case Concat: { var b = pop(); var a = pop(); push(VString(Value64Tools.toStringValue(a) + Value64Tools.toStringValue(b))); }

      // ── Host API ──
      case HostCall(name, arity): hostCall(name, arity, null);

      // ── Graphics ──
      case Cls(color): host.cls(color);
      case Pset(x, y, c): host.pset(x, y, c);
      case Pget(x, y): push(VInt32(host.pget(x, y)));
      case Line(x0, y0, x1, y1, c): host.line(x0, y0, x1, y1, c);
      case Rect(x, y, w, h, c): host.rect(x, y, w, h, c);
      case Rectb(x, y, w, h, c): host.rectb(x, y, w, h, c);
      case Circ(cx, cy, r, c): host.circ(cx, cy, r, c);
      case Circb(cx, cy, r, c): host.circb(cx, cy, r, c);
      case Print(text, x, y, c): host.print(text, x, y, c);
      case Spr(n, x, y): host.spr(n, x, y);

      // ── Input ──
      case Btn(id): push(VBool(host.btn(id)));
      case Btnp(id): push(VBool(host.btnp(id)));
      case MouseX: push(VInt32(host.mouseX()));
      case MouseY: push(VInt32(host.mouseY()));

      // ── Audio ──
      case Sfx(n): host.sfx(n);
      case Music(n): host.music(n);

      // ── System ──
      case TimeMs: push(VFloat64(host.timeMs()));
      case TimeSec: push(VFloat64(host.timeMs() / 1000.0));
      case DeltaTime: push(VFloat64(host.deltaTime()));
      case Fps: push(VInt32(host.fps()));
      case Stat(n): push(VInt32(host.stat(n)));
      case RandomInt(max): push(VInt32(host.randomInt(max)));
      case RandomFloat: push(VFloat64(host.randomFloat()));

      case Halt: halted = true;
      case Nop:

      case _: throwError('Unimplemented opcode: ${Std.string(op)}');
    }
  }

  // ═══════════════════════════════════════════
  // Binary operation helpers
  // ═══════════════════════════════════════════

  inline function binopI64(fn:Float->Float->Float):Void {
    var b = Value64Tools.toInt64(pop());
    var a = Value64Tools.toInt64(pop());
    push(VInt64(fn(a, b)));
  }

  function binopI32(fn:Int->Int->Int):Void {
    var b = Value64Tools.toInt32(pop());
    var a = Value64Tools.toInt32(pop());
    push(VInt32(fn(a, b)));
  }

  inline function binopF(fn:Float->Float->Value64):Void {
    var b = Value64Tools.toFloat64(pop());
    var a = Value64Tools.toFloat64(pop());
    push(fn(a, b));
  }

  // ═══════════════════════════════════════════
  // Generic arithmetic (type-widening)
  // ═══════════════════════════════════════════

  function genericAdd():Void {
    var b = pop(); var a = pop();
    switch [a, b] {
      case [VFloat64(x), _]: push(VFloat64(x + Value64Tools.toFloat64(b)));
      case [_, VFloat64(y)]: push(VFloat64(Value64Tools.toFloat64(a) + y));
      case [VInt64(x), _]: push(VInt64(x + Value64Tools.toInt64(b)));
      case [_, VInt64(y)]: push(VInt64(Value64Tools.toInt64(a) + y));
      case [VString(x), _]: push(VString(x + Value64Tools.toStringValue(b)));
      case [_, VString(y)]: push(VString(Value64Tools.toStringValue(a) + y));
      case _: push(VInt32(Value64Tools.toInt32(a) + Value64Tools.toInt32(b)));
    }
  }

  function genericSub():Void {
    var b = pop(); var a = pop();
    switch [a, b] {
      case [VFloat64(x), _]: push(VFloat64(x - Value64Tools.toFloat64(b)));
      case [_, VFloat64(y)]: push(VFloat64(Value64Tools.toFloat64(a) - y));
      case [VInt64(x), _]: push(VInt64(x - Value64Tools.toInt64(b)));
      case _: push(VInt32(Value64Tools.toInt32(a) - Value64Tools.toInt32(b)));
    }
  }

  function genericMul():Void {
    var b = pop(); var a = pop();
    switch [a, b] {
      case [VFloat64(x), _]: push(VFloat64(x * Value64Tools.toFloat64(b)));
      case [_, VFloat64(y)]: push(VFloat64(Value64Tools.toFloat64(a) * y));
      case [VInt64(x), _]: push(VInt64(x * Value64Tools.toInt64(b)));
      case _: push(VInt32(Value64Tools.toInt32(a) * Value64Tools.toInt32(b)));
    }
  }

  function genericDiv():Void {
    var b = Value64Tools.toFloat64(pop());
    var a = Value64Tools.toFloat64(pop());
    push(VFloat64(a / b));
  }

  function genericMod():Void {
    var b = pop(); var a = pop();
    switch [a, b] {
      case [VFloat64(x), _]: push(VFloat64(x % Value64Tools.toFloat64(b)));
      case [VInt64(x), _]: push(VInt64(x % Value64Tools.toInt64(b)));
      case _: push(VInt32(Value64Tools.toInt32(a) % Value64Tools.toInt32(b)));
    }
  }

  function genericNeg():Void {
    var a = pop();
    push(switch a {
      case VFloat64(v): VFloat64(-v);
      case VInt64(v): VInt64(-v);
      case VInt32(i): VInt32(-i);
      case _: VInt32(-Value64Tools.toInt32(a));
    });
  }

  // ═══════════════════════════════════════════
  // Comparison helpers
  // ═══════════════════════════════════════════

  function compareLt(b:Value64, a:Value64):Bool {
    return switch [a, b] {
      case [VFloat64(x), _]: x < Value64Tools.toFloat64(b);
      case [_, VFloat64(y)]: Value64Tools.toFloat64(a) < y;
      case [VString(x), VString(y)]: x < y;
      case _: Value64Tools.toInt32(a) < Value64Tools.toInt32(b);
    }
  }

  function compareGt(b:Value64, a:Value64):Bool {
    return switch [a, b] {
      case [VFloat64(x), _]: x > Value64Tools.toFloat64(b);
      case [_, VFloat64(y)]: Value64Tools.toFloat64(a) > y;
      case [VString(x), VString(y)]: x > y;
      case _: Value64Tools.toInt32(a) > Value64Tools.toInt32(b);
    }
  }

  // ═══════════════════════════════════════════
  // Function calls
  // ═══════════════════════════════════════════

  function callValue(arity:Int):Void {
    var args = [];
    for (_ in 0...arity) args.unshift(pop());
    var callee = pop();
    switch callee {
      case VFunction(fn): push(callFunction(fn, args));
      case VHostFn(name, arity2): push(hostCall(name, arity2, args));
      case VClosure(closure): push(callFunction(closure.fn, args));
      case _: throwError('Cannot call ${Value64Tools.toString(callee)}');
    }
  }

  // ═══════════════════════════════════════════
  // Host API dispatch
  // ═══════════════════════════════════════════

  function hostCall(name:String, arity:Int, ?providedArgs:Array<Value64>):Value64 {
    var args = providedArgs != null ? providedArgs : [];
    if (providedArgs == null) for (_ in 0...arity) args.unshift(pop());

    return switch name {
      case "cls": host.cls(toI(args[0])); VNull;
      case "pset": host.pset(toI(args[0]), toI(args[1]), toI(args[2])); VNull;
      case "rect": host.rect(toI(args[0]), toI(args[1]), toI(args[2]), toI(args[3]), toI(args[4])); VNull;
      case "rectb": host.rectb(toI(args[0]), toI(args[1]), toI(args[2]), toI(args[3]), toI(args[4])); VNull;
      case "circ": host.circ(toI(args[0]), toI(args[1]), toI(args[2]), toI(args[3])); VNull;
      case "circb": host.circb(toI(args[0]), toI(args[1]), toI(args[2]), toI(args[3])); VNull;
      case "line": host.line(toI(args[0]), toI(args[1]), toI(args[2]), toI(args[3]), toI(args[4])); VNull;
      case "print": host.print(toStringV(args[0]), toI(args[1]), toI(args[2]), toI(args[3])); VNull;
      case "spr": host.spr(toI(args[0]), toI(args[1]), toI(args[2])); VNull;
      case "btn": VBool(host.btn(toStringV(args[0])));
      case "btnp": VBool(host.btnp(toStringV(args[0])));
      case "sfx": host.sfx(toI(args[0])); VNull;
      case "music": host.music(toI(args[0])); VNull;
      case "time_ms": VFloat64(host.timeMs());
      case "fps": VInt32(host.fps());
      case "stat": VInt32(host.stat(toI(args[0])));
      case "sqrt": VFloat64(Math.sqrt(toF(args[0])));
      case "sin": VFloat64(Math.sin(toF(args[0])));
      case "cos": VFloat64(Math.cos(toF(args[0])));
      case "floor": VFloat64(Math.floor(toF(args[0])));
      case "abs": VFloat64(Math.abs(toF(args[0])));
      case "random_float": VFloat64(host.randomFloat());
      case "trace": trace(toStringV(args[0])); VNull;
      case _: throwError('Unknown host function: $name'); VNull;
    }
  }

  inline function toI(v:Value64):Int return Value64Tools.toInt32(v);
  inline function toF(v:Value64):Float return Value64Tools.toFloat64(v);
  inline function toStringV(v:Value64):String return Value64Tools.toStringValue(v);
}
