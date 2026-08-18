/**
 * Canvas2DHost64.hx — 64-bit Canvas 2D render target.
 *
 * Extends the original Canvas2DHost with:
 *   - 32-bit RGBA color support (not indexed)
 *   - Double-buffered presentation
 *   - Mouse tracking
 *   - Delta time measurement
 *   - 64-bit frame counter
 *   - Floating-point sprite scaling
 *   - Camera offset
 *
 * Integer-only pixel coordinates per refusal list.
 * Float only for internal scaling math.
 */
package engine64;

import engine64.HostAPI64;
import engine64.Value64;

class Canvas2DHost64 implements HostAPI64 {
  // ── Canvas ──
  var canvas:js.html.CanvasElement;
  var ctx:js.html.CanvasRenderingContext2D;
  var scale:Int;

  // ── Framebuffer (32-bit RGBA) ──
  var width:Int;
  var height:Int;
  var framebuffer:js.html.ImageData;
  var pixelBuffer:js.html.Uint8ClampedArray;

  // ── Input state ──
  var keys:Map<String, Bool>;
  var keysPrev:Map<String, Bool>;
  var keysJustPressed:Map<String, Bool>;
  var _mouseX:Int;
  var _mouseY:Int;
  var mouseButtons:Map<String, Bool>;

  // ── Timing ──
  var startTime:Float;
  var lastFrameTime:Float;
  var _delta:Float;
  var currentFps:Int;
  var frameCount:Float;
  var fpsAccumulator:Float;
  var fpsFrames:Int;

  // ── Camera ──
  var cameraX:Int;
  var cameraY:Int;

  // ── Debug ──
  public var drawCallCount:Int;

  public function new(
    canvas:js.html.CanvasElement,
    width:Int = 256,
    height:Int = 240,
    scale:Int = 2
  ) {
    this.canvas = canvas;
    this.width = width;
    this.height = height;
    this.scale = scale;

    ctx = canvas.getContext2d();
    ctx.imageSmoothingEnabled = false; // Pixel-perfect

    canvas.width = width * scale;
    canvas.height = height * scale;

    // Create framebuffer at native resolution
    framebuffer = ctx.createImageData(width, height);
    pixelBuffer = framebuffer.data;

    keys = new Map();
    keysPrev = new Map();
    keysJustPressed = new Map();
    mouseButtons = new Map();
    this._mouseX = 0;
    this._mouseY = 0;

    startTime = now();
    lastFrameTime = startTime;
    this._delta = 0.016;
    currentFps = 60;
    frameCount = 0.0;
    fpsAccumulator = 0;
    fpsFrames = 0;

    cameraX = 0;
    cameraY = 0;
    drawCallCount = 0;

    setupInputHandlers();
  }

  // ═══════════════════════════════════════════
  // Input handling
  // ═══════════════════════════════════════════

  function setupInputHandlers():Void {
    var self = this;

    js.Browser.document.addEventListener("keydown", function(e:js.html.KeyboardEvent) {
      var key = keyCodeToName(e.code);
      if (key != null) {
        self.keys.set(key, true);
      }
    });

    js.Browser.document.addEventListener("keyup", function(e:js.html.KeyboardEvent) {
      var key = keyCodeToName(e.code);
      if (key != null) {
        self.keys.set(key, false);
      }
    });

    canvas.addEventListener("mousemove", function(e:js.html.MouseEvent) {
      var rect = canvas.getBoundingClientRect();
      self._mouseX = Std.int((e.clientX - rect.left) / scale);
      self._mouseY = Std.int((e.clientY - rect.top) / scale);
    });

    canvas.addEventListener("mousedown", function(e:js.html.MouseEvent) {
      switch e.button {
        case 0: self.mouseButtons.set("left", true);
        case 2: self.mouseButtons.set("right", true);
        case 1: self.mouseButtons.set("middle", true);
        case _:
      }
    });

    canvas.addEventListener("mouseup", function(e:js.html.MouseEvent) {
      switch e.button {
        case 0: self.mouseButtons.set("left", false);
        case 2: self.mouseButtons.set("right", false);
        case 1: self.mouseButtons.set("middle", false);
        case _:
      }
    });

    // Prevent context menu
    canvas.addEventListener("contextmenu", function(e:js.html.Event) {
      e.preventDefault();
    });
  }

  static function keyCodeToName(code:String):String {
    return switch code {
      case "ArrowLeft": "left";
      case "ArrowRight": "right";
      case "ArrowUp": "up";
      case "ArrowDown": "down";
      case "KeyA": "a";
      case "KeyD": "d";
      case "KeyW": "w";
      case "KeyS": "s";
      case "KeyZ": "z";
      case "KeyX": "x";
      case "Enter": "start";
      case "Space": "space";
      case "ShiftLeft" | "ShiftRight": "shift";
      case "Escape": "escape";
      case _: null;
    };
  }

  // Call once per frame before VM execution
  public function updateInput():Void {
    // Track just-pressed (edge detection)
    keysJustPressed = new Map();
    for (key in keys.keys()) {
      var current = keys.get(key) == true;
      var previous = keysPrev.exists(key) && keysPrev.get(key);
      if (current && !previous) {
        keysJustPressed.set(key, true);
      }
    }
    keysPrev = keys.copy();
  }

  // ═══════════════════════════════════════════
  // Presentation
  // ═══════════════════════════════════════════

  /**
   * Present the framebuffer to the canvas at integer scale.
   * Double-buffered: VM writes to ImageData, we blit once per frame.
   */
  public function present():Void {
    // Scale up to canvas size
    var imageData = ctx.createImageData(width * scale, height * scale);
    var data = imageData.data;

    for (y in 0...height) {
      for (x in 0...width) {
        var srcIdx = (y * width + x) * 4;
        var r = pixelBuffer[srcIdx];
        var g = pixelBuffer[srcIdx + 1];
        var b = pixelBuffer[srcIdx + 2];
        var a = pixelBuffer[srcIdx + 3];

        // Write scaled pixel block
        for (sy in 0...scale) {
          for (sx in 0...scale) {
            var px = (x * scale + sx);
            var py = (y * scale + sy);
            var idx = (py * width * scale + px) * 4;
            data[idx] = r;
            data[idx + 1] = g;
            data[idx + 2] = b;
            data[idx + 3] = a;
          }
        }
      }
    }

    ctx.putImageData(imageData, 0, 0);

    // Update timing
    var currentTime = now();
    _delta = (currentTime - lastFrameTime) / 1000.0;
    if (_delta > 0.1) _delta = 0.1; // Cap at 100ms (10 FPS minimum)
    lastFrameTime = currentTime;

    // FPS calculation
    fpsAccumulator += _delta;
    fpsFrames++;
    if (fpsAccumulator >= 1.0) {
      currentFps = Std.int(fpsFrames / fpsAccumulator);
      fpsAccumulator = 0;
      fpsFrames = 0;
    }

    frameCount = frameCount + 1;
  }

  // ═══════════════════════════════════════════
  // Pixel operations (32-bit RGBA)
  // ═══════════════════════════════════════════

  inline function setPixelRGBA(x:Int, y:Int, r:Int, g:Int, b:Int, a:Int = 255):Void {
    if (x < 0 || x >= width || y < 0 || y >= height) return;
    var idx = (y * width + x) * 4;
    pixelBuffer[idx] = r;
    pixelBuffer[idx + 1] = g;
    pixelBuffer[idx + 2] = b;
    pixelBuffer[idx + 3] = a;
  }

  inline function getPixelRGBA(x:Int, y:Int):Int {
    if (x < 0 || x >= width || y < 0 || y >= height) return 0;
    var idx = (y * width + x) * 4;
    return (pixelBuffer[idx] << 24) | (pixelBuffer[idx + 1] << 16) | (pixelBuffer[idx + 2] << 8) | pixelBuffer[idx + 3];
  }

  // ═══════════════════════════════════════════
  // HostAPI64 Implementation
  // ═══════════════════════════════════════════

  public function cls(color:Int):Void {
    // color is 0xRRGGBB (24-bit), expand to RGBA
    var r = (color >> 16) & 0xFF;
    var g = (color >> 8) & 0xFF;
    var b = color & 0xFF;
    for (i in 0...width * height) {
      var idx = i * 4;
      pixelBuffer[idx] = r;
      pixelBuffer[idx + 1] = g;
      pixelBuffer[idx + 2] = b;
      pixelBuffer[idx + 3] = 255;
    }
    drawCallCount++;
  }

  public function pset(x:Int, y:Int, c:Int):Void {
    x -= cameraX;
    y -= cameraY;
    var r = (c >> 16) & 0xFF;
    var g = (c >> 8) & 0xFF;
    var b = c & 0xFF;
    setPixelRGBA(x, y, r, g, b);
    drawCallCount++;
  }

  public function pget(x:Int, y:Int):Int {
    x -= cameraX;
    y -= cameraY;
    return getPixelRGBA(x, y);
  }

  public function line(x0:Int, y0:Int, x1:Int, y1:Int, c:Int):Void {
    x0 -= cameraX; y0 -= cameraY;
    x1 -= cameraX; y1 -= cameraY;
    var r = (c >> 16) & 0xFF;
    var g = (c >> 8) & 0xFF;
    var b = c & 0xFF;
    // Bresenham's — integer only
    var dx = Math.abs(x1 - x0);
    var dy = Math.abs(y1 - y0);
    var sx = x0 < x1 ? 1 : -1;
    var sy = y0 < y1 ? 1 : -1;
    var err = dx - dy;
    while (true) {
      setPixelRGBA(x0, y0, r, g, b);
      if (x0 == x1 && y0 == y1) break;
      var e2 = 2 * err;
      if (e2 > -dy) { err -= dy; x0 += sx; }
      if (e2 < dx) { err += dx; y0 += sy; }
    }
    drawCallCount++;
  }

  public function rect(x:Int, y:Int, w:Int, h:Int, c:Int):Void {
    x -= cameraX; y -= cameraY;
    var r = (c >> 16) & 0xFF;
    var g = (c >> 8) & 0xFF;
    var b = c & 0xFF;
    for (yy in y...y + h) {
      for (xx in x...x + w) {
        setPixelRGBA(xx, yy, r, g, b);
      }
    }
    drawCallCount++;
  }

  public function rectb(x:Int, y:Int, w:Int, h:Int, c:Int):Void {
    x -= cameraX; y -= cameraY;
    var r = (c >> 16) & 0xFF;
    var g = (c >> 8) & 0xFF;
    var b = c & 0xFF;
    for (xx in x...x + w) { setPixelRGBA(xx, y, r, g, b); setPixelRGBA(xx, y + h - 1, r, g, b); }
    for (yy in y...y + h) { setPixelRGBA(x, yy, r, g, b); setPixelRGBA(x + w - 1, yy, r, g, b); }
    drawCallCount++;
  }

  public function circ(cx:Int, cy:Int, r:Int, c:Int):Void {
    cx -= cameraX; cy -= cameraY;
    var cr = (c >> 16) & 0xFF;
    var cg = (c >> 8) & 0xFF;
    var cb = c & 0xFF;
    // Midpoint circle — integer only
    var x = r;
    var y = 0;
    var err = 1 - x;
    while (x >= y) {
      setPixelRGBA(cx + x, cy + y, cr, cg, cb);
      setPixelRGBA(cx - x, cy + y, cr, cg, cb);
      setPixelRGBA(cx + x, cy - y, cr, cg, cb);
      setPixelRGBA(cx - x, cy - y, cr, cg, cb);
      setPixelRGBA(cx + y, cy + x, cr, cg, cb);
      setPixelRGBA(cx - y, cy + x, cr, cg, cb);
      setPixelRGBA(cx + y, cy - x, cr, cg, cb);
      setPixelRGBA(cx - y, cy - x, cr, cg, cb);
      y++;
      if (err < 0) { err += 2 * y + 1; }
      else { x--; err += 2 * (y - x) + 1; }
    }
    drawCallCount++;
  }

  public function circb(cx:Int, cy:Int, r:Int, c:Int):Void {
    circ(cx, cy, r, c); // Same algorithm
    drawCallCount++;
  }

  public function print(text:String, x:Int, y:Int, c:Int):Void {
    x -= cameraX; y -= cameraY;
    var r = (c >> 16) & 0xFF;
    var g = (c >> 8) & 0xFF;
    var b = c & 0xFF;
    // Simple 5x7 bitmap font rendering
    // For each character, draw columns from a bitmap pattern
    for (i in 0...text.length) {
      var ch = text.charCodeAt(i);
      var charX = x + i * 6;
      var pattern = getCharPattern(ch);
      for (col in 0...5) {
        for (row in 0...7) {
          if ((pattern[row] >> (4 - col)) & 1 == 1) {
            setPixelRGBA(charX + col, y + row, r, g, b);
          }
        }
      }
    }
    drawCallCount++;
  }

  public function spr(n:Int, x:Int, y:Int):Void {
    x -= cameraX; y -= cameraY;
    // Placeholder: draw a colored rect as sprite
    var r = (n * 37) & 0xFF;
    var g = (n * 73) & 0xFF;
    var b = (n * 113) & 0xFF;
    rect(x, y, 16, 16, (r << 16) | (g << 8) | b);
    rectb(x, y, 16, 16, 0xFFFFFF);
    drawCallCount++;
  }

  public function btn(id:String):Bool {
    return keys.exists(id) && keys.get(id);
  }

  public function btnp(id:String):Bool {
    return keysJustPressed.exists(id) && keysJustPressed.get(id);
  }

  public function mouseX():Int return _mouseX;
  public function mouseY():Int return _mouseY;

  public function keyDown(code:String):Bool {
    return keys.exists(code) && keys.get(code);
  }

  public function keyPressed(code:String):Bool {
    return keysJustPressed.exists(code) && keysJustPressed.get(code);
  }

  public function sfx(n:Int):Void {
    // Audio placeholder — would use Web Audio API
  }

  public function music(n:Int):Void {
    // Audio placeholder
  }

  public function audioStop():Void {
    // Stop all audio
  }

  public function timeMs():Int {
    return Std.int(now() - startTime);
  }

  public function deltaTime():Float return _delta;

  public function fps():Int return currentFps;
  public function getFps():Int return currentFps;

  public function stat(n:Int):Int {
    return switch n {
      case 0: width;
      case 1: height;
      case 2: currentFps;
      case 3: drawCallCount;
      case 4: Std.int(frameCount);
      case _: 0;
    };
  }

  public function randomInt(max:Int):Int {
    return Std.int(Math.random() * max);
  }

  public function randomInt64(max:Float):Float {
    var f = Math.random() * cast(max, Float);
    return Std.int(f);
  }

  public function randomFloat():Float {
    return Math.random();
  }

  // ═══════════════════════════════════════════
  // Camera
  // ═══════════════════════════════════════════

  public function setCamera(x:Int, y:Int):Void {
    cameraX = x;
    cameraY = y;
  }

  public function getCameraX():Int return cameraX;
  public function getCameraY():Int return cameraY;

  // ═══════════════════════════════════════════
  // Font data — 5x7 bitmap patterns for printable ASCII
  // ═══════════════════════════════════════════

  /**
   * Get 5-column bitmap pattern for a character.
   * Each row is a 5-bit value (leftmost bit = leftmost column).
   */
  function getCharPattern(charCode:Int):Array<Int> {
    // Only handle printable ASCII 32-126
    return switch charCode {
      case 32: [0, 0, 0, 0, 0, 0, 0]; // Space
      case 33: [0x04, 0x04, 0x04, 0x04, 0x04, 0x00, 0x04]; // !
      case 48: [0x0E, 0x11, 0x13, 0x15, 0x19, 0x11, 0x0E]; // 0
      case 49: [0x04, 0x0C, 0x04, 0x04, 0x04, 0x04, 0x0E]; // 1
      case 50: [0x0E, 0x11, 0x01, 0x06, 0x08, 0x10, 0x1F]; // 2
      case 51: [0x0E, 0x11, 0x01, 0x06, 0x01, 0x11, 0x0E]; // 3
      case 52: [0x02, 0x06, 0x0A, 0x12, 0x1F, 0x02, 0x02]; // 4
      case 53: [0x1F, 0x10, 0x1E, 0x01, 0x01, 0x11, 0x0E]; // 5
      case 54: [0x06, 0x08, 0x10, 0x1E, 0x11, 0x11, 0x0E]; // 6
      case 55: [0x1F, 0x01, 0x02, 0x04, 0x08, 0x08, 0x08]; // 7
      case 56: [0x0E, 0x11, 0x11, 0x0E, 0x11, 0x11, 0x0E]; // 8
      case 57: [0x0E, 0x11, 0x11, 0x0F, 0x01, 0x02, 0x0C]; // 9
      case 65: [0x0E, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11]; // A
      case 66: [0x1E, 0x11, 0x11, 0x1E, 0x11, 0x11, 0x1E]; // B
      case 67: [0x0E, 0x11, 0x10, 0x10, 0x10, 0x11, 0x0E]; // C
      case 68: [0x1E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x1E]; // D
      case 69: [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x1F]; // E
      case 70: [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x10]; // F
      case 71: [0x0E, 0x11, 0x10, 0x17, 0x11, 0x11, 0x0E]; // G
      case 72: [0x11, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11]; // H
      case 73: [0x0E, 0x04, 0x04, 0x04, 0x04, 0x04, 0x0E]; // I
      case 74: [0x07, 0x02, 0x02, 0x02, 0x02, 0x12, 0x0C]; // J
      case 75: [0x11, 0x12, 0x14, 0x18, 0x14, 0x12, 0x11]; // K
      case 76: [0x10, 0x10, 0x10, 0x10, 0x10, 0x10, 0x1F]; // L
      case 77: [0x11, 0x1B, 0x15, 0x15, 0x11, 0x11, 0x11]; // M
      case 78: [0x11, 0x19, 0x15, 0x13, 0x11, 0x11, 0x11]; // N
      case 79: [0x0E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E]; // O
      case 80: [0x1E, 0x11, 0x11, 0x1E, 0x10, 0x10, 0x10]; // P
      case 81: [0x0E, 0x11, 0x11, 0x11, 0x15, 0x12, 0x0D]; // Q
      case 82: [0x1E, 0x11, 0x11, 0x1E, 0x14, 0x12, 0x11]; // R
      case 83: [0x0E, 0x11, 0x10, 0x0E, 0x01, 0x11, 0x0E]; // S
      case 84: [0x1F, 0x04, 0x04, 0x04, 0x04, 0x04, 0x04]; // T
      case 85: [0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E]; // U
      case 86: [0x11, 0x11, 0x11, 0x11, 0x0A, 0x0A, 0x04]; // V
      case 87: [0x11, 0x11, 0x11, 0x15, 0x15, 0x1B, 0x11]; // W
      case 88: [0x11, 0x11, 0x0A, 0x04, 0x0A, 0x11, 0x11]; // X
      case 89: [0x11, 0x11, 0x0A, 0x04, 0x04, 0x04, 0x04]; // Y
      case 90: [0x1F, 0x01, 0x02, 0x04, 0x08, 0x10, 0x1F]; // Z
      // Lowercase = uppercase for simplicity
      case c if (c >= 97 && c <= 122): getCharPattern(c - 32);
      case 46: [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x04]; // .
      case 44: [0x00, 0x00, 0x00, 0x00, 0x00, 0x04, 0x08]; // ,
      case 58: [0x00, 0x00, 0x04, 0x00, 0x00, 0x04, 0x00]; // :
      case 59: [0x00, 0x00, 0x04, 0x00, 0x00, 0x04, 0x08]; // ;
      case 45: [0x00, 0x00, 0x00, 0x0E, 0x00, 0x00, 0x00]; // -
      case 95: [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x1F]; // _
      case 43: [0x00, 0x04, 0x04, 0x1F, 0x04, 0x04, 0x00]; // +
      case 61: [0x00, 0x00, 0x1F, 0x00, 0x1F, 0x00, 0x00]; // =
      case 47: [0x01, 0x02, 0x02, 0x04, 0x08, 0x08, 0x10]; // /
      case 92: [0x10, 0x08, 0x08, 0x04, 0x02, 0x02, 0x01]; // \
      case 40: [0x02, 0x04, 0x08, 0x08, 0x08, 0x04, 0x02]; // (
      case 41: [0x08, 0x04, 0x02, 0x02, 0x02, 0x04, 0x08]; // )
      case 91: [0x0E, 0x08, 0x08, 0x08, 0x08, 0x08, 0x0E]; // [
      case 93: [0x0E, 0x02, 0x02, 0x02, 0x02, 0x02, 0x0E]; // ]
      case 34: [0x0A, 0x0A, 0x00, 0x00, 0x00, 0x00, 0x00]; // "
      case 39: [0x04, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00]; // '
      case 63: [0x0E, 0x11, 0x01, 0x02, 0x04, 0x00, 0x04]; // ?
      case 33: [0x04, 0x04, 0x04, 0x04, 0x04, 0x00, 0x04]; // !
      case 64: [0x0E, 0x11, 0x17, 0x15, 0x17, 0x10, 0x0E]; // @
      case 35: [0x0A, 0x1F, 0x0A, 0x0A, 0x1F, 0x0A, 0x00]; // #
      case 36: [0x0E, 0x15, 0x14, 0x0E, 0x05, 0x15, 0x0E]; // $
      case 37: [0x19, 0x1A, 0x04, 0x08, 0x16, 0x13, 0x00]; // %
      case 94: [0x04, 0x0A, 0x11, 0x00, 0x00, 0x00, 0x00]; // ^
      case 38: [0x0C, 0x12, 0x14, 0x08, 0x15, 0x12, 0x0D]; // &
      case 42: [0x00, 0x04, 0x15, 0x0E, 0x15, 0x04, 0x00]; // *
      case 96: [0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00]; // `
      case 126: [0x00, 0x08, 0x15, 0x02, 0x00, 0x00, 0x00]; // ~
      case _: [0x1F, 0x1F, 0x1F, 0x1F, 0x1F, 0x1F, 0x1F]; // Unknown = block
    };
  }

  // ═══════════════════════════════════════════
  // Direct framebuffer access (for advanced cartridges)
  // ═══════════════════════════════════════════

  /**
   * Get direct framebuffer manipulation for cartridges that need it.
   * Returns a Dynamic so the Haxe compiler doesn't need typed array API.
   */
  public function getPixelData():Dynamic {
    return framebuffer;
  }

  /**
   * Get the raw pixel buffer for direct manipulation.
   */
  public function getPixelBuffer():js.html.Uint8ClampedArray {
    return pixelBuffer;
  }

  /**
   * Clear to transparent black.
   */
  public function clearTransparent():Void {
    for (i in 0...width * height * 4) {
      pixelBuffer[i] = 0;
    }
    drawCallCount++;
  }

  // ═══════════════════════════════════════════
  // Timing
  // ═══════════════════════════════════════════

  static inline function now():Float {
    return js.Browser.window.performance.now();
  }

  public function getFrameCount():Float return frameCount;
  public function getDeltaTime():Float return _delta;
}
