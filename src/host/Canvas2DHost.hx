/**
 * Canvas2DHost.hx — Canvas 2D render target.
 *
 * Implements HostAPI by writing to a Framebuffer, then blitting
 * the framebuffer to a canvas element at integer scale.
 *
 * This is the bridge between the pure VM and the browser.
 */
package host;

import vm.HostAPI;
import vm.Framebuffer;
import ir.Ir;

class Canvas2DHost implements HostAPI {
  var framebuffer:Framebuffer;
  var canvas:js.html.CanvasElement;
  var ctx:js.html.CanvasRenderingContext2D;
  var scale:Int;

  // Input state
  var keys:Map<String, Bool>;
  var keysPrev:Map<String, Bool>;

  // Timing
  var startTime:Int;

  public function new(canvas:js.html.CanvasElement, width:Int, height:Int, palette:Array<Int>, scale:Int) {
    this.canvas = canvas;
    this.scale = scale;
    this.framebuffer = new Framebuffer(width, height, palette);
    this.ctx = canvas.getContext2d();
    this.keys = [];
    this.keysPrev = [];
    this.startTime = now();

    canvas.width = width * scale;
    canvas.height = height * scale;
    ctx.imageSmoothingEnabled = false; // Pixel-perfect
  }

  // Present the framebuffer to the canvas
  public function present():Void {
    var imageData = ctx.createImageData(framebuffer.width * scale, framebuffer.height * scale);
    var data = imageData.data;

    for (y in 0...framebuffer.height) {
      for (x in 0...framebuffer.width) {
        var colorIdx = framebuffer.pixels[y * framebuffer.width + x];
        var color = framebuffer.palette[colorIdx];
        var r = (color >> 16) & 0xFF;
        var g = (color >> 8) & 0xFF;
        var b = color & 0xFF;

        // Write scaled pixel block
        for (sy in 0...scale) {
          for (sx in 0...scale) {
            var px = (x * scale + sx);
            var py = (y * scale + sy);
            var idx = (py * framebuffer.width * scale + px) * 4;
            data[idx] = r;
            data[idx + 1] = g;
            data[idx + 2] = b;
            data[idx + 3] = 255;
          }
        }
      }
    }

    ctx.putImageData(imageData, 0, 0);
  }

  // Update input state (call once per frame)
  public function updateInput():Void {
    keysPrev = keys.copy();
  }

  // ═══════════════════════════════════════════
  // HostAPI Implementation
  // ═══════════════════════════════════════════

  public function cls(color:Int):Void framebuffer.clear(color);
  public function pset(x:Int, y:Int, c:Int):Void framebuffer.setPixel(x, y, c);
  public function pget(x:Int, y:Int):Int return framebuffer.getPixel(x, y);
  public function line(x0:Int, y0:Int, x1:Int, y1:Int, c:Int):Void framebuffer.drawLine(x0, y0, x1, y1, c);
  public function rect(x:Int, y:Int, w:Int, h:Int, c:Int):Void framebuffer.drawRect(x, y, w, h, c);
  public function rectb(x:Int, y:Int, w:Int, h:Int, c:Int):Void framebuffer.drawRectBorder(x, y, w, h, c);
  public function circ(cx:Int, cy:Int, r:Int, c:Int):Void framebuffer.drawCircle(cx, cy, r, c);
  public function circb(cx:Int, cy:Int, r:Int, c:Int):Void framebuffer.drawCircleBorder(cx, cy, r, c);
  public function print(text:String, x:Int, y:Int, c:Int):Void {
    // Simple bitmap text — draw each character as a small rect
    // In production, this would use a bitmap font sheet
    for (i in 0...text.length) {
      framebuffer.setPixel(x + i * 6, y, c);
      framebuffer.setPixel(x + i * 6 + 1, y, c);
      framebuffer.setPixel(x + i * 6, y + 1, c);
    }
  }
  public function spr(n:Int, x:Int, y:Int):Void {
    // Placeholder — draw a small rect for sprite
    framebuffer.drawRect(x, y, 16, 16, n);
  }

  public function btn(id:String):Bool {
    return keys.exists(id) && keys[id];
  }

  public function btnp(id:String):Bool {
    var current = btn(id);
    var previous = keysPrev.exists(id) && keysPrev[id];
    return current && !previous;
  }

  public function sfx(n:Int):Void {
    // Audio placeholder — would use Web Audio API
  }

  public function music(n:Int):Void {
    // Audio placeholder
  }

  public function time():Int {
    return now() - startTime;
  }

  public function stat(n:Int):Int {
    return switch n {
      case 0: framebuffer.width;   // Screen width
      case 1: framebuffer.height;  // Screen height
      case 2: 60;                  // FPS target
      case _: 0;
    }
  }

  // ── Input handling ──

  public function setKey(key:String, pressed:Bool) {
    keys[key] = pressed;
  }

  // ── Timing ──

  static function now():Int {
    return Std.int(Date.now().getTime());
  }
}
