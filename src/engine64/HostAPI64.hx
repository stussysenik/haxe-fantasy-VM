/**
 * HostAPI64.hx — The 64-bit VM's I/O boundary.
 *
 * Extended from the original HostAPI with:
 *   - Float scale for sprites
 *   - Mouse position
 *   - Key state (held + edge-triggered)
 *   - Delta time
 *   - Double-precision timing
 */
package engine64;

interface HostAPI64 {
  // ── Graphics (all integer coordinates per refusal list) ──
  function cls(color:Int):Void;
  function pset(x:Int, y:Int, c:Int):Void;
  function pget(x:Int, y:Int):Int;
  function line(x0:Int, y0:Int, x1:Int, y1:Int, c:Int):Void;
  function rect(x:Int, y:Int, w:Int, h:Int, c:Int):Void;
  function rectb(x:Int, y:Int, w:Int, h:Int, c:Int):Void;
  function circ(cx:Int, cy:Int, r:Int, c:Int):Void;
  function circb(cx:Int, cy:Int, r:Int, c:Int):Void;
  function print(text:String, x:Int, y:Int, c:Int):Void;
  function spr(n:Int, x:Int, y:Int):Void;

  // ── Input ──
  function btn(id:String):Bool;
  function btnp(id:String):Bool;
  function mouseX():Int;
  function mouseY():Int;
  function keyDown(code:String):Bool;
  function keyPressed(code:String):Bool;

  // ── Audio ──
  function sfx(n:Int):Void;
  function music(n:Int):Void;
  function audioStop():Void;

  // ── System ──
  function timeMs():Int;
  function deltaTime():Float;
  function fps():Int;
  function stat(n:Int):Int;
  function randomInt(max:Int):Int;
  function randomInt64(max:Float):Float;
  function randomFloat():Float;
}
