/**
 * Main.hx — Entry point. Wires VM + compiler + layout + host + UI.
 *
 * The bootstrap: create the host, wire up the UI, expose compile/run to JS.
 * No backend. No server. Just Haxe → IR → Bytecode → Canvas.
 */
package;

import vm.VM;
import vm.Framebuffer;
import vm.HostAPI;
import compiler.Tokenizer;
import compiler.Parser;
import compiler.Emitter;
import host.Canvas2DHost;
import ir.Ir;
import ir.Token.Palettes;
import ir.Value;

class Main {
  static var vm:VM;
  static var host:Canvas2DHost;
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

    // Create the host (render target)
    host = new Canvas2DHost(canvas, width, height, palette, scale);

    // Create the VM
    vm = new VM(host);

    // Expose to JS for UI wiring
    untyped window.vmHost = host;
    untyped window.haxeCompile = compileSource;

    // Auto-run the default cartridge
    compileSource(DemoCartridge.source());
  }

  /**
   * Compile a cartridge source string through the full pipeline.
   * Exposed to JS as window.haxeCompile(source).
   */
  static function compileSource(source:String):Void {
    try {
      // Phase 1: Tokenize
      var tokenizer = new Tokenizer(source);
      var tokens = tokenizer.tokenize();

      // Phase 2: Parse → IR (Cartridge from Ir.hx)
      var parser = new Parser(tokens);
      var cartridge = parser.parse();

      // Phase 3: Emit → Bytecode
      var emitter = new Emitter();
      var chunk = emitter.emitCartridge(cartridge);

      // Phase 4: Load + Run
      vm.load(chunk);

      // Set up host API globals
      vm.setGlobal("btn", VHostFn("btn", 1));
      vm.setGlobal("btnp", VHostFn("btnp", 1));
      vm.setGlobal("time", VHostFn("time", 0));
      vm.setGlobal("stat", VHostFn("stat", 1));

      // Execute once to draw initial frame
      vm.execute();
      host.present();

      // Update inspector
      var stats = {
        width: cartridge.screen.width,
        height: cartridge.screen.height,
        layers: cartridge.layers.length,
        sprites: cartridge.sprites.length,
        texts: cartridge.texts.length,
        layouts: cartridge.layouts.length,
        bytecode: chunk.length,
        palette: "pico-8",
      };
      untyped window.updateInspector(stats);

      trace('Compiled: ${stats.bytecode} bytes, ${stats.sprites} sprites, ${stats.texts} texts, ${stats.layouts} layouts');
    } catch (e:Dynamic) {
      trace('Compile error: $e');
      untyped console.error(e);
    }
  }
}

// ═══════════════════════════════════════════
// Demo Cartridge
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
