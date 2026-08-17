/**
 * HostAPI.hx — The VM's only I/O boundary.
 *
 * Pure VM has no direct access to canvas, audio, keyboard, or network.
 * All I/O goes through this interface. The render target implements it.
 */
package vm;

interface HostAPI {
  // Graphics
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

  // Input
  function btn(id:String):Bool;
  function btnp(id:String):Bool;

  // Audio
  function sfx(n:Int):Void;
  function music(n:Int):Void;

  // System
  function time():Int;
  function stat(n:Int):Int;
}
