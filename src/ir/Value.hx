/**
 * Value.hx — VM runtime values.
 *
 * Discriminated union. No null. No undefined. VNull is explicit.
 * Integer-only arithmetic — no floats in the VM.
 *
 * Matt Pocock mandate: exhaustive matching, no impossible states.
 */
package ir;

enum Value {
  VNull;                              // Explicit "no value"
  VBool(b:Bool);
  VInt(i:Int);                        // Integer only — no floats
  VString(s:String);
  VFunction(fn:VMFunction);           // Callable (user-defined)
  VHostFn(name:String, arity:Int);    // Host function reference
  VArray(items:Array<Value>);         // Dynamic array
  VMap(fields:Map<String, Value>);    // String-keyed map
}

// A user-defined function value
typedef VMFunction = {
  name:String,
  arity:Int,
  chunk:compiler.Chunk,   // The bytecode
  slotCount:Int,          // Local variable count
}

// Value helpers
class ValueTools {
  public static function toString(v:Value):String {
    return switch v {
      case VNull: "null";
      case VBool(b): b ? "true" : "false";
      case VInt(i): Std.string(i);
      case VString(s): '"$s"';
      case VFunction(fn): '<fn ${fn.name}>';
      case VHostFn(name, arity): '<host $name/$arity>';
      case VArray(items): '[${items.map(toString).join(", ")}]';
      case VMap(fields): '{[${Lambda.count(fields)} fields]}';
    }
  }

  public static function equals(a:Value, b:Value):Bool {
    return switch [a, b] {
      case [VNull, VNull]: true;
      case [VBool(a), VBool(b)]: a == b;
      case [VInt(a), VInt(b)]: a == b;
      case [VString(a), VString(b)]: a == b;
      case [VArray(a), VArray(b)]:
        if (a.length != b.length) false;
        else {
          var eq = true;
          for (i in 0...a.length) {
            if (!equals(a[i], b[i])) { eq = false; break; }
          }
          eq;
        }
      case _: false;
    }
  }

  public static function isTruthy(v:Value):Bool {
    return switch v {
      case VNull: false;
      case VBool(b): b;
      case VInt(i): i != 0;
      case VString(s): s.length > 0;
      case _: true;
    }
  }
}
