/**
 * LayoutResolver.hx — Cartridge IR → ResolvedCartridge.
 *
 * The gen UI compiler pass. Takes the IR (with layouts) and produces
 * a flat ResolvedCartridge where every element has absolute pixel positions.
 *
 * Layouts are containers that position their children. Non-layout elements
 * outside any layout keep their raw coordinates. Nested layouts accumulate offsets.
 *
 * Pure function: same IR → same resolution. Deterministic. Integer-only.
 */
package layout;

import ir.Ir;
import layout.LayoutEngine;
import layout.LayoutEngine.LayoutBox;
import layout.LayoutEngine.Constraints;

// ═══════════════════════════════════════════════════════════════
// Resolved IR — flat, positioned, ready for emission
// ═══════════════════════════════════════════════════════════════

typedef ResolvedSprite = {
  name:String,
  x:Int, y:Int,
  width:Int, height:Int,
  sheet:String,
  frame:Int,
  flipX:Bool,
  flipY:Bool,
  layer:String,
}

typedef ResolvedText = {
  content:String,
  x:Int, y:Int,
  size:Int,
  color:Int,
  layer:String,
}

typedef ResolvedTilemap = {
  name:String,
  x:Int, y:Int,
  cols:Int, rows:Int,
  tileSize:Int,
  tiles:Array<Int>,
  layer:String,
}

typedef ResolvedLayer = {
  name:String,
  visible:Bool,
  zIndex:Int,
}

typedef ResolvedCartridge = {
  width:Int,
  height:Int,
  palette:Array<Int>,
  layers:Array<ResolvedLayer>,
  sprites:Array<ResolvedSprite>,
  texts:Array<ResolvedText>,
  tilemaps:Array<ResolvedTilemap>,
  effects:Array<EffectNode>,
}

// ═══════════════════════════════════════════════════════════════
// Resolver
// ═══════════════════════════════════════════════════════════════

class LayoutResolver {
  var engine:LayoutEngine;

  public function new() {
    this.engine = new LayoutEngine();
  }

  /**
   * Resolve a Cartridge IR into a flat ResolvedCartridge.
   * Layouts are expanded — their children get absolute positions.
   * Elements not inside a layout keep their raw coordinates.
   */
  public function resolve(cart:Cartridge):ResolvedCartridge {
    var resolved:ResolvedCartridge = {
      width: cart.screen.width,
      height: cart.screen.height,
      palette: cart.screen.palette,
      layers: [],
      sprites: [],
      texts: [],
      tilemaps: [],
      effects: cart.effects.copy(),
    };

    // Resolve layers
    for (layer in cart.layers) {
      resolved.layers.push({
        name: layer.name,
        visible: layer.visible,
        zIndex: layer.zIndex,
      });
    }

    // Track which sprites/texts/tilemaps have been consumed by layouts
    var consumedSprites = new Map<Int, Bool>();
    var consumedTexts = new Map<Int, Bool>();
    var consumedTilemaps = new Map<Int, Bool>();

    // A layout that appears as a child of another layout is resolved as part
    // of its parent's tree — skip it here to avoid double resolution.
    var nestedLayouts = new Map<LayoutNode, Bool>();
    function markNested(l:LayoutNode):Void {
      for (c in l.children) {
        switch c {
          case LLayout(n):
            nestedLayouts[n] = true;
            markNested(n);
          case _:
        }
      }
    }
    for (layout in cart.layouts) markNested(layout);

    // Resolve layouts — these produce positioned children
    for (layout in cart.layouts) {
      if (nestedLayouts.exists(layout)) continue;
      var constraints:Constraints = {
        minWidth: 0, maxWidth: cart.screen.width,
        minHeight: 0, maxHeight: cart.screen.height,
      };
      var box = engine.layout(layout, constraints);
      resolveLayoutTree(layout, box, 0, 0, resolved, cart,
        consumedSprites, consumedTexts, consumedTilemaps);
    }

    // Add non-consumed sprites (those not inside any layout)
    for (i in 0...cart.sprites.length) {
      if (!consumedSprites.exists(i)) {
        var s = cart.sprites[i];
        resolved.sprites.push({
          name: s.name, x: s.x, y: s.y,
          width: s.width, height: s.height,
          sheet: s.sheet, frame: s.frame,
          flipX: s.flipX, flipY: s.flipY,
          layer: "default",
        });
      }
    }

    // Add non-consumed texts
    for (i in 0...cart.texts.length) {
      if (!consumedTexts.exists(i)) {
        var t = cart.texts[i];
        resolved.texts.push({
          content: t.content, x: t.x, y: t.y,
          size: t.size, color: t.color,
          layer: "default",
        });
      }
    }

    // Add non-consumed tilemaps
    for (i in 0...cart.tilemaps.length) {
      if (!consumedTilemaps.exists(i)) {
        var t = cart.tilemaps[i];
        resolved.tilemaps.push({
          name: t.name, x: t.x, y: t.y,
          cols: t.cols, rows: t.rows,
          tileSize: t.tileSize, tiles: t.tiles,
          layer: "default",
        });
      }
    }

    return resolved;
  }

  /**
   * Walk a layout tree and resolve child positions relative to parent offsets.
   */
  function resolveLayoutTree(
    node:LayoutNode,
    box:LayoutBox,
    offsetX:Int, offsetY:Int,
    resolved:ResolvedCartridge,
    cart:Cartridge,
    consumedSprites:Map<Int, Bool>,
    consumedTexts:Map<Int, Bool>,
    consumedTilemaps:Map<Int, Bool>,
  ):Void {
    for (i in 0...node.children.length) {
      var child = node.children[i];
      var childBox = box.children[i];

      switch child {
        case LLayout(nestedLayout):
          resolveLayoutTree(nestedLayout, childBox,
            offsetX + childBox.x, offsetY + childBox.y,
            resolved, cart, consumedSprites, consumedTexts, consumedTilemaps);

        case LSprite(sprite):
          resolved.sprites.push({
            name: sprite.name,
            x: offsetX + childBox.x,
            y: offsetY + childBox.y,
            width: childBox.width,
            height: childBox.height,
            sheet: sprite.sheet,
            frame: sprite.frame,
            flipX: sprite.flipX,
            flipY: sprite.flipY,
            layer: "default",
          });
          var spriteIdx = cart.sprites.indexOf(sprite);
          if (spriteIdx >= 0) consumedSprites[spriteIdx] = true;

        case LText(text):
          resolved.texts.push({
            content: text.content,
            x: offsetX + childBox.x,
            y: offsetY + childBox.y,
            size: text.size,
            color: text.color,
            layer: "default",
          });
          var textIdx = cart.texts.indexOf(text);
          if (textIdx >= 0) consumedTexts[textIdx] = true;

        case LTilemap(tilemap):
          resolved.tilemaps.push({
            name: tilemap.name,
            x: offsetX + childBox.x,
            y: offsetY + childBox.y,
            cols: tilemap.cols,
            rows: tilemap.rows,
            tileSize: tilemap.tileSize,
            tiles: tilemap.tiles,
            layer: "default",
          });
          var tmIdx = cart.tilemaps.indexOf(tilemap);
          if (tmIdx >= 0) consumedTilemaps[tmIdx] = true;
      }
    }
  }
}
