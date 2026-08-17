/**
 * Tokenizer.hx — Cartridge DSL source → token array.
 *
 * A minimal Lisp tokenizer. Handles symbols, strings, integers, booleans,
 * and the special tokens `(`, `)`.
 *
 * Parse at boundaries — this is the only place raw strings become structured.
 */
package compiler;

enum Token {
  LParen;                      // (
  RParen;                      // )
  Symbol(name:String);         // identifier
  String(s:String);            // "string"
  Int(i:Int);                  // 42
  Bool(b:Bool);                // true, false
  Comment(text:String);        // ; comment
  Eof;                         // End of file
}

class Tokenizer {
  var source:String;
  var pos:Int;
  var tokens:Array<Token>;

  public function new(source:String) {
    this.source = source;
    this.pos = 0;
    this.tokens = [];
  }

  public function tokenize():Array<Token> {
    while (pos < source.length) {
      skipWhitespace();
      if (pos >= source.length) break;

      var c = source.charAt(pos);

      switch c {
        case '(':
          tokens.push(LParen);
          pos++;
        case ')':
          tokens.push(RParen);
          pos++;
        case ';':
          readComment();
        case '"':
          readString();
        case '-' | '0' | '1' | '2' | '3' | '4' | '5' | '6' | '7' | '8' | '9':
          readNumber();
        case _:
          readSymbol();
      }
    }
    tokens.push(Eof);
    return tokens;
  }

  function skipWhitespace() {
    while (pos < source.length) {
      var c = source.charAt(pos);
      if (c == ' ' || c == '\t' || c == '\n' || c == '\r') pos++;
      else break;
    }
  }

  function readComment() {
    var start = pos;
    while (pos < source.length && source.charAt(pos) != '\n') pos++;
    tokens.push(Comment(source.substring(start, pos)));
  }

  function readString() {
    pos++; // skip opening "
    var start = pos;
    while (pos < source.length && source.charAt(pos) != '"') {
      if (source.charAt(pos) == '\\') pos++; // skip escape
      pos++;
    }
    var s = source.substring(start, pos);
    pos++; // skip closing "
    tokens.push(String(s));
  }

  function readNumber() {
    var start = pos;
    if (source.charAt(pos) == '-') {
      pos++;
    }
    while (pos < source.length && isDigit(source.charAt(pos))) pos++;
    var numStr = source.substring(start, pos);
    tokens.push(Int(Std.parseInt(numStr)));
  }

  function readSymbol() {
    var start = pos;
    while (pos < source.length && !isWhitespace(source.charAt(pos)) && source.charAt(pos) != '(' && source.charAt(pos) != ')') {
      pos++;
    }
    var name = source.substring(start, pos);
    // Check for booleans
    tokens.push(switch name {
      case "true": Bool(true);
      case "false": Bool(false);
      case _: Symbol(name);
    });
  }

  function isDigit(c:String):Bool {
    var code = c.charCodeAt(0);
    return code >= 48 && code <= 57;
  }

  function isWhitespace(c:String):Bool {
    return c == ' ' || c == '\t' || c == '\n' || c == '\r';
  }
}
