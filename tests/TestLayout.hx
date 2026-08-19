/**
 * TestLayout.hx — Layout engine tests.
 */
package;

import ir.Ir;
import ir.ConstraintManifestFactory;
import layout.LayoutEngine;
import layout.LayoutResolver;

class TestLayout {
  public static function main() {
    var passed = 0;
    var failed = 0;

    // Test: Row layout distributes children horizontally
    var rowLayout:LayoutNode = {
      kind: Layout,
      dir: Row,
      width: Fill,
      height: Fit,
      padding: 0,
      gap: 8,
      align: Start,
      justify: Start,
      children: [
        LSprite({ kind: Sprite, name: "a", x: 0, y: 0, width: 32, height: 16, sheet: "", frame: 0, flipX: false, flipY: false }),
        LSprite({ kind: Sprite, name: "b", x: 0, y: 0, width: 32, height: 16, sheet: "", frame: 0, flipX: false, flipY: false }),
        LSprite({ kind: Sprite, name: "c", x: 0, y: 0, width: 32, height: 16, sheet: "", frame: 0, flipX: false, flipY: false }),
      ],
    };

    var engine = new LayoutEngine();
    var constraints:Constraints = { minWidth: 0, maxWidth: 256, minHeight: 0, maxHeight: 240 };
    var box = engine.layout(rowLayout, constraints);

    // Children should be positioned horizontally with gaps
    if (box.children.length == 3) passed++ else { failed++; trace("FAIL: row children count " + box.children.length); }

    var childA = box.children[0];
    var childB = box.children[1];
    var childC = box.children[2];

    // Child A at x=0
    if (childA.x == 0) passed++ else { failed++; trace("FAIL: childA.x = " + childA.x); }

    // Child B at x = 32 + 8 (width + gap)
    if (childB.x == 40) passed++ else { failed++; trace("FAIL: childB.x = " + childB.x); }

    // Child C at x = 40 + 32 + 8
    if (childC.x == 80) passed++ else { failed++; trace("FAIL: childC.x = " + childC.x); }

    // Test: Column layout distributes vertically
    var colLayout:LayoutNode = {
      kind: Layout,
      dir: Column,
      width: Fill,
      height: Fit,
      padding: 0,
      gap: 4,
      align: Start,
      justify: Start,
      children: [
        LText({ kind: Text, content: "Line1", x: 0, y: 0, size: 13, color: 0xFFFFFF }),
        LText({ kind: Text, content: "Line2", x: 0, y: 0, size: 13, color: 0xFFFFFF }),
      ],
    };

    var colBox = engine.layout(colLayout, constraints);
    if (colBox.children.length == 2) passed++ else { failed++; trace("FAIL: col children " + colBox.children.length); }

    // Text child height is 8, so second child should be at y = 8 + 4
    var textA = colBox.children[0];
    var textB = colBox.children[1];
    if (textA.y == 0) passed++ else { failed++; trace("FAIL: textA.y = " + textA.y); }
    if (textB.y >= 8) passed++ else { failed++; trace("FAIL: textB.y = " + textB.y); }

    // Test: Nested layout resolution
    var nestedCart:Cartridge = {
      meta: { title: "Nested", author: "test", version: "1.0", slug: "nested", resolution: { width: 256, height: 240 }, palette: [] },
      screen: { kind: Screen, width: 256, height: 240, palette: ir.Token.Palettes.PICO_8 },
      layers: [],
      sprites: [
        { kind: Sprite, name: "s1", x: 0, y: 0, width: 16, height: 16, sheet: "", frame: 0, flipX: false, flipY: false },
        { kind: Sprite, name: "s2", x: 0, y: 0, width: 16, height: 16, sheet: "", frame: 0, flipX: false, flipY: false },
      ],
      tilemaps: [],
      texts: [
        { kind: Text, content: "nested", x: 0, y: 0, size: 13, color: 0xFFFFFF },
      ],
      layouts: [
        {
          kind: Layout,
          dir: Row,
          width: Fill,
          height: Fit,
          padding: 10,
          gap: 5,
          align: Center,
          justify: Start,
          children: [
            LSprite({ kind: Sprite, name: "s1", x: 0, y: 0, width: 16, height: 16, sheet: "", frame: 0, flipX: false, flipY: false }),
            LSprite({ kind: Sprite, name: "s2", x: 0, y: 0, width: 16, height: 16, sheet: "", frame: 0, flipX: false, flipY: false }),
            LText({ kind: Text, content: "nested", x: 0, y: 0, size: 13, color: 0xFFFFFF }),
          ],
        },
      ],
      effects: [],
      constraints: ConstraintManifestFactory.defaultManifest(),
    };

    var resolver = new LayoutResolver();
    var resolved = resolver.resolve(nestedCart);

    // Layout children get layout-resolved positions; flat elements outside
    // layouts keep their raw coordinates. The cart declares s1/s2 + the text
    // twice (flat list AND layout children), so both resolve: 4 sprites, 2 texts.
    if (resolved.sprites.length == 4) passed++ else { failed++; trace("FAIL: nested sprites " + resolved.sprites.length); }
    if (resolved.texts.length == 2) passed++ else { failed++; trace("FAIL: nested texts " + resolved.texts.length); }

    // Sprites should have layout-resolved positions (not raw 0,0)
    var resolvedS1 = resolved.sprites[0];
    var resolvedS2 = resolved.sprites[1];
    if (resolvedS1.x >= 10) passed++ else { failed++; trace("FAIL: s1.x should have padding, got " + resolvedS1.x); }
    if (resolvedS2.x > resolvedS1.x) passed++ else { failed++; trace("FAIL: s2.x should be > s1.x"); }

    trace('TestLayout: $passed passed, $failed failed');
    if (failed > 0) throw "Tests failed";
  }
}
