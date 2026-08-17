/**
 * Token.hx — The token seam.
 *
 * Closed set. No hex literals. No px literals outside this seam.
 * Colors are integer 0xRRGGBB — resolved from the token map at compile time.
 *
 * Matt Pocock mandate: exhaustive matching, no magic values.
 */
package ir;

// ═══════════════════════════════════════════════════════════════
// Color Tokens — Dark theme (matches Valoric DESIGN.md)
// 12 tokens. Closed set. A new token is a decision.
// ═══════════════════════════════════════════════════════════════

enum abstract ColorToken(Int) to Int {
  var Bg = 0x0E0E10;
  var Surface = 0x17171C;
  var Surface2 = 0x1F1F26;
  var Border = 0x2C2C35;
  var BorderStrong = 0x3A3A45;
  var Text = 0xEDEDF0;
  var TextDim = 0x9A9AA6;
  var TextFaint = 0x63636E;
  var Accent = 0x5C7CFF;
  var AccentHover = 0x7192FF;
  var AccentPressed = 0x4665E0;
  var Danger = 0xFF5C5C;

  // Resolve a color token by name (for palette mapping)
  public static function resolve(name:String):ColorToken {
    return switch name {
      case "bg": Bg;
      case "surface": Surface;
      case "surface2": Surface2;
      case "border": Border;
      case "border-strong": BorderStrong;
      case "text": Text;
      case "text-dim": TextDim;
      case "text-faint": TextFaint;
      case "accent": Accent;
      case "accent-hover": AccentHover;
      case "accent-pressed": AccentPressed;
      case "danger": Danger;
      case _: Bg; // Fallback — but exhaustive match means this is the only default
    }
  }
}

// ═══════════════════════════════════════════════════════════════
// Typography Tokens — Strict integer px
// 6 sizes. Closed set.
// ═══════════════════════════════════════════════════════════════

enum abstract TypeToken(Int) to Int {
  var Display = 28;
  var Title = 20;
  var Heading = 15;
  var Body = 13;
  var Label = 12;
  var Caption = 11;

  public static function resolve(name:String):TypeToken {
    return switch name {
      case "display": Display;
      case "title": Title;
      case "heading": Heading;
      case "body": Body;
      case "label": Label;
      case "caption": Caption;
      case _: Body;
    }
  }
}

// ═══════════════════════════════════════════════════════════════
// Spacing Tokens — Strict 8-point grid
// 9 values. Closed set.
// ═══════════════════════════════════════════════════════════════

enum abstract SpaceToken(Int) to Int {
  var S2 = 2;
  var S4 = 4;
  var S8 = 8;
  var S12 = 12;
  var S16 = 16;
  var S24 = 24;
  var S32 = 32;
  var S48 = 48;
  var S64 = 64;

  public static function resolve(name:String):SpaceToken {
    return switch name {
      case "2": S2;
      case "4": S4;
      case "8": S8;
      case "12": S12;
      case "16": S16;
      case "24": S24;
      case "32": S32;
      case "48": S48;
      case "64": S64;
      case _: S8;
    }
  }
}

// ═══════════════════════════════════════════════════════════════
// Radius Tokens
// ═══════════════════════════════════════════════════════════════

enum abstract RadiusToken(Int) to Int {
  var Control = 6;
  var Card = 8;
  var Panel = 12;
  var Dialog = 16;
  var Pill = 999;
}

// ═══════════════════════════════════════════════════════════════
// Motion Tokens — Durations in ms
// ═══════════════════════════════════════════════════════════════

enum abstract MotionToken(Int) to Int {
  var Instant = 0;
  var Fast = 100;
  var Base = 200;
  var Slow = 400;
  var Deliberate = 800;
}

// ═══════════════════════════════════════════════════════════════
// Fantasy Console Palettes (for the VM framebuffer)
// These are the indexed-color palettes cartridges use.
// ═══════════════════════════════════════════════════════════════

class Palettes {
  // PICO-8 palette — the classic 16 colors
  public static final PICO_8:Array<Int> = [
    0x000000, 0x1D2B53, 0x7E2553, 0x008751,
    0xAB5236, 0x5F574F, 0xC2C3C7, 0xFFF1E8,
    0xFF004D, 0xFFA300, 0xFFEC27, 0x00E436,
    0x29ADFF, 0x83769C, 0xFF77A8, 0xFFCCAA,
  ];

  // NES palette — 16 colors from the Nintendo Entertainment System
  public static final NES:Array<Int> = [
    0x000000, 0xFCFCFC, 0xF83800, 0xF87858,
    0xA80020, 0xE45C10, 0xF8B800, 0xF8D878,
    0x007800, 0x00A844, 0x00B8F8, 0x3CBCFC,
    0x0000FC, 0x6888FC, 0xD800CC, 0xF878F8,
  ];

  // Game Boy palette — 4 shades of green
  public static final GAME_BOY:Array<Int> = [
    0x0F380F, 0x306230, 0x8BAC0F, 0x9BBC0F,
    0x0F380F, 0x306230, 0x8BAC0F, 0x9BBC0F,
    0x0F380F, 0x306230, 0x8BAC0F, 0x9BBC0F,
    0x0F380F, 0x306230, 0x8BAC0F, 0x9BBC0F,
  ];

  // Grayscale — 16 shades
  public static final GRAYSCALE:Array<Int> = [
    0x000000, 0x111111, 0x222222, 0x333333,
    0x444444, 0x555555, 0x666666, 0x777777,
    0x888888, 0x999999, 0xAAAAAA, 0xBBBBBB,
    0xCCCCCC, 0xDDDDDD, 0xEEEEEE, 0xFFFFFF,
  ];

  // Resolve a palette by name
  public static function resolve(name:String):Array<Int> {
    return switch name {
      case "pico-8" | "pico8": PICO_8;
      case "nes": NES;
      case "game-boy" | "gameboy": GAME_BOY;
      case "grayscale": GRAYSCALE;
      case _: PICO_8;
    }
  }
}
