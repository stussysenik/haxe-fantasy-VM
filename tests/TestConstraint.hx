/**
 * TestConstraint.hx — Constraint manifest + validator tests.
 */
package;

import ir.Ir;
import ir.ConstraintManifestFactory;
import ir.ConstraintManifest.TypeScale;
import compiler.Tokenizer;
import compiler.Parser;
import constraint.ConstraintValidator;

class TestConstraint {
  public static function main() {
    var passed = 0;
    var failed = 0;

    function check(cond:Bool, msg:String) {
      if (cond) passed++ else { failed++; trace("FAIL: " + msg); }
    }

    // ═══════════════════════════════════════════
    // Parse: constraints block
    // ═══════════════════════════════════════════

    var source = "
(screen 256 240
  (constraints (palette game-boy) (type large) (spacing 16))
  (layer ui
    (text \"SCORE\" :x 4 :y 4 :size heading :color 0x0F380F))
  (layout row :gap 16
    (sprite \"a\" :x 0 :y 0)))
";
    var cart = new Parser(new Tokenizer(source).tokenize()).parse();
    check(cart.constraints.paletteName == "game-boy", "manifest paletteName = " + cart.constraints.paletteName);
    check(cart.constraints.palette == ir.Token.Palettes.GAME_BOY, "manifest palette resolved");
    check(cart.constraints.typeScale == Large, "manifest typeScale = " + cart.constraints.typeScale);
    check(cart.constraints.spacingStep == 16, "manifest spacingStep = " + cart.constraints.spacingStep);
    check(cart.screen.palette == ir.Token.Palettes.GAME_BOY, "constraints palette also sets screen palette");

    // Default manifest when no block
    var plain = new Parser(new Tokenizer("(screen 256 240)").tokenize()).parse();
    var def = ConstraintManifestFactory.defaultManifest();
    check(plain.constraints.paletteName == def.paletteName, "default paletteName");
    check(plain.constraints.typeScale == Standard, "default typeScale");
    check(plain.constraints.spacingStep == 8, "default spacingStep");

    // Unknown palette falls back to pico-8; invalid spacing falls back to 8
    var bad = new Parser(new Tokenizer("(screen 256 240 (constraints (palette solarized) (spacing 7)))").tokenize()).parse();
    check(bad.constraints.palette == ir.Token.Palettes.PICO_8, "unknown palette falls back to pico-8");
    check(bad.constraints.spacingStep == 8, "invalid spacing falls back to 8");

    // ═══════════════════════════════════════════
    // Validator: compliant cartridge passes
    // ═══════════════════════════════════════════

    var good = "
(screen 256 240
  (constraints (palette game-boy) (type compact) (spacing 4))
  (layer ui
    (text \"A\" :x 0 :y 0 :size label :color text)
    (text \"B\" :x 0 :y 10 :size caption :color accent))
  (layout row :gap 8 :padding 12
    (sprite \"s\" :x 0 :y 0)))
";
    var goodCart = new Parser(new Tokenizer(good).tokenize()).parse();
    var refusals = ConstraintValidator.validate(goodCart, goodCart.constraints);
    check(refusals.length == 0, "compliant cartridge: 0 refusals, got " + refusals.length);

    // ═══════════════════════════════════════════
    // Validator: palette rule — register is creator-set
    // ═══════════════════════════════════════════

    // IR-constructed text: color 0xFF004D is a pico-8 member, not game-boy.
    var paletteCart = new Parser(new Tokenizer(
      "(screen 256 240 (constraints (palette game-boy)))").tokenize()).parse();
    paletteCart.texts.push({
      kind: Text, content: "RED", x: 0, y: 0, size: 12, color: 0xFF004D,
    });
    var paletteRefusals = ConstraintValidator.validate(paletteCart, paletteCart.constraints);
    check(paletteRefusals.length == 1, "palette violation: 1 refusal, got " + paletteRefusals.length);
    check(paletteRefusals[0].rule == "palette", "palette violation: rule named");
    check(paletteRefusals[0].detail.indexOf("0xFF004D") >= 0, "palette violation: detail names color");

    // Same cartridge under a pico-8 manifest is register-compliant.
    var picoManifest = ConstraintManifestFactory.defaultManifest();
    var picoRefusals = ConstraintValidator.validate(paletteCart, picoManifest);
    check(picoRefusals.length == 0, "same cartridge passes pico-8 register, got " + picoRefusals.length);

    // ═══════════════════════════════════════════
    // Validator: type-scale rule
    // ═══════════════════════════════════════════

    var offType = "
(screen 256 240
  (constraints (palette game-boy) (type compact) (spacing 4))
  (layer ui
    (text \"BIG\" :x 0 :y 0 :size title)))
";
    var typeCart = new Parser(new Tokenizer(offType).tokenize()).parse();
    var typeRefusals = ConstraintValidator.validate(typeCart, typeCart.constraints);
    check(typeRefusals.length == 1, "type-scale violation: 1 refusal, got " + typeRefusals.length);
    check(typeRefusals[0].rule == "type-scale", "type-scale violation: rule named");
    check(typeRefusals[0].detail.indexOf("20") >= 0, "type-scale violation: detail names size");

    // ═══════════════════════════════════════════
    // Validator: spacing rule
    // ═══════════════════════════════════════════

    var offSpacing = "
(screen 256 240
  (constraints (palette game-boy) (type compact) (spacing 4))
  (layout row :gap 7
    (sprite \"s\" :x 0 :y 0)))
";
    var spacingCart = new Parser(new Tokenizer(offSpacing).tokenize()).parse();
    var spacingRefusals = ConstraintValidator.validate(spacingCart, spacingCart.constraints);
    check(spacingRefusals.length == 1, "spacing violation: 1 refusal, got " + spacingRefusals.length);
    check(spacingRefusals[0].rule == "spacing", "spacing violation: rule named");
    check(spacingRefusals[0].detail.indexOf("7") >= 0, "spacing violation: detail names value");

    var offStep = "
(screen 256 240
  (constraints (palette game-boy) (type compact) (spacing 4))
  (layout row :gap 6
    (sprite \"s\" :x 0 :y 0)))
";
    var stepCart = new Parser(new Tokenizer(offStep).tokenize()).parse();
    var stepRefusals = ConstraintValidator.validate(stepCart, stepCart.constraints);
    check(stepRefusals.length == 1, "spacing step violation (6 not multiple of 4): 1 refusal, got " + stepRefusals.length);

    // ═══════════════════════════════════════════
    // Validator: all refusals reported
    // ═══════════════════════════════════════════

    var badCart = "
(screen 256 240
  (constraints (palette game-boy) (type compact) (spacing 4))
  (layer ui
    (text \"BIG\" :x 0 :y 0 :size title))
  (layout row :gap 7
    (sprite \"s\" :x 0 :y 0)))
";
    var allCart = new Parser(new Tokenizer(badCart).tokenize()).parse();
    var allRefusals = ConstraintValidator.validate(allCart, allCart.constraints);
    check(allRefusals.length == 2, "multi-violation: 2 refusals, got " + allRefusals.length);
    var rulesFound = [for (r in allRefusals) r.rule];
    check(rulesFound.indexOf("type-scale") >= 0 && rulesFound.indexOf("spacing") >= 0,
      "multi-violation: both rules named, got " + rulesFound.join(","));

    trace('TestConstraint: $passed passed, $failed failed');
    if (failed > 0) throw "Tests failed";
  }
}