/**
 * Parser.hx — Token array → IR (Cartridge).
 *
 * Parses the cartridge DSL into the typed IR from Ir.hx.
 * No intermediate types. ParsedNode is gone.
 * The parser builds a Cartridge directly — the IR is the source of truth.
 *
 * Parse at boundaries — after this pass, everything is typed.
 */
package compiler;

import ir.Ir;
import ir.Token;
import ir.ConstraintManifestFactory;
import ir.ConstraintManifest.TypeScale;
import compiler.Tokenizer;
import compiler.Tokenizer.Token;
import StringTools;

class Parser {
  var tokens:Array<Token>;
  var pos:Int;

  // The cartridge being built directly
  var cartridge:CartridgeBuilder;

  // Track which layer we're inside (for grouping)
  var currentLayer:String;

  public function new(tokens:Array<Token>) {
    this.tokens = tokens;
    this.pos = 0;
    this.cartridge = new CartridgeBuilder();
    this.currentLayer = "default";
  }

  public function parse():Cartridge {
    while (peek() != Eof) {
      switch peek() {
        case Comment(text):
          parseMeta(text);
          pos++;
        case LParen:
          parseTopLevelNode();
        case _:
          pos++;
      }
    }
    return cartridge.build();
  }

  // ═══════════════════════════════════════════
  // Metadata parsing
  // ═══════════════════════════════════════════

  function parseMeta(text:String):Void {
    if (text.indexOf("@title") >= 0) {
      cartridge.meta.title = StringTools.trim(text.split("@title")[1]);
    } else if (text.indexOf("@author") >= 0) {
      cartridge.meta.author = StringTools.trim(text.split("@author")[1]);
    } else if (text.indexOf("@resolution") >= 0) {
      var parts = StringTools.trim(text.split("@resolution")[1]).split(" ");
      cartridge.meta.resolution.width = Std.parseInt(parts[0]);
      cartridge.meta.resolution.height = Std.parseInt(parts[1]);
    } else if (text.indexOf("@version") >= 0) {
      cartridge.meta.version = StringTools.trim(text.split("@version")[1]);
    } else if (text.indexOf("@slug") >= 0) {
      cartridge.meta.slug = StringTools.trim(text.split("@slug")[1]);
    }
  }

  // ═══════════════════════════════════════════
  // Top-level node dispatch
  // ═══════════════════════════════════════════

  function parseTopLevelNode():Void {
    consume(LParen, "Expected '(' at top level");
    var name = consumeSymbol();

    switch name {
      case "screen":
        parseScreen();
      case "layer":
        parseLayer();
      case "sprite":
        var s = parseSprite();
        cartridge.addSprite(s);
      case "tilemap":
        var t = parseTilemap();
        cartridge.addTilemap(t);
      case "text":
        var t = parseText();
        cartridge.addText(t);
      case "layout":
        var l = parseLayout();
        cartridge.addLayout(l);
      case "effect":
        var e = parseEffect();
        cartridge.addEffect(e);
      case _:
        skipToRParen();
    }

    consume(RParen, "Expected ')' after top-level node");
  }

  // ═══════════════════════════════════════════
  // Screen — the root surface
  // ═══════════════════════════════════════════

  function parseScreen():Void {
    var w = consumeInt();
    var h = consumeInt();

    cartridge.screen = {
      kind: Screen,
      width: w,
      height: h,
      palette: [],
    };
    cartridge.meta.resolution.width = w;
    cartridge.meta.resolution.height = h;

    // Parse screen-level children (palette, layers, etc.)
    while (peek() != RParen && peek() != Eof) {
      switch peek() {
        case Symbol("palette"):
          pos++;
          var palName = consumeSymbol();
          cartridge.screen.palette = ir.Token.Palettes.resolve(palName);
          cartridge.meta.palette = cartridge.screen.palette;

        case LParen:
          // Nested node inside screen
          consume(LParen, "Expected '('");
          var name = consumeSymbol();

          switch name {
            case "palette":
              var palName = consumeSymbol();
              cartridge.screen.palette = ir.Token.Palettes.resolve(palName);
              cartridge.meta.palette = cartridge.screen.palette;
              consume(RParen, "Expected ')' after palette");

            case "layer":
              parseLayer();

            case "sprite":
              var s = parseSprite();
              cartridge.addSprite(s);
              consume(RParen, "Expected ')'");

            case "tilemap":
              var t = parseTilemap();
              cartridge.addTilemap(t);
              consume(RParen, "Expected ')'");

            case "text":
              var t = parseText();
              cartridge.addText(t);
              consume(RParen, "Expected ')'");

            case "layout":
              var l = parseLayout();
              cartridge.addLayout(l);
              consume(RParen, "Expected ')'");

            case "constraints":
              parseConstraints();

            case _:
              skipToRParen();
              consume(RParen, "Expected ')'");
          }

        case _:
          pos++;
      }
    }
  }

  // ═══════════════════════════════════════════
  // Constraints — the register the creator sets
  // ═══════════════════════════════════════════

  function parseConstraints():Void {
    var manifest = ConstraintManifestFactory.defaultManifest();
    while (peek() != RParen && peek() != Eof) {
      switch peek() {
        case LParen:
          pos++;
          switch consumeSymbol() {
            case "palette":
              var palName = consumeSymbol();
              manifest.palette = ir.Token.Palettes.resolve(palName);
              manifest.paletteName = palName;
              cartridge.screen.palette = manifest.palette;
              cartridge.meta.palette = manifest.palette;
            case "type":
              manifest.typeScale = switch consumeSymbol() {
                case "compact": Compact;
                case "large": Large;
                case _: Standard;
              };
            case "spacing":
              manifest.spacingStep = ConstraintManifestFactory.resolveSpacingStep(consumeInt());
            case _:
              skipToRParen();
          }
          consume(RParen, "Expected ')' after constraint entry");
        case _:
          pos++;
      }
    }
    cartridge.constraints = manifest;
  }

  // ═══════════════════════════════════════════
  // Layer — a composited group
  // ═══════════════════════════════════════════

  function parseLayer():Void {
    var layerName = consumeSymbol();
    var savedLayer = currentLayer;
    currentLayer = layerName;

    var layer:LayerNode = {
      kind: Layer,
      name: layerName,
      visible: true,
      zIndex: 0, // Assigned by CartridgeBuilder.addLayer
    };
    cartridge.addLayer(layer);

    // Parse layer children
    while (peek() != RParen && peek() != Eof) {
      switch peek() {
        case LParen:
          consume(LParen, "Expected '(' inside layer");
          var name = consumeSymbol();

          switch name {
            case "sprite":
              var s = parseSprite();
              cartridge.addSprite(s);
              consume(RParen, "Expected ')'");

            case "tilemap":
              var t = parseTilemap();
              cartridge.addTilemap(t);
              consume(RParen, "Expected ')'");

            case "text":
              var t = parseText();
              cartridge.addText(t);
              consume(RParen, "Expected ')'");

            case "layout":
              var l = parseLayout();
              cartridge.addLayout(l);
              consume(RParen, "Expected ')'");

            case _:
              skipToRParen();
              consume(RParen, "Expected ')'");
          }

        case _:
          pos++;
      }
    }

    currentLayer = savedLayer;
  }

  // ═══════════════════════════════════════════
  // Sprite node
  // ═══════════════════════════════════════════

  function parseSprite():SpriteNode {
    var name = consumeSymbol();
    var x = 0;
    var y = 0;
    var w = 16;
    var h = 16;
    var sheet = "";
    var frame = 0;
    var flipX = false;
    var flipY = false;

    while (peek() != RParen && peek() != Eof) {
      switch peek() {
        case Symbol(":x"): pos++; x = consumeInt();
        case Symbol(":y"): pos++; y = consumeInt();
        case Symbol(":w"): pos++; w = consumeInt();
        case Symbol(":h"): pos++; h = consumeInt();
        case Symbol(":sheet"): pos++; sheet = consumeSymbol();
        case Symbol(":frame"): pos++; frame = consumeInt();
        case Symbol(":flip-x"): pos++; flipX = true;
        case Symbol(":flip-y"): pos++; flipY = true;
        case _: break;
      }
    }

    return {
      kind: Sprite,
      name: name,
      x: x,
      y: y,
      width: w,
      height: h,
      sheet: sheet,
      frame: frame,
      flipX: flipX,
      flipY: flipY,
    };
  }

  // ═══════════════════════════════════════════
  // Tilemap node
  // ═══════════════════════════════════════════

  function parseTilemap():TilemapNode {
    var name = consumeSymbol();
    var x = 0;
    var y = 0;
    var cols = 0;
    var rows = 0;
    var tileSize = 16;
    var tiles:Array<Int> = [];

    // First symbol after name might be cols if it's a number
    switch peek() {
      case Int(c):
        pos++;
        cols = c;
        rows = consumeInt();
      case Symbol(s):
        // Could be (tilemap "name" ...) with quoted name
        x = consumeInt();
        y = consumeInt();
        cols = consumeInt();
        rows = consumeInt();
      case _:
        pos++;
    }

    // Parse optional keyword args
    while (peek() != RParen && peek() != Eof) {
      switch peek() {
        case Symbol(":x"): pos++; x = consumeInt();
        case Symbol(":y"): pos++; y = consumeInt();
        case Symbol(":tile-size"): pos++; tileSize = consumeInt();
        case Symbol(":tiles"):
          pos++;
          // Parse tile data array: [0 1 2 3 ...]
          while (peek() != RParen && peek() != Eof) {
            switch peek() {
              case Int(t): pos++; tiles.push(t);
              case _: break;
            }
          }
        case _:
          pos++;
      }
    }

    return {
      kind: Tilemap,
      name: name,
      x: x,
      y: y,
      cols: cols,
      rows: rows,
      tileSize: tileSize,
      tiles: tiles,
    };
  }

  // ═══════════════════════════════════════════
  // Text node
  // ═══════════════════════════════════════════

  function parseText():TextNode {
    var content = consumeString();
    var x = 0;
    var y = 0;
    var size = ir.TypeToken.Body;
    var color = ir.ColorToken.Text;

    while (peek() != RParen && peek() != Eof) {
      switch peek() {
        case Symbol(":x"): pos++; x = consumeInt();
        case Symbol(":y"): pos++; y = consumeInt();
        case Symbol(":size"):
          pos++;
          var sizeName = consumeSymbol();
          size = ir.TypeToken.resolve(sizeName);
        case Symbol(":color"):
          pos++;
          var colorName = consumeSymbol();
          color = ir.ColorToken.resolve(colorName);
        case _:
          break;
      }
    }

    return {
      kind: Text,
      content: content,
      x: x,
      y: y,
      size: size,
      color: color,
    };
  }

  // ═══════════════════════════════════════════
  // Layout node — the gen UI practice surface
  // ═══════════════════════════════════════════

  function parseLayout():LayoutNode {
    // Handle both (layout row :gap 8 ...) and (layout :dir row :gap 8 ...)
    var dir = Row;
    var width = Fill;
    var height = Fit;
    var padding = 0;
    var gap = 0;
    var align = Start;
    var justify = Start;
    var children:Array<LayoutChild> = [];

    // Check if first token is a positional direction
    switch peek() {
      case Symbol("row"): pos++; dir = Row;
      case Symbol("column"): pos++; dir = Column;
      case Symbol("stack"): pos++; dir = Stack;
      case Symbol("grid"): pos++; dir = Grid;
      case _:
    }

    // Parse keyword args and children
    while (peek() != RParen && peek() != Eof) {
      switch peek() {
        case Symbol(":dir"): pos++; dir = parseLayoutDir();
        case Symbol(":width"): pos++; width = parseSize();
        case Symbol(":height"): pos++; height = parseSize();
        case Symbol(":padding"): pos++; padding = consumeInt();
        case Symbol(":gap"): pos++; gap = consumeInt();
        case Symbol(":align"): pos++; align = parseAlign();
        case Symbol(":justify"): pos++; justify = parseAlign();
        case LParen:
          // Parse child node
          var child = parseLayoutChild();
          switch child {
            case LLayout(l):
              children.push(LLayout(l));
            case LSprite(s):
              cartridge.addSprite(s);
              children.push(LSprite(s));
            case LText(t):
              cartridge.addText(t);
              children.push(LText(t));
            case LTilemap(t):
              cartridge.addTilemap(t);
              children.push(LTilemap(t));
          }
        case _:
          pos++;
      }
    }

    return {
      kind: Layout,
      dir: dir,
      width: width,
      height: height,
      padding: padding,
      gap: gap,
      align: align,
      justify: justify,
      children: children,
    };
  }

  function parseLayoutChild():LayoutChild {
    consume(LParen, "Expected '(' for layout child");
    var name = consumeSymbol();

    switch name {
      case "layout":
        var l = parseLayout();
        cartridge.addLayout(l);
        consume(RParen, "Expected ')' after nested layout");
        return LLayout(l);

      case "sprite":
        var s = parseSprite();
        consume(RParen, "Expected ')' after sprite");
        return LSprite(s);

      case "text":
        var t = parseText();
        consume(RParen, "Expected ')' after text");
        return LText(t);

      case "tilemap":
        var t = parseTilemap();
        consume(RParen, "Expected ')' after tilemap");
        return LTilemap(t);

      case _:
        skipToRParen();
        consume(RParen, "Expected ')'");
        return LLayout({
          kind: Layout, dir: Row, width: Fill, height: Fit,
          padding: 0, gap: 0, align: Start, justify: Start, children: [],
        });
    }
  }

  function parseLayoutDir():LayoutDir {
    var name = consumeSymbol();
    return switch name {
      case "row": Row;
      case "column": Column;
      case "stack": Stack;
      case "grid": Grid;
      case _: Row;
    }
  }

  function parseAlign():Align {
    var name = consumeSymbol();
    return switch name {
      case "start": Start;
      case "center": Center;
      case "end": End;
      case "stretch": Stretch;
      case "space-between": SpaceBetween;
      case _: Start;
    }
  }

  function parseSize():Size {
    switch peek() {
      case Int(px):
        pos++;
        return Fixed(px);
      case Symbol("fill"):
        pos++;
        return Fill;
      case Symbol("fit"):
        pos++;
        return Fit;
      case Symbol("fr"):
        pos++;
        var f = consumeInt();
        return Fr(f);
      case _:
        pos++;
        return Fill;
    }
  }

  // ═══════════════════════════════════════════
  // Effect node
  // ═══════════════════════════════════════════

  function parseEffect():EffectNode {
    var effectKind:EffectKind = Shader("", new Map());

    switch peek() {
      case Symbol("shader"):
        pos++;
        var shName = consumeSymbol();
        var params = new Map<String, Float>();
        while (peek() != RParen && peek() != Eof) {
          switch peek() {
            case Symbol(":intensity"): pos++; params.set("intensity", consumeFloat());
            case _: break;
          }
        }
        effectKind = Shader(shName, params);
      case Symbol("transition"):
        pos++;
        var trName = consumeSymbol();
        var duration = 200;
        var ease = Linear;
        while (peek() != RParen && peek() != Eof) {
          switch peek() {
            case Symbol(":duration"): pos++; duration = consumeInt();
            case Symbol(":ease"): pos++; ease = parseEase();
            case _: break;
          }
        }
        effectKind = Transition(trName, duration, ease);
      case Symbol("particle"):
        pos++;
        var count = 10;
        var speed = 1;
        var life = 60;
        while (peek() != RParen && peek() != Eof) {
          switch peek() {
            case Symbol(":count"): pos++; count = consumeInt();
            case Symbol(":speed"): pos++; speed = consumeInt();
            case Symbol(":life"): pos++; life = consumeInt();
            case _: break;
          }
        }
        effectKind = Particle(count, speed, life);
      case _:
        pos++;
    }

    return {
      kind: Effect,
      effect: effectKind,
    };
  }

  function parseEase():Ease {
    var name = consumeSymbol();
    return switch name {
      case "linear": Linear;
      case "ease-in": EaseIn;
      case "ease-out": EaseOut;
      case "ease-in-out": EaseInOut;
      case _: Linear;
    }
  }

  function consumeFloat():Float {
    return switch advance() {
      case Int(i): i;
      case Symbol(s): Std.parseFloat(s);
      case String(s): Std.parseFloat(s);
      case _: 0;
    }
  }

  // ═══════════════════════════════════════════
  // Token helpers
  // ═══════════════════════════════════════════

  function peek():Token return tokens[pos];
  function advance():Token return tokens[pos++];

  function consume(expected:Token, msg:String):Token {
    var t = advance();
    return t;
  }

  function consumeSymbol():String {
    return switch advance() {
      case Symbol(name): name;
      case Int(i): Std.string(i);
      case String(s): s;
      case _: "";
    }
  }

  function consumeInt():Int {
    return switch advance() {
      case Int(i): i;
      case Symbol(s): Std.parseInt(s);
      case String(s): Std.parseInt(s);
      case _: 0;
    }
  }

  function consumeString():String {
    return switch advance() {
      case String(s): s;
      case Symbol(s): s;
      case Int(i): Std.string(i);
      case _: "";
    }
  }

  function skipToRParen():Void {
    var depth = 0;
    while (peek() != Eof) {
      switch peek() {
        case LParen: depth++; pos++;
        case RParen:
          if (depth <= 0) return;
          depth--;
          pos++;
        case _:
          pos++;
      }
    }
  }
}
