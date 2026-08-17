/**
 * Framebuffer.hx — Indexed-color pixel buffer.
 *
 * The VM writes pixels here. The host target reads from here.
 * Integer-only. No anti-aliasing. Deterministic.
 */
package vm;

class Framebuffer {
  public var width(default, null):Int;
  public var height(default, null):Int;
  public var pixels:Array<Int>;      // Color index per pixel
  public var palette:Array<Int>;     // Index → 0xRRGBB

  public function new(width:Int, height:Int, palette:Array<Int>) {
    this.width = width;
    this.height = height;
    this.palette = palette;
    this.pixels = [];
    for (i in 0...width * height) pixels.push(0);
  }

  public function clear(color:Int):Void {
    for (i in 0...pixels.length) pixels[i] = color;
  }

  public function setPixel(x:Int, y:Int, color:Int):Void {
    if (x < 0 || x >= width || y < 0 || y >= height) return;
    pixels[y * width + x] = color;
  }

  public function getPixel(x:Int, y:Int):Int {
    if (x < 0 || x >= width || y < 0 || y >= height) return 0;
    return pixels[y * width + x];
  }

  public function drawLine(x0:Int, y0:Int, x1:Int, y1:Int, c:Int):Void {
    // Bresenham's line algorithm — integer only
    var dx = Math.abs(x1 - x0);
    var dy = Math.abs(y1 - y0);
    var sx = x0 < x1 ? 1 : -1;
    var sy = y0 < y1 ? 1 : -1;
    var err = dx - dy;

    while (true) {
      setPixel(x0, y0, c);
      if (x0 == x1 && y0 == y1) break;
      var e2 = 2 * err;
      if (e2 > -dy) { err -= dy; x0 += sx; }
      if (e2 < dx) { err += dx; y0 += sy; }
    }
  }

  public function drawRect(x:Int, y:Int, w:Int, h:Int, c:Int):Void {
    for (yy in y...y + h) {
      for (xx in x...x + w) {
        setPixel(xx, yy, c);
      }
    }
  }

  public function drawRectBorder(x:Int, y:Int, w:Int, h:Int, c:Int):Void {
    for (xx in x...x + w) { setPixel(xx, y, c); setPixel(xx, y + h - 1, c); }
    for (yy in y...y + h) { setPixel(x, yy, c); setPixel(x + w - 1, yy, c); }
  }

  public function drawCircle(cx:Int, cy:Int, r:Int, c:Int):Void {
    // Midpoint circle algorithm — integer only
    var x = r;
    var y = 0;
    var err = 1 - x;

    while (x >= y) {
      setPixel(cx + x, cy + y, c);
      setPixel(cx - x, cy + y, c);
      setPixel(cx + x, cy - y, c);
      setPixel(cx - x, cy - y, c);
      setPixel(cx + y, cy + x, c);
      setPixel(cx - y, cy + x, c);
      setPixel(cx + y, cy - x, c);
      setPixel(cx - y, cy - x, c);
      y++;
      if (err < 0) { err += 2 * y + 1; }
      else { x--; err += 2 * (y - x) + 1; }
    }
  }

  public function drawCircleBorder(cx:Int, cy:Int, r:Int, c:Int):Void {
    drawCircle(cx, cy, r, c);
  }

  public function resolveColor(index:Int):Int {
    if (index < 0 || index >= palette.length) return 0;
    return palette[index];
  }
}
