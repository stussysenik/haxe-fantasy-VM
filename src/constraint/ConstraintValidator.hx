/**
 * ConstraintValidator.hx — The named-rule refusal gate.
 *
 * Given a cartridge and a manifest, returns every refusal as { rule, detail }.
 * Zero refusals means the cartridge is register-compliant.
 *
 * Rules:
 *   palette    — text color must be a member of the manifest palette
 *   type-scale — text size must be in the manifest type scale
 *   spacing    — layout padding/gap must be a sealed spacing token AND
 *                a multiple of the manifest spacing step
 */
package constraint;

import ir.Ir;
import ir.ConstraintManifest;
import ir.ConstraintManifest.TypeScale;
import ir.ConstraintManifestFactory;
import ir.Token;
import StringTools;

typedef ConstraintRefusal = {
  rule:String,
  detail:String,
}

class ConstraintValidator {
  public static function validate(cart:Cartridge, manifest:ConstraintManifest):Array<ConstraintRefusal> {
    var refusals:Array<ConstraintRefusal> = [];
    var legalSizes = ConstraintManifestFactory.legalSizes(manifest.typeScale);
    var scaleName = switch manifest.typeScale {
      case Compact: "compact";
      case Standard: "standard";
      case Large: "large";
    }

    for (t in cart.texts) {
      if (!isSealedColorToken(t.color) && !manifest.palette.contains(t.color)) {
        refusals.push({
          rule: "palette",
          detail: 'text "${t.content}" color 0x' + StringTools.hex(t.color, 6)
            + ' is neither a sealed color token nor in manifest palette "${manifest.paletteName}"',
        });
      }
      if (!legalSizes.contains(t.size)) {
        refusals.push({
          rule: "type-scale",
          detail: 'text "${t.content}" size ${t.size} not in type scale "$scaleName"',
        });
      }
    }

    for (l in cart.layouts) {
      checkSpacing(refusals, "padding", l.padding, manifest.spacingStep);
      checkSpacing(refusals, "gap", l.gap, manifest.spacingStep);
    }

    return refusals;
  }

  static function checkSpacing(refusals:Array<ConstraintRefusal>, field:String, value:Int, step:Int):Void {
    if (value == 0) return;
    if (!isSealedSpacing(value) || value % step != 0) {
      refusals.push({
        rule: "spacing",
        detail: 'layout $field $value not a sealed spacing token and multiple of step $step',
      });
    }
  }

  static function isSealedSpacing(n:Int):Bool {
    return switch n {
      case 2 | 4 | 8 | 12 | 16 | 24 | 32 | 48 | 64: true;
      case _: false;
    }
  }

  static function isSealedColorToken(c:Int):Bool {
    return c == ir.ColorToken.Bg
      || c == ir.ColorToken.Surface
      || c == ir.ColorToken.Surface2
      || c == ir.ColorToken.Border
      || c == ir.ColorToken.BorderStrong
      || c == ir.ColorToken.Text
      || c == ir.ColorToken.TextDim
      || c == ir.ColorToken.TextFaint
      || c == ir.ColorToken.Accent
      || c == ir.ColorToken.AccentHover
      || c == ir.ColorToken.AccentPressed
      || c == ir.ColorToken.Danger;
  }
}