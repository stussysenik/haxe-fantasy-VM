/**
 * TestGeneratorRefusal.hx — The refusal loop, under test.
 *
 * Drives `CartridgeGenerator.generate` with a scripted producer (records every
 * prompt it receives and returns canned DSL by call index) so the loop's
 * mechanics are fully observable: call count, feedback verbatim, regeneration
 * healing, budget exhaustion, manifest-identity, and missing-block injection.
 */
package;

import ir.Ir;
import ir.ConstraintManifest;
import ir.ConstraintManifestFactory;
import ir.ConstraintManifest.TypeScale;
import generator.CartridgeGenerator;
import generator.CartridgeGenerator.GenerationResult;
import generator.CartridgeGenerator.GenerationRequest;

class TestGeneratorRefusal {
  public static function main() {
    var passed = 0;
    var failed = 0;

    function check(cond:Bool, msg:String) {
      if (cond) passed++; else { failed++; trace("FAIL: " + msg); }
    }

    // A producer that returns canned DSL by call index and records prompts.
    function makeProducer(responses:Array<String>):Dynamic {
      var callCount = 0;
      var prompts:Array<String> = [];
      var produce = function(prompt:String):String {
        prompts.push(prompt);
        var idx = callCount;
        callCount++;
        return responses[idx < responses.length ? idx : responses.length - 1];
      };
      return { produce: produce, getCount: function() return callCount, getPrompts: function() return prompts };
    }

    // Shared manifests
    var pico = ConstraintManifestFactory.defaultManifest();            // pico-8 / standard / 8
    var gbCompact = { paletteName: "game-boy", palette: ir.Token.Palettes.GAME_BOY, typeScale: Compact, spacingStep: 4 };

    // ═══════════════════════════════════════════
    // 1. Compliant pass — producer called exactly once
    // ═══════════════════════════════════════════
    var compliantDSL = "
(screen 256 240
  (constraints (palette game-boy) (type compact) (spacing 4))
  (layer ui
    (text \"SCORE\" :x 4 :y 4 :size label :color text)))
";
    var p1 = makeProducer([compliantDSL]);
    var r1 = CartridgeGenerator.generate({ prompt: "make a score screen", manifest: gbCompact }, p1.produce);
    switch r1 {
      case Generated(cart, repaired):
        check(repaired == false, "compliant: not repaired on clean pass, got " + repaired);
      case Refused(_, _):
        check(false, "compliant: should pass, got Refused");
    }
    check(p1.getCount() == 1, "compliant: producer called once, got " + p1.getCount());

    // ═══════════════════════════════════════════
    // 2. Per-rule refusal — type-scale + spacing (expressible in DSL)
    // ═══════════════════════════════════════════
    var badDSL = "
(screen 256 240
  (constraints (palette game-boy) (type compact) (spacing 4))
  (layer ui
    (text \"BIG\" :x 0 :y 0 :size title))
  (layout row :gap 7
    (sprite \"s\" :x 0 :y 0)))
";
    var p2 = makeProducer([badDSL]);
    var r2 = CartridgeGenerator.generate({ prompt: "make it pop", manifest: gbCompact }, p2.produce);
    switch r2 {
      case Refused(refusals, attempts):
        check(attempts == 2, "per-rule: attempts == 2, got " + attempts);
        var rules = [for (r in refusals) r.rule];
        check(rules.indexOf("type-scale") >= 0, "per-rule: type-scale refused, got " + rules);
        check(rules.indexOf("spacing") >= 0, "per-rule: spacing refused, got " + rules);
      case Generated(_, _):
        check(false, "per-rule: should be Refused, got Generated");
    }

    // ═══════════════════════════════════════════
    // 3. Refusal feedback fed back verbatim
    // ═══════════════════════════════════════════
    var prompts3 = makeProducer([badDSL]).getPrompts();
    // Not used directly; re-run to capture the second prompt:
    var p3 = makeProducer([badDSL]);
    CartridgeGenerator.generate({ prompt: "make it pop", manifest: gbCompact }, p3.produce);
    var secondPrompt = p3.getPrompts()[1];
    check(secondPrompt.indexOf("type-scale:") >= 0, "feedback: second prompt carries 'type-scale:' line");
    check(secondPrompt.indexOf("spacing:") >= 0, "feedback: second prompt carries 'spacing:' line");
    check(secondPrompt.indexOf("make it pop") >= 0, "feedback: original prompt preserved on retry");

    // ═══════════════════════════════════════════
    // 4. Regeneration heals — repaired = true, producer called twice
    // ═══════════════════════════════════════════
    var p4 = makeProducer([badDSL, compliantDSL]);
    var r4 = CartridgeGenerator.generate({ prompt: "make it pop", manifest: gbCompact }, p4.produce);
    switch r4 {
      case Generated(cart, repaired):
        check(repaired == true, "heal: repaired == true after regeneration");
      case Refused(_, _):
        check(false, "heal: second attempt should pass, got Refused");
    }
    check(p4.getCount() == 2, "heal: producer called twice, got " + p4.getCount());

    // ═══════════════════════════════════════════
    // 5. Budget exhausted — producer called exactly twice, Refused(attempts=2)
    // ═══════════════════════════════════════════
    var p5 = makeProducer([badDSL, badDSL]);
    var r5 = CartridgeGenerator.generate({ prompt: "make it pop", manifest: gbCompact }, p5.produce);
    switch r5 {
      case Refused(_, attempts):
        check(attempts == 2, "budget: attempts == 2, got " + attempts);
      case Generated(_, _):
        check(false, "budget: should remain Refused");
    }
    check(p5.getCount() == 2, "budget: producer called exactly twice, got " + p5.getCount());

    // ═══════════════════════════════════════════
    // 6. Manifest-smuggle refused — model declares a different register
    // ═══════════════════════════════════════════
    var smugDSL = "
(screen 256 240
  (constraints (palette pico-8) (type standard) (spacing 8))
  (layer ui
    (text \"HI\" :x 0 :y 0 :size body :color text)))
";
    var p6 = makeProducer([smugDSL]);
    var r6 = CartridgeGenerator.generate({ prompt: "make a game", manifest: gbCompact }, p6.produce);
    switch r6 {
      case Refused(refusals, _):
        var rules6 = [for (r in refusals) r.rule];
        check(rules6.indexOf("manifest") >= 0, "smuggle: manifest rule refused, got " + rules6);
      case Generated(_, _):
        check(false, "smuggle: should refuse manifest mismatch");
    }

    // ═══════════════════════════════════════════
    // 7. Missing-block injection — DSL without constraints validated under request register
    // ═══════════════════════════════════════════
    // No (constraints ...) block; uses a game-boy-only color (0x306230) so it
    // passes under game-boy but would FAIL under the pico-8 default.
    var noBlockDSL = "
(screen 256 240
  (layer ui
    (text \"HI\" :x 0 :y 0 :size label))
  (layout row :gap 8
    (sprite \"s\" :x 0 :y 0)))
";
    // Under game-boy/compact/step-8: label(12) in compact ✓, gap 8 sealed+%8 ✓ → Generated
    var gbCompact8 = { paletteName: "game-boy", palette: ir.Token.Palettes.GAME_BOY, typeScale: Compact, spacingStep: 8 };
    var p7 = makeProducer([noBlockDSL]);
    var r7 = CartridgeGenerator.generate({ prompt: "make a game", manifest: gbCompact8 }, p7.produce);
    switch r7 {
      case Generated(_, _):
        check(true, "injection: no-block DSL validated under injected register");
      case Refused(refusals, _):
        check(false, "injection: should pass under game-boy, got " + [for (r in refusals) r.rule]);
    }

    // And the same no-block DSL under the pico-8 default manifest with a
    // spacing that only fails under step 8: gap 12 is sealed and %8≠0 → spacing refusal.
    var noBlockBad = "
(screen 256 240
  (layer ui
    (text \"HI\" :x 0 :y 0 :size label))
  (layout row :gap 12
    (sprite \"s\" :x 0 :y 0)))
";
    var p7b = makeProducer([noBlockBad]);
    var r7b = CartridgeGenerator.generate({ prompt: "make a game", manifest: pico }, p7b.produce);
    switch r7b {
      case Refused(refusals, _):
        var rules7b = [for (r in refusals) r.rule];
        check(rules7b.indexOf("spacing") >= 0, "injection: gap 12 refused under step-8 default, got " + rules7b);
      case Generated(_, _):
        check(false, "injection: gap 12 should fail under step-8 default");
    }

    // ═══════════════════════════════════════════
    // 8. manifestToDsl round-trips into a parseable block
    // ═══════════════════════════════════════════
    var dslBlock = CartridgeGenerator.manifestToDsl(gbCompact);
    check(dslBlock.indexOf("(constraints (palette game-boy)") == 0, "manifestToDsl: emits constraints block, got " + dslBlock);
    check(dslBlock.indexOf("(type compact)") > 0, "manifestToDsl: emits type");
    check(dslBlock.indexOf("(spacing 4)") > 0, "manifestToDsl: emits spacing");

    trace('TestGeneratorRefusal: $passed passed, $failed failed');
    if (failed > 0) throw "Tests failed";
  }
}
