/**
 * Main.hx — Entry point. Wires the full compiler pipeline.
 *
 * Source → Tokens → Cartridge IR → ResolvedCartridge → Bytecode → VM → Framebuffer → Canvas
 *
 * No backend. No server. Just Haxe all the way to pixels.
 */
package;

import vm.VM;
import vm.HostAPI;
import compiler.Tokenizer;
import compiler.Parser;
import compiler.Emitter;
import layout.LayoutResolver;
import host.Canvas2DHost;
import ir.Ir;
import ir.Token.Palettes;
import ir.Value;

class Main {
  static var vm:VM;
  static var host:Canvas2DHost;
  static var resolver:LayoutResolver;
  static var width = 256;
  static var height = 240;
  static var scale = 2;

  static function main() {
    js.Browser.window.onload = function() {
      boot();
    };
  }

  static function boot() {
    var canvas:js.html.CanvasElement = cast js.Browser.document.getElementById("vm-canvas");
    if (canvas == null) {
      trace("Error: #vm-canvas not found");
      return;
    }

    var palette = Palettes.PICO_8;

    // Create render target
    host = new Canvas2DHost(canvas, width, height, palette, scale);

    // Create VM
    vm = new VM(host);

    // Create layout resolver
    resolver = new LayoutResolver();

    // Expose to JS
    untyped window.vmHost = host;
    untyped window.haxeCompile = compileSource;

    // Run default cartridge
    compileSource(DemoCartridge.source());
  }

  /**
   * Full pipeline: source → tokens → IR → resolved IR → bytecode → VM → canvas.
   */
  static function compileSource(source:String):Void {
    try {
      // Phase 1: Tokenize
      var tokenizer = new Tokenizer(source);
      var tokens = tokenizer.tokenize();

      // Phase 2: Parse → Cartridge IR
      var parser = new Parser(tokens);
      var cartridge = parser.parse();

      // Phase 3: Layout resolution → ResolvedCartridge
      var resolved = resolver.resolve(cartridge);

      // Phase 4: Emit → Bytecode
      var emitter = new Emitter();
      var chunk = emitter.emitResolved(resolved);

      // Phase 5: Load + Execute
      vm.load(chunk);
      vm.setGlobal("btn", VHostFn("btn", 1));
      vm.setGlobal("btnp", VHostFn("btnp", 1));
      vm.setGlobal("time", VHostFn("time", 0));
      vm.setGlobal("stat", VHostFn("stat", 1));

      vm.execute();
      host.present();

      // Update inspector
      var stats = {
        width: resolved.width,
        height: resolved.height,
        layers: resolved.layers.length,
        sprites: resolved.sprites.length,
        texts: resolved.texts.length,
        layouts: cartridge.layouts.length,
        bytecode: chunk.length,
        palette: "pico-8",
      };
      untyped window.updateInspector(stats);

      trace('Pipeline: ${stats.sprites} sprites, ${stats.texts} texts, ${stats.bytecode} bytes');
    } catch (e:Dynamic) {
      trace('Compile error: $e');
      untyped console.error(e);
    }
  }
}

// ═══════════════════════════════════════════
// Demo Cartridge — exercises the layout engine
// ═══════════════════════════════════════════

class DemoCartridge {
  public static function source():String {
    return "
; @title Demo Cartridge
; @author Haxe Fantasy VM
; @resolution 256 240

(screen 256 240
  (palette pico-8)

  (layer background
    (tilemap \"bg\" 32 30))

  (layer game
    (sprite \"player\" :x 128 :y 120)
    (layout row :gap 8 :align center
      (sprite \"enemy1\" :x 50 :y 40)
      (sprite \"enemy2\" :x 100 :y 40)))

  (layer ui
    (text \"HELLO HAXE\" :x 4 :y 4 :size label)
    (layout row :gap 4
      (text \"SCORE:\" :x 200 :y 4)
      (text \"0\" :x 240 :y 4))))
";
  }
}
