/**
 * Value64Tools.hx — Helper functions for Value64.
 */
package engine64;

class Value64Tools {
  public static function toString(v:Value64):String {
    return switch v {
      case VNull: "null";
      case VBool(b): b ? "true" : "false";
      case VInt32(i): Std.string(i);
      case VInt64(v): Std.string(Std.int(v));
      case VFloat64(v): {
        if (v == Math.floor(v) && v > -1e15 && v < 1e15) {
          Std.string(v) + ".0";
        } else {
          Std.string(v);
        }
      }
      case VString(s): '"$s"';
      case VFunction(fn): '<fn ${fn.name}>';
      case VHostFn(name, arity): '<host $name/$arity>';
      case VArray(items): '[${items.map(toString).join(", ")}]';
      case VMap(fields): '{[${Lambda.count(fields)} fields]}';
      case VClosure(c): '<closure ${c.fn.name}>';
    }
  }

  public static function equals(a:Value64, b:Value64):Bool {
    return switch [a, b] {
      case [VNull, VNull]: true;
      case [VBool(a), VBool(b)]: a == b;
      case [VInt32(a), VInt32(b)]: a == b;
      case [VInt64(a), VInt64(b)]: a == b;
      case [VFloat64(a), VFloat64(b)]: a == b;
      case [VInt32(a), VFloat64(b)]: a == b;
      case [VFloat64(a), VInt32(b)]: a == b;
      case [VInt64(a), VFloat64(b)]: a == b;
      case [VFloat64(a), VInt64(b)]: a == b;
      case [VInt32(a), VInt64(b)]: a == b;
      case [VInt64(a), VInt32(b)]: a == b;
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
      case [VBool(a), VInt32(b)]: (a ? 1 : 0) == b;
      case [VInt32(a), VBool(b)]: a == (b ? 1 : 0);
      case _: false;
    }
  }

  public static function isTruthy(v:Value64):Bool {
    return switch v {
      case VNull: false;
      case VBool(b): b;
      case VInt32(i): i != 0;
      case VInt64(v): v != 0;
      case VFloat64(v): v != 0.0;
      case VString(s): s.length > 0;
      case VArray(a): a.length > 0;
      case VMap(m): Lambda.count(m) > 0;
      case _: true;
    }
  }

  public static function toInt64(v:Value64):Float {
    return switch v {
      case VInt64(v): v;
      case VInt32(i): i;
      case VFloat64(f): f;
      case VBool(b): b ? 1.0 : 0.0;
      case VString(s): {
        var parsed = Std.parseInt(s);
        parsed != null ? parsed : 0.0;
      }
      case _: 0.0;
    }
  }

  public static function toFloat64(v:Value64):Float {
    return switch v {
      case VFloat64(v): v;
      case VInt64(v): v;
      case VInt32(i): i;
      case VBool(b): b ? 1.0 : 0.0;
      case VString(s): {
        var parsed = Std.parseFloat(s);
        Math.isNaN(parsed) ? 0.0 : parsed;
      }
      case _: 0.0;
    }
  }

  public static function toInt32(v:Value64):Int {
    return switch v {
      case VInt32(i): i;
      case VInt64(v): Std.int(v);
      case VFloat64(f): Std.int(f);
      case VBool(b): b ? 1 : 0;
      case VString(s): {
        var parsed = Std.parseInt(s);
        parsed != null ? parsed : 0;
      }
      case _: 0;
    }
  }

  public static function toBool(v:Value64):Bool return isTruthy(v);

  public static function toStringValue(v:Value64):String {
    return switch v {
      case VString(s): s;
      case _: toString(v);
    }
  }
}
