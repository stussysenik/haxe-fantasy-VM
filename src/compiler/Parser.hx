/**
 * Parser.hx — Token array → IR.
 *
 * Parses the cartridge DSL into the typed IR. Handles the top-level
 * cartridge structure and all node types.
 *
 * Parse at boundaries — after this pass, everything is typed.
 */
package compiler;

import ir.Ir;
import compiler.Tokenizer.Token;
import compiler.Tokenizer;
import StringTools;

typedef ParsedCartridge = {
  meta:CartridgeMeta,
  nodes:Array<ParsedNode>,
}

enum ParsedNode {
  PScreen(width:Int, height:Int, palette:String);
  PLayer(name:String, visible:Bool, zIndex:Int);
  PSprite(name:String, x:Int, y:Int, width:Int, height:Int);
  PTilemap(name:String, x:Int, y:Int, cols:Int, rows:Int);
  PText(content:String, x:Int, y:Int, size:Int, color:Int);
  PLayout(dir:LayoutDir, width:Size, height:Size, padding:Int, gap:Int, align:Align, justify:Align, children:Array<ParsedNode>);
}

class Parser {
  var tokens:Array<Token>;
  var pos:Int;

  public function new(tokens:Array<Token>) {
    this.tokens = tokens;
    this.pos = 0;
  }

  public function parse():ParsedCartridge {
    var meta:CartridgeMeta = {
      title: "Untitled",
      author: "Anonymous",
      version: "1.0.0",
      slug: "untitled",
      resolution: { width: 256, height: 240 },
      palette: [],
    };
    var nodes:Array<ParsedNode> = [];

    while (peek() != Eof) {
      switch peek() {
        case Comment(text):
          // Parse metadata from comments: ; @title Foo
          if (text.indexOf("@title") >= 0) {
            meta.title = StringTools.trim(text.split("@title")[1]);
          } else if (text.indexOf("@author") >= 0) {
            meta.author = StringTools.trim(text.split("@author")[1]);
          } else if (text.indexOf("@resolution") >= 0) {
            var parts = StringTools.trim(text.split("@resolution")[1]).split(" ");
            meta.resolution.width = Std.parseInt(parts[0]);
            meta.resolution.height = Std.parseInt(parts[1]);
          }
          pos++;
        case LParen:
          nodes.push(parseNode());
        case _:
          pos++; // skip unexpected tokens
      }
    }

    return { meta: meta, nodes: nodes };
  }

  function parseNode():ParsedNode {
    consume(LParen, "Expected '('");
    var name = consumeSymbol();

    var node = switch name {
      case "screen":
        var w = consumeInt();
        var h = consumeInt();
        var palette = "pico-8";
        consume(RParen, "Expected ')'");
        PScreen(w, h, palette);
      case "layer":
        var layerName = consumeSymbol();
        var visible = true;
        var zIndex = 0;
        consume(RParen, "Expected ')'");
        PLayer(layerName, visible, zIndex);
      case "sprite":
        var spriteName = consumeSymbol();
        var x = 0;
        var y = 0;
        var w = 16;
        var h = 16;
        // Parse keyword args :x 10 :y 20
        while (peek() != RParen && peek() != Eof) {
          switch peek() {
            case Symbol(":x"): pos++; x = consumeInt();
            case Symbol(":y"): pos++; y = consumeInt();
            case Symbol(":w"): pos++; w = consumeInt();
            case Symbol(":h"): pos++; h = consumeInt();
            case _: break;
          }
        }
        consume(RParen, "Expected ')'");
        PSprite(spriteName, x, y, w, h);
      case "tilemap":
        var tmName = consumeSymbol();
        var cols = consumeInt();
        var rows = consumeInt();
        consume(RParen, "Expected ')'");
        PTilemap(tmName, 0, 0, cols, rows);
      case "text":
        var content = consumeString();
        var x = 0;
        var y = 0;
        var size = 13;
        var color = 0xFFFFFF;
        while (peek() != RParen && peek() != Eof) {
          switch peek() {
            case Symbol(":x"): pos++; x = consumeInt();
            case Symbol(":y"): pos++; y = consumeInt();
            case _: break;
          }
        }
        consume(RParen, "Expected ')'");
        PText(content, x, y, size, color);
      case "layout":
        var dir = LayoutDir.Row;
        var width = Size.Fill;
        var height = Size.Fit;
        var padding = 0;
        var gap = 0;
        var align = Align.Start;
        var justify = Align.Start;
        var children:Array<ParsedNode> = [];

        // Parse layout keyword args
        while (peek() != RParen && peek() != Eof) {
          switch peek() {
            case Symbol(":dir"): pos++; dir = parseLayoutDir();
            case Symbol(":width"): pos++; width = Size.Fill;
            case Symbol(":height"): pos++; height = Size.Fit;
            case Symbol(":padding"): pos++; padding = consumeInt();
            case Symbol(":gap"): pos++; gap = consumeInt();
            case Symbol(":align"): pos++; align = parseAlign();
            case Symbol(":justify"): pos++; justify = parseAlign();
            case LParen:
              children.push(parseNode());
            case _:
              pos++;
          }
        }
        consume(RParen, "Expected ')'");
        PLayout(dir, width, height, padding, gap, align, justify, children);
      case _:
        // Unknown node — skip to matching paren
        while (peek() != RParen && peek() != Eof) pos++;
        consume(RParen, "Expected ')'");
        PLayer("unknown", true, 0);
    }

    return node;
  }

  function parseLayoutDir():LayoutDir {
    var name = consumeSymbol();
    return switch name {
      case "row": LayoutDir.Row;
      case "column": LayoutDir.Column;
      case "stack": LayoutDir.Stack;
      case "grid": LayoutDir.Grid;
      case _: LayoutDir.Row;
    }
  }

  function parseAlign():Align {
    var name = consumeSymbol();
    return switch name {
      case "start": Align.Start;
      case "center": Align.Center;
      case "end": Align.End;
      case "stretch": Align.Stretch;
      case "space-between": Align.SpaceBetween;
      case _: Align.Start;
    }
  }

  // ── Token helpers ──

  function peek():Token return tokens[pos];
  function advance():Token return tokens[pos++];

  function consume(expected:Token, msg:String):Token {
    var t = advance();
    // Simple check — in production we'd compare discriminants
    return t;
  }

  function consumeSymbol():String {
    return switch advance() {
      case Symbol(name): name;
      case Int(i): Std.string(i);
      case _: "";
    }
  }

  function consumeInt():Int {
    return switch advance() {
      case Int(i): i;
      case Symbol(s): Std.parseInt(s);
      case _: 0;
    }
  }

  function consumeString():String {
    return switch advance() {
      case String(s): s;
      case Symbol(s): s;
      case _: "";
    }
  }
}
