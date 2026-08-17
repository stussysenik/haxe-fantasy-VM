/**
 * Main.hx — Entry point. Wires VM + compiler + layout + host + UI.
 *
 * The bootstrap: create the host, load a cartridge, compile it,
 * run it in the VM, render the result.
 */
package;

import vm.VM;
import vm.Framebuffer;
import compiler.Tokenizer;
import compiler.Parser;
import compiler.Emitter;
import host.Canvas2DHost;
import ir.Ir;
import ir.Token.Palettes;

class Main {
  static function main() {
    // Wait for DOM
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

    // Resolution: 256×240 (NES-like), scaled 2×
    var width = 256;
    var height = 240;
    var scale = 2;
    var palette = Palettes.PICO_8;

    // Create the host (render target)
    var host = new Canvas2DHost(canvas, width, height, palette, scale);

    // Create the VM
    var vm = new VM(host);

    // Load and run a demo cartridge
    var source = DemoCartridge.source();
    runCartridge(vm, host, source);

    // Start the game loop
    var frame = 0;
    js.Browser.window.setInterval(function() {
      host.updateInput();
      vm.execute();
      host.present();
      frame++;
    }, 1000 / 60);
  }

  static function runCartridge(vm:VM, host:Canvas2DHost, source:String) {
    // Compile: Source → Tokens → IR → Bytecode
    var tokenizer = new Tokenizer(source);
    var tokens = tokenizer.tokenize();

    var parser = new Parser(tokens);
    var cartridge = parser.parse();

    var emitter = new Emitter();
    var chunk = emitter.emitCartridge(cartridge);

    // Load and run
    vm.load(chunk);

    // Set up host API globals
    vm.setGlobal("btn", VHostFn("btn", 1));
    vm.setGlobal("btnp", VHostFn("btnp", 1));
    vm.setGlobal("time", VHostFn("time", 0));
    vm.setGlobal("stat", VHostFn("stat", 1));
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
