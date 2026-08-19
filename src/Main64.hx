/**
 * Main64.hx — Entry point for the 64-bit fantasy VM.
 *
 * Wires the full 64-bit pipeline:
 *   Source → Tokens → Cartridge IR → ResolvedCartridge → 64-bit Bytecode → VM64 → Framebuffer → Canvas
 *
 * Exposes:
 *   window.haxeCompile64(source) — compile and run a cartridge
 *   window.haxeVM64 — direct access to the VM for tooling
 *   window.haxeEcosystem — membership + storefront API
 */
package;

import engine64.VM64;
import engine64.HostAPI64;
import engine64.Canvas2DHost64;
import engine64.Emitter64;
import engine64.Value64;
import engine64.Value64Tools;
import engine64.Memory64;
import constraint.ConstraintValidator;
import constraint.ConstraintRefusal;
import compiler.Tokenizer;
import compiler.Parser;
import layout.LayoutResolver;
import ecosystem.MembershipTools;
import ecosystem.MembershipTier;
import ecosystem.Storefront;
import ecosystem.Creator;
import ecosystem.Revenue;

class Main64 {
  static var vm:VM64;
  static var host:Canvas2DHost64;
  static var resolver:LayoutResolver;
  static var emitter:Emitter64;
  static var memory:Memory64;

  // Ecosystem
  static var storefront:Storefront;
  static var creatorSystem:Creator;
  static var revenueEngine:Revenue;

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

    // Create 64-bit render target
    host = new Canvas2DHost64(canvas, width, height, scale);

    // Create 64-bit memory
    memory = new Memory64();

    // Create 64-bit VM
    vm = new VM64(host, memory);

    // Create layout resolver (shared with original pipeline)
    resolver = new LayoutResolver();

    // Create 64-bit emitter
    emitter = new Emitter64();

    // Initialize ecosystem
    storefront = new Storefront();
    creatorSystem = new Creator();
    revenueEngine = new Revenue();

    // Expose to JS
    untyped window.haxeVM64 = vm;
    untyped window.haxeHost64 = host;
    untyped window.haxeCompile64 = compileSource;
    untyped window.haxeValidate64 = validateSource;
    untyped window.haxeEcosystem = {
      storefront: storefront,
      creators: creatorSystem,
      revenue: revenueEngine,
      membership: MembershipTools,
    };

    // Register host functions
    registerHostFunctions();

    // Run default cartridge
    compileSource(DemoCartridge.source());

    trace("Haxe Fantasy VM 64-bit ready.");
  }

  /**
   * Register all host functions the VM can call.
   */
  static function registerHostFunctions():Void {
    // Math functions
    vm.setGlobal("sqrt", VHostFn("sqrt", 1));
    vm.setGlobal("pow", VHostFn("pow", 2));
    vm.setGlobal("sin", VHostFn("sin", 1));
    vm.setGlobal("cos", VHostFn("cos", 1));
    vm.setGlobal("tan", VHostFn("tan", 1));
    vm.setGlobal("atan2", VHostFn("atan2", 2));
    vm.setGlobal("floor", VHostFn("floor", 1));
    vm.setGlobal("ceil", VHostFn("ceil", 1));
    vm.setGlobal("abs", VHostFn("abs", 1));
    vm.setGlobal("min", VHostFn("min", 2));
    vm.setGlobal("max", VHostFn("max", 2));
    vm.setGlobal("clamp", VHostFn("clamp", 3));

    // RNG
    vm.setGlobal("rnd", VHostFn("random_float", 0));
    vm.setGlobal("rndi", VHostFn("random_int", 1));
    vm.setGlobal("rnd64", VHostFn("random_int64", 1));

    // Input
    vm.setGlobal("btn", VHostFn("btn", 1));
    vm.setGlobal("btnp", VHostFn("btnp", 1));
    vm.setGlobal("mouse_x", VHostFn("mouse_x", 0));
    vm.setGlobal("mouse_y", VHostFn("mouse_y", 0));
    vm.setGlobal("key_down", VHostFn("key_down", 1));
    vm.setGlobal("key_pressed", VHostFn("key_pressed", 1));

    // System
    vm.setGlobal("time", VHostFn("time_ms", 0));
    vm.setGlobal("time_sec", VHostFn("time_sec", 0));
    vm.setGlobal("dt", VHostFn("delta_time", 0));
    vm.setGlobal("fps", VHostFn("fps", 0));
    vm.setGlobal("stat", VHostFn("stat", 1));

    // Graphics (high-level wrappers)
    vm.setGlobal("cls", VHostFn("cls", 1));
    vm.setGlobal("pset", VHostFn("pset", 3));
    vm.setGlobal("pget", VHostFn("pget", 2));
    vm.setGlobal("line", VHostFn("line", 5));
    vm.setGlobal("rect", VHostFn("rect", 5));
    vm.setGlobal("rectb", VHostFn("rectb", 5));
    vm.setGlobal("circ", VHostFn("circ", 4));
    vm.setGlobal("circb", VHostFn("circb", 4));
    vm.setGlobal("print", VHostFn("print", 4));
    vm.setGlobal("spr", VHostFn("spr", 3));

    // Camera
    vm.setGlobal("camera", VHostFn("camera_set", 2));

    // Debug
    vm.setGlobal("trace", VHostFn("trace", 1));
  }

  /**
   * Constraint gate: parse source, validate against the cartridge's own
   * manifest, return every refusal. API only — compilation is not refused
   * here; the generator consumes this loop.
   */
  static function validateSource(source:String):Array<ConstraintRefusal> {
    try {
      var cartridge = new Parser(new Tokenizer(source).tokenize()).parse();
      return ConstraintValidator.validate(cartridge, cartridge.constraints);
    } catch (e:Dynamic) {
      trace('Validate error: $e');
      return [{ rule: "parse", detail: Std.string(e) }];
    }
  }

  /**
   * Full 64-bit pipeline: source → tokens → IR → resolved IR → bytecode → VM → canvas.
   */
  static function compileSource(source:String):Void {
    try {
      // Update input state
      host.updateInput();

      // Phase 1: Tokenize
      var tokenizer = new Tokenizer(source);
      var tokens = tokenizer.tokenize();

      // Phase 2: Parse → Cartridge IR
      var parser = new Parser(tokens);
      var cartridge = parser.parse();

      // Phase 3: Layout resolution → ResolvedCartridge
      var resolved = resolver.resolve(cartridge);

      // Phase 4: Emit → 64-bit Bytecode
      var chunk = emitter.emitResolved(resolved);

      // Phase 5: Load + Execute
      vm.load(chunk);
      vm.execute();

      // Phase 6: Present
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
        drawCalls: host.drawCallCount,
        fps: host.getFps(),
        frameCount: Std.string(host.getFrameCount()),
      };
      untyped window.updateInspector64(stats);

      trace('64-bit Pipeline: ${stats.sprites} sprites, ${stats.texts} texts, ${stats.bytecode} bytes, ${stats.drawCalls} draw calls');
    } catch (e:Dynamic) {
      trace('Compile error: $e');
      untyped console.error(e);
    }
  }
}

// ═══════════════════════════════════════════
// Demo Cartridge — exercises the 64-bit engine
// ═══════════════════════════════════════════

class DemoCartridge {
  public static function source():String {
    return "
; @title Demo Cartridge 64-bit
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
    (text \"HELLO HAXE 64\" :x 4 :y 4 :size label)
    (layout row :gap 4
      (text \"SCORE:\" :x 200 :y 4)
      (text \"0\" :x 240 :y 4))))
";
  }
}
