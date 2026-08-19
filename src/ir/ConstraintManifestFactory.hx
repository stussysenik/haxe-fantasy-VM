/**
 * ConstraintManifestFactory.hx — Manifest defaults and sealed resolutions.
 *
 * Refuse-proof by construction: unknown names fall back to sealed defaults.
 */
package ir;

import ir.ConstraintManifest;
import ir.ConstraintManifest.TypeScale;
import ir.ConstraintManifest.TypeScale;
import ir.Token;

class ConstraintManifestFactory {
  public static function defaultManifest():ConstraintManifest {
    return {
      paletteName: "pico-8",
      palette: Token.Palettes.PICO_8,
      typeScale: Standard,
      spacingStep: Token.SpaceToken.S8,
    };
  }

  public static function legalSizes(scale:TypeScale):Array<Int> {
    return switch scale {
      case Compact: [Token.TypeToken.Caption, Token.TypeToken.Label];
      case Standard: [
        Token.TypeToken.Caption, Token.TypeToken.Label,
        Token.TypeToken.Body, Token.TypeToken.Heading,
        Token.TypeToken.Title, Token.TypeToken.Display,
      ];
      case Large: [Token.TypeToken.Heading, Token.TypeToken.Title, Token.TypeToken.Display];
    }
  }

  public static function resolveSpacingStep(n:Int):Int {
    return switch n {
      case 2 | 4 | 8 | 12 | 16 | 24 | 32 | 48 | 64: n;
      case _: Token.SpaceToken.S8;
    }
  }
}