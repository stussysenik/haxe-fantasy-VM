/**
 * VM.hx — The stack machine runtime.
 *
 * Executes bytecode chunks. Stack-based. Integer-only arithmetic.
 * All I/O through HostAPI. Exhaustive opcode dispatch.
 *
 * The VM is pure — it has no knowledge of canvas, DOM, or browser.
 * It only knows its stack, its chunk, and its host.
 */
package vm;

import compiler.Chunk;
import compiler.Opcode;
import ir.Value;

class VM {
  var stack:Array<Value>;
  var globals:Map<String, Value>;
  var host:HostAPI;
  var chunk:Chunk;
  var ip:Int;  // Instruction pointer

  public function new(host:HostAPI) {
    this.stack = [];
    this.globals = new Map();
    this.host = host;
    this.ip = 0;
  }

  // Load a chunk for execution
  public function load(chunk:Chunk) {
    this.chunk = chunk;
    this.ip = 0;
  }

  // Set a global variable
  public function setGlobal(name:String, value:Value) {
    globals[name] = value;
  }

  // Execute the loaded chunk
  public function execute():Value {
    while (ip < chunk.length) {
      var op = chunk.code[ip];
      dispatch(op);
      ip++;
    }
    return VNull;
  }

  // Push a value onto the stack
  function push(v:Value) {
    stack.push(v);
  }

  // Pop a value from the stack
  function pop():Value {
    return stack.pop();
  }

  // Peek at the stack top
  function peek():Value {
    return stack[stack.length - 1];
  }

  // ═══════════════════════════════════════════
  // Opcode Dispatch — Exhaustive match
  // ═══════════════════════════════════════════

  function dispatch(op:Opcode) {
    switch op {
      // Stack ops
      case Const(idx):
        push(chunk.constants[idx]);
      case Pop:
        pop();

      // Variable ops
      case GetLocal(slot):
        push(stack[slot]);
      case SetLocal(slot):
        stack[slot] = pop();
      case GetGlobal(name):
        if (globals.exists(name)) {
          push(globals[name]);
        } else {
          push(VNull);
        }
      case SetGlobal(name):
        globals[name] = pop();

      // Arithmetic
      case Add: binop(function(a, b) return VInt(i(a) + i(b)));
      case Sub: binop(function(a, b) return VInt(i(a) - i(b)));
      case Mul: binop(function(a, b) return VInt(i(a) * i(b)));
      case Div: binop(function(a, b) return VInt(Std.int(i(a) / i(b))));
      case Mod: binop(function(a, b) return VInt(i(a) % i(b)));
      case Neg:
        var a = pop();
        push(VInt(-i(a)));

      // Comparison
      case Eq: binop(function(a, b) return VBool(ir.ValueTools.equals(a, b)));
      case Ne: binop(function(a, b) return VBool(!ir.ValueTools.equals(a, b)));
      case Lt: binop(function(a, b) return VBool(i(a) < i(b)));
      case Gt: binop(function(a, b) return VBool(i(a) > i(b)));
      case Le: binop(function(a, b) return VBool(i(a) <= i(b)));
      case Ge: binop(function(a, b) return VBool(i(a) >= i(b)));

      // Logical
      case Not:
        push(VBool(!ir.ValueTools.isTruthy(pop())));
      case And:
        var b = pop(); var a = pop();
        push(VBool(ir.ValueTools.isTruthy(a) && ir.ValueTools.isTruthy(b)));
      case Or:
        var b = pop(); var a = pop();
        push(VBool(ir.ValueTools.isTruthy(a) || ir.ValueTools.isTruthy(b)));

      // Control flow
      case Jump(offset):
        ip += offset;
      case JumpIfFalse(offset):
        if (!ir.ValueTools.isTruthy(pop())) ip += offset;
      case Call(arity):
        callFunction(arity);

      // Host API
      case HostCall(name, arity):
        hostCall(name, arity);

      // Return
      case Return:
        ip = chunk.length; // Halt execution

      // Graphics (resolved to host calls)
      case Cls(color):
        host.cls(color);
      case Pset(x, y, c):
        host.pset(x, y, c);
      case Line(x0, y0, x1, y1, c):
        host.line(x0, y0, x1, y1, c);
      case Rect(x, y, w, h, c):
        host.rect(x, y, w, h, c);
      case Rectb(x, y, w, h, c):
        host.rectb(x, y, w, h, c);
      case Circ(cx, cy, r, c):
        host.circ(cx, cy, r, c);
      case Circb(cx, cy, r, c):
        host.circb(cx, cy, r, c);
      case Print(text, x, y, c):
        host.print(text, x, y, c);
      case Spr(n, x, y):
        host.spr(n, x, y);
    }
  }

  // Binary operation helper
  function binop(fn:Value->Value->Value) {
    var b = pop();
    var a = pop();
    push(fn(a, b));
  }

  // Call a function
  function callFunction(arity:Int) {
    // Pop arguments (right to left)
    var args:Array<Value> = [];
    for (i in 0...arity) args.unshift(pop());
    var callee = pop();
    switch callee {
      case VHostFn(name, expectedArity):
        hostCall(name, arity);
      case VFunction(fn):
        // Save state, execute function chunk
        var savedChunk = chunk;
        var savedIp = ip;
        load(fn.chunk);
        // Set up locals (args)
        for (i in 0...args.length) stack[i] = args[i];
        execute();
        // Restore state
        chunk = savedChunk;
        ip = savedIp;
      case _:
        // Not callable — push null
        push(VNull);
    }
  }

  // Call a host function
  function hostCall(name:String, arity:Int) {
    var args:Array<Value> = [];
    for (i in 0...arity) args.unshift(pop());

    // Dispatch host call by name
    var result = switch name {
      case "cls":
        host.cls(i(args[0])); VNull;
      case "pset":
        host.pset(i(args[0]), i(args[1]), i(args[2])); VNull;
      case "pget":
        VInt(host.pget(i(args[0]), i(args[1])));
      case "line":
        host.line(i(args[0]), i(args[1]), i(args[2]), i(args[3]), i(args[4])); VNull;
      case "rect":
        host.rect(i(args[0]), i(args[1]), i(args[2]), i(args[3]), i(args[4])); VNull;
      case "rectb":
        host.rectb(i(args[0]), i(args[1]), i(args[2]), i(args[3]), i(args[4])); VNull;
      case "circ":
        host.circ(i(args[0]), i(args[1]), i(args[2]), i(args[3])); VNull;
      case "circb":
        host.circb(i(args[0]), i(args[1]), i(args[2]), i(args[3])); VNull;
      case "print":
        host.print(s(args[0]), i(args[1]), i(args[2]), i(args[3])); VNull;
      case "spr":
        host.spr(i(args[0]), i(args[1]), i(args[2])); VNull;
      case "btn":
        VBool(host.btn(s(args[0])));
      case "btnp":
        VBool(host.btnp(s(args[0])));
      case "time":
        VInt(host.time());
      case "stat":
        VInt(host.stat(i(args[0])));
      case _:
        VNull;
    };

    push(result);
  }

  // ── Value extraction helpers ──

  function i(v:Value):Int {
    return switch v { case VInt(i): i; case _: 0; }
  }

  function s(v:Value):String {
    return switch v { case VString(s): s; case _: ""; }
  }
}
