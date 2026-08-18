/**
 * TestIr.hx — IR construction and token resolution tests.
 */
package;

import ir.Ir;
import ir.Token;
import ir.Value;

class TestIr {
  public static function main() {
    var passed = 0;
    var failed = 0;

    // Test: ColorToken resolution
    var bg = ColorToken.resolve("bg");
    if (bg == ColorToken.Bg) passed++ else { failed++; trace("FAIL: ColorToken bg"); }

    var text = ColorToken.resolve("text");
    if (text == ColorToken.Text) passed++ else { failed++; trace("FAIL: ColorToken text"); }

    // Test: TypeToken resolution
    var label = TypeToken.resolve("label");
    if (label == TypeToken.Label) passed++ else { failed++; trace("FAIL: TypeToken label"); }

    // Test: SpaceToken resolution
    var s8 = SpaceToken.resolve("8");
    if (s8 == SpaceToken.S8) passed++ else { failed++; trace("FAIL: SpaceToken 8"); }

    // Test: Palette resolution
    var pico = Palettes.resolve("pico-8");
    if (pico.length == 16) passed++ else { failed++; trace("FAIL: PICO-8 palette"); }

    var nes = Palettes.resolve("nes");
    if (nes.length == 16) passed++ else { failed++; trace("FAIL: NES palette"); }

    // Test: Value equality
    var a = VInt(42);
    var b = VInt(42);
    var c = VInt(43);
    if (ValueTools.equals(a, b)) passed++ else { failed++; trace("FAIL: VInt equals"); }
    if (!ValueTools.equals(a, c)) passed++ else { failed++; trace("FAIL: VInt not-equals"); }

    // Test: Value truthiness
    if (ValueTools.isTruthy(VBool(true))) passed++ else { failed++; trace("FAIL: truthy true"); }
    if (!ValueTools.isTruthy(VBool(false))) passed++ else { failed++; trace("FAIL: truthy false"); }
    if (!ValueTools.isTruthy(VInt(0))) passed++ else { failed++; trace("FAIL: truthy zero"); }
    if (ValueTools.isTruthy(VInt(1))) passed++ else { failed++; trace("FAIL: truthy one"); }

    // Test: CartridgeBuilder
    var builder = new CartridgeBuilder();
    builder.meta.title = "Test Cart";
    builder.screen.width = 128;
    builder.screen.height = 128;
    builder.addSprite({
      kind: Sprite, name: "test", x: 0, y: 0, width: 16, height: 16,
      sheet: "", frame: 0, flipX: false, flipY: false,
    });
    builder.addText({
      kind: Text, content: "Hello", x: 0, y: 0, size: 13, color: 0xFFFFFF,
    });
    var cart = builder.build();
    if (cart.meta.title == "Test Cart") passed++ else { failed++; trace("FAIL: CartridgeBuilder title"); }
    if (cart.sprites.length == 1) passed++ else { failed++; trace("FAIL: CartridgeBuilder sprites"); }
    if (cart.texts.length == 1) passed++ else { failed++; trace("FAIL: CartridgeBuilder texts"); }

    trace('TestIr: $passed passed, $failed failed');
    if (failed > 0) throw "Tests failed";
  }
}
