/**
 * TestCompiler.hx — Tokenizer → Parser → Emitter pipeline tests.
 */
package;

import compiler.Tokenizer;
import compiler.Parser;
import compiler.Emitter;
import ir.Ir;
import layout.LayoutResolver;

class TestCompiler {
  public static function main() {
    var passed = 0;
    var failed = 0;

    // Test: Tokenizer
    var tokens = new Tokenizer("(screen 256 240)").tokenize();
    var tokenList = tokens;
    // Should produce: LParen, Symbol("screen"), Int(256), Int(240), RParen, Eof
    if (tokenList.length == 6) passed++ else { failed++; trace("FAIL: token count " + tokenList.length); }

    // Test: Tokenizer handles strings
    var tokens2 = new Tokenizer('(text "hello world")').tokenize();
    var hasString = false;
    for (t in tokens2) {
      switch t {
        case String(s) if (s == "hello world"): hasString = true;
        case _:
      }
    }
    if (hasString) passed++ else { failed++; trace("FAIL: string token"); }

    // Test: Parser produces Cartridge from Ir.hx
    var source = "
; @title Test Cart
; @author TestAuthor
; @resolution 128 128

(screen 128 128
  (palette pico-8)
  (layer game
    (sprite \"player\" :x 64 :y 64))
  (layer ui
    (text \"SCORE\" :x 4 :y 4 :size label)))
";
    var tokenizer = new Tokenizer(source);
    var t = tokenizer.tokenize();
    var parser = new Parser(t);
    var cart = parser.parse();

    if (cart.meta.title == "Test Cart") passed++ else { failed++; trace("FAIL: parse title = " + cart.meta.title); }
    if (cart.meta.author == "TestAuthor") passed++ else { failed++; trace("FAIL: parse author = " + cart.meta.author); }
    if (cart.screen.width == 128) passed++ else { failed++; trace("FAIL: parse width = " + cart.screen.width); }
    if (cart.layers.length == 2) passed++ else { failed++; trace("FAIL: parse layers = " + cart.layers.length); }
    if (cart.sprites.length == 1) passed++ else { failed++; trace("FAIL: parse sprites = " + cart.sprites.length); }
    if (cart.texts.length == 1) passed++ else { failed++; trace("FAIL: parse texts = " + cart.texts.length); }

    // Test: Sprite parsed with correct position
    var sprite = cart.sprites[0];
    if (sprite.x == 64 && sprite.y == 64) passed++ else { failed++; trace("FAIL: sprite pos " + sprite.x + "," + sprite.y); }

    // Test: Layout parsing
    var layoutSource = "
(screen 256 240
  (layer game
    (layout row :gap 8 :align center
      (sprite \"a\" :x 0 :y 0)
      (sprite \"b\" :x 10 :y 0)
      (layout column :gap 4
        (text \"hello\" :x 0 :y 0)
        (text \"world\" :x 0 :y 10)))))
";
    var lt = new Tokenizer(layoutSource).tokenize();
    var lc = new Parser(lt).parse();
    if (lc.layouts.length == 2) passed++ else { failed++; trace("FAIL: layout count = " + lc.layouts.length); }
    if (lc.sprites.length == 2) passed++ else { failed++; trace("FAIL: layout sprites = " + lc.sprites.length); }
    if (lc.texts.length == 2) passed++ else { failed++; trace("FAIL: layout texts = " + lc.texts.length); }

    // Test: Nested layout children — the outer row holds 2 sprites + 1 nested layout
    var outerLayout:LayoutNode = null;
    for (l in lc.layouts) if (l.dir == Row) outerLayout = l;
    var outerChildCount = outerLayout == null ? -1 : outerLayout.children.length;
    if (outerLayout != null && outerChildCount == 3) passed++ else { failed++; trace("FAIL: outer layout children = " + outerChildCount); }

    // Test: Layout resolution
    var resolver = new LayoutResolver();
    var resolved = resolver.resolve(lc);
    if (resolved.sprites.length == 2) passed++ else { failed++; trace("FAIL: resolved sprites = " + resolved.sprites.length); }
    if (resolved.texts.length == 2) passed++ else { failed++; trace("FAIL: resolved texts = " + resolved.texts.length); }

    // Test: Emitter produces bytecode from resolved cartridge
    var emitter = new Emitter();
    var chunk = emitter.emitResolved(resolved);
    if (chunk.length > 0) passed++ else { failed++; trace("FAIL: bytecode length = " + chunk.length); }

    trace('TestCompiler: $passed passed, $failed failed');
    if (failed > 0) throw "Tests failed";
  }
}
