/**
 * Value64.hx — 64-bit VM runtime values.
 *
 * VInt64 uses Float (IEEE 754 double) which gives 53-bit integer precision.
 * For a fantasy VM this is more than sufficient. True arbitrary-precision
 * integer math is overkill for pixel-pushing.
 *
 * Matt Pocock mandate: discriminated union, exhaustive matching.
 */
package engine64;

enum Value64 {
  VNull;
  VBool(b:Bool);
  VInt32(i:Int);
  VInt64(v:Float);      // 53-bit precise integer via Float
  VFloat64(v:Float);
  VString(s:String);
  VFunction(fn:VMFunction64);
  VHostFn(name:String, arity:Int);
  VArray(items:Array<Value64>);
  VMap(fields:Map<String, Value64>);
  VClosure(closure:Closure64);
}

typedef VMFunction64 = {
  name:String,
  arity:Int,
  chunk:Chunk64,
  slotCount:Int,
  upvalueCount:Int,
}

typedef Closure64 = {
  fn:VMFunction64,
  upvalues:Array<Upvalue64>,
}

enum Upvalue64 {
  Open(slot:Int);
  Closed(value:Value64);
}
