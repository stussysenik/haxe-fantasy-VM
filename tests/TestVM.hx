/**
 * TestVM.hx — VM execution tests.
 */
package;

import compiler.Tokenizer;
import compiler.Parser;
import compiler.Emitter;
import layout.LayoutResolver;
import vm.VM;
import vm.HostAPI;
import ir.Value;

// A minimal host that records draw calls for testing
class TestHost implements HostAPI {
  public var drawCalls:Array<String> = [];
  public var pixels:Array<Int> = [];
  public var width:Int = 256;
  public var height:Int = 240;

    public function new() {
      pixels = [for (i in 0...width * height) 0];
    }

    public function cls(color:Int):Void {
      drawCalls.push("cls(" + color + ")");
      for (i in 0...pixels.length) pixels[i] = color;
    }

    public function pset(x:Int, y:Int, c:Int):Void {
      drawCalls.push("pset(" + x + "," + y + "," + c + ")");
      if (x >= 0 && x < width && y >= 0 && y < height) {
        pixels[y * width + x] = c;
      }
    }

    public function pget(x:Int, y:Int):Int {
      if (x >= 0 && x < width && y >= 0 && y < height) {
        return pixels[y * width + x];
      }
      return 0;
    }

    public function line(x0:Int, y0:Int, x1:Int, y1:Int, c:Int):Void {
      drawCalls.push("line(" + x0 + "," + y0 + "," + x1 + "," + y1 + "," + c + ")");
    }

    public function rect(x:Int, y:Int, w:Int, h:Int, c:Int):Void {
      drawCalls.push("rect(" + x + "," + y + "," + w + "," + h + "," + c + ")");
    }

    public function rectb(x:Int, y:Int, w:Int, h:Int, c:Int):Void {
      drawCalls.push("rectb(" + x + "," + y + "," + w + "," + h + "," + c + ")");
    }

    public function circ(cx:Int, cy:Int, r:Int, c:Int):Void {
      drawCalls.push("circ(" + cx + "," + cy + "," + r + "," + c + ")");
    }

    public function circb(cx:Int, cy:Int, r:Int, c:Int):Void {
      drawCalls.push("circb(" + cx + "," + cy + "," + r + "," + c + ")");
    }

    public function print(text:String, x:Int, y:Int, c:Int):Void {
      drawCalls.push("print(\"" + text + "\"," + x + "," + y + "," + c + ")");
    }

    public function spr(n:Int, x:Int, y:Int):Void {
      drawCalls.push("spr(" + n + "," + x + "," + y + ")");
    }

    public function btn(id:String):Bool return false;
    public function btnp(id:String):Bool return false;
    public function sfx(n:Int):Void {}
    public function music(n:Int):Void {}
    public function time():Int return 0;
    public function stat(n:Int):Int return 0;
  }

class TestVM {
  public static function main() {
    var passed = 0;
    var failed = 0;

    // Test: VM executes a simple cartridge
    var source = "
(screen 64 64
  (palette pico-8)
  (layer game
    (sprite \"test\" :x 10 :y 20)
    (text \"HI\" :x 0 :y 0 :size label)))
";
    var tokenizer = new Tokenizer(source);
    var tokens = tokenizer.tokenize();
    var parser = new Parser(tokens);
    var cart = parser.parse();
    var resolver = new LayoutResolver();
    var resolved = resolver.resolve(cart);
    var emitter = new Emitter();
    var chunk = emitter.emitResolved(resolved);

    var host = new TestHost();
    var vm = new VM(host);
    vm.load(chunk);
    vm.execute();

    // Should have draw calls
    if (host.drawCalls.length > 0) passed++ else { failed++; trace("FAIL: no draw calls"); }

    // Should have cleared screen
    var hasClear = false;
    for (call in host.drawCalls) {
      if (call.indexOf("cls(") >= 0) hasClear = true;
    }
    if (hasClear) passed++ else { failed++; trace("FAIL: no cls call"); }

    // Should have drawn sprite (rect)
    var hasRect = false;
    for (call in host.drawCalls) {
      if (call.indexOf("rect(") >= 0) hasRect = true;
    }
    if (hasRect) passed++ else { failed++; trace("FAIL: no rect call"); }

    // Should have drawn text (print)
    var hasPrint = false;
    for (call in host.drawCalls) {
      if (call.indexOf("print(") >= 0) hasPrint = true;
    }
    if (hasPrint) passed++ else { failed++; trace("FAIL: no print call"); }

    trace('TestVM: $passed passed, $failed failed');
    if (failed > 0) throw "Tests failed";
  }
}
