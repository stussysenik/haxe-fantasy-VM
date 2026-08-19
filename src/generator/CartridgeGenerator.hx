/**
 * CartridgeGenerator.hx — The pure refusal loop.
 *
 * Given a prompt + a creator-set register (manifest) and an injected DSL
 * producer, returns either a register-compliant cartridge (possibly repaired
 * through one regeneration) or a refusal naming every broken rule.
 *
 * The producer is the only effect in this module — it is an injected
 * `String->String` (prompt -> DSL). The loop itself has no network, no DOM,
 * no filesystem. That is what makes it unit-testable and what keeps the
 * budget honest: the producer is called exactly once on a clean success and
 * exactly twice when the budget is spent.
 *
 * Flow:
 *   prompt ──► dslProducer ──► DSL
 *                                  │
 *                    missing (constraints ...) block?
 *                    └─ yes ──► inject request block
 *                                  │
 *                            parse ──► Cartridge
 *                                  │
 *                    manifest-identity rule: declared == request?
 *                                  │
 *                  ConstraintValidator.validate(cart, request.manifest)
 *                                  │
 *                         0 refusals ──► Generated
 *                         > 0, budget left ──► append feedback, regenerate
 *                         > 0, budget spent ──► Refused
 */
package generator;

import ir.Ir;
import ir.ConstraintManifest;
import ir.ConstraintManifestFactory;
import constraint.ConstraintValidator;
import compiler.Parser;
import compiler.Tokenizer;
import log.LogContext;
import haxe.ds.StringMap;

typedef GenerationRequest = {
  prompt:String,
  manifest:ConstraintManifest,
}

enum GenerationResult {
  /** Register-compliant. `repaired` is true when a regeneration healed it. */
  Generated(cart:Cartridge, repaired:Bool);
  /** Budget exhausted. `refusals` name every broken rule; `attempts` is 2. */
  Refused(refusals:Array<ConstraintRefusal>, attempts:Int);
}

class CartridgeGenerator {
  /** Budget: 2 total attempts = 1 regeneration. */
  static inline var MAX_ATTEMPTS = 2;

  /**
   * The refusal loop. Pure except for the injected `dslProducer`.
   *
   * `log` is optional. When provided it carries the full pipeline context
   * (manifest, attempt, rule, offending value) so one log line tells the
   * operator exactly what happened — the vi/ux contract for traceability.
   */
  public static function generate(request:GenerationRequest, dslProducer:String->String, ?log:LogContext):GenerationResult {
    var attempts = 0;
    var prompt = request.prompt;
    var repaired = false;

    // Thread manifest context into every entry for this generation run.
    var log_ = log != null ? log.withMany([
      {key: "manifest", value: request.manifest.paletteName},
      {key: "scale", value: Std.string(request.manifest.typeScale)},
      {key: "step", value: request.manifest.spacingStep},
    ]) : null;

    while (attempts < MAX_ATTEMPTS) {
      attempts++;
      var attemptLog = log_ != null ? log_.with_("attempt", attempts) : null;
      attemptLog != null ? attemptLog.info('producer called') : null;

      var dsl = dslProducer(prompt);

      // A DSL that omits the register gets the request block injected so it
      // is validated against the creator-set manifest, not the default.
      var toParse = hasConstraintsBlock(dsl) ? dsl : injectConstraints(dsl, manifestToDsl(request.manifest));
      if (!hasConstraintsBlock(dsl) && attemptLog != null) {
        attemptLog.info('injected missing constraints block');
      }

      var cart = new Parser(new Tokenizer(toParse).tokenize()).parse();

      var refusals:Array<ConstraintRefusal> = [];

      // Manifest-identity rule: the model may not loosen or swap the register.
      if (hasConstraintsBlock(dsl) && !manifestsEqual(cart.constraints, request.manifest)) {
        refusals.push({
          rule: "manifest",
          detail: 'cartridge declares constraints "${cart.constraints.paletteName}" '
            + '/${cart.constraints.typeScale}/${cart.constraints.spacingStep} '
            + 'but request manifest is "${request.manifest.paletteName}" '
            + '/${request.manifest.typeScale}/${request.manifest.spacingStep}'
        });
      }

      // Validate the cartridge against the creator-set register.
      refusals = refusals.concat(ConstraintValidator.validate(cart, request.manifest));

      if (refusals.length == 0) {
        attemptLog != null ? attemptLog.info('register-compliant') : null;
        return Generated(cart, repaired);
      }

      // Log each refusal with its offending value as context.
      for (r in refusals) {
        if (attemptLog != null) {
          var extra = new StringMap<Dynamic>();
          extra.set("rule", r.rule);
          extractRefusalValue(r.detail, extra);
          attemptLog.refuseCtx(r.detail, extra);
        }
      }

      if (attempts >= MAX_ATTEMPTS) {
        attemptLog != null ? attemptLog.refuse('budget exhausted, refusing cartridge') : null;
        return Refused(refusals, attempts);
      }

      // One regeneration attempt: feed the named refusals back verbatim.
      prompt = prompt + "\n" + refusalsToFeedback(refusals);
      attemptLog != null ? attemptLog.warn('regeneration attempt with named refusals') : null;
      repaired = true;
    }

    return Refused([], attempts);
  }

  /** Pull any integer mentioned in a refusal detail into a `value` field. */
  static function extractRefusalValue(detail:String, extra:StringMap<Dynamic>):Void {
    var re = ~/([0-9]+)/;
    if (re.match(detail)) {
      extra.set("value", Std.parseInt(re.matched(0)));
    }
  }

  /**
   * Serialize a manifest as the `(constraints ...)` block used in prompt
   * context and for missing-block injection.
   */
  public static function manifestToDsl(m:ConstraintManifest):String {
    var scaleName = switch m.typeScale {
      case Compact: "compact";
      case Standard: "standard";
      case Large: "large";
    };
    return '(constraints (palette ${m.paletteName}) (type ${scaleName}) (spacing ${m.spacingStep}))';
  }

  // ═══════════════════════════════════════════
  // String-level helpers (no IR needed)
  // ═══════════════════════════════════════════

  static function hasConstraintsBlock(dsl:String):Bool {
    return dsl.indexOf("(constraints") >= 0;
  }

  /**
   * Insert a `(constraints ...)` block as a child of the `(screen ...)`.
   * No-op (returns the input) if no screen form is found.
   */
  static function injectConstraints(dsl:String, block:String):String {
    var r = ~/\(screen(\s+)(\d+)(\s+)(\d+)/;
    if (r.match(dsl)) {
      return r.replace(dsl, '(screen$1$2$3$4\n  ' + block);
    }
    return dsl;
  }

  static function refusalsToFeedback(refusals:Array<ConstraintRefusal>):String {
    var lines = [for (r in refusals) r.rule + ": " + r.detail];
    return lines.join("\n");
  }

  static function manifestsEqual(a:ConstraintManifest, b:ConstraintManifest):Bool {
    if (a.paletteName != b.paletteName) return false;
    if (a.typeScale != b.typeScale) return false;
    if (a.spacingStep != b.spacingStep) return false;
    if (a.palette.length != b.palette.length) return false;
    for (i in 0...a.palette.length) {
      if (a.palette[i] != b.palette[i]) return false;
    }
    return true;
  }
}
