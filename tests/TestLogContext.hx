/**
 * TestLogContext.hx — Structured context logging.
 *
 * Verifies the vi/ux logging contract: context is threaded immutably, levels
 * filter, the injected sink captures entries, and compact formatting stays
 * scannable (raw numbers/bools, strings quoted only when they contain spaces).
 */
package;

import haxe.ds.StringMap;
import log.LogContext;
import log.LogContext.LogLevel;
import log.LogContext.LogEntry;
import log.LogContext.Sink;

class TestLogContext {
  public static function main() {
    var passed = 0;
    var failed = 0;
    function check(cond:Bool, msg:String) {
      if (cond) passed++; else { failed++; trace("FAIL: " + msg); }
    }

    function cloneMap(m:StringMap<Dynamic>):StringMap<Dynamic> {
      var c = new StringMap<Dynamic>();
      for (k in m.keys()) c.set(k, m.get(k));
      return c;
    }

    // ═══════════════════════════════════════════
    // Sink capture
    // ═══════════════════════════════════════════
    var entries:Array<LogEntry> = [];
    var capture:Sink = function(e) entries.push({
      level: e.level, message: e.message, context: cloneMap(e.context)
    });

    var log = new LogContext(null, capture, TRACE);
    log.info("boot");
    check(entries.length == 1, "info emits one entry, got " + entries.length);
    check(entries[0].level == INFO, "entry level INFO");
    check(entries[0].message == "boot", "entry message preserved");

    // ═══════════════════════════════════════════
    // Context threading — immutable children
    // ═══════════════════════════════════════════
    var child = log.with_("stage", "parse").with_("attempt", 1);
    child.refuse("spacing off");
    check(entries.length == 2, "child emit counted");
    var ctx2 = entries[1].context;
    check(ctx2.get("stage") == "parse", "child carries stage");
    check(ctx2.get("attempt") == 1, "child carries attempt");
    check(entries[1].level == REFUSE, "refuse uses REFUSE level");

    // Parent is NOT mutated by child.
    var parentCtx = entries[0].context;
    check(!parentCtx.exists("stage"), "parent context immutable (no stage)");
    log.info("still clean");
    check(!entries[2].context.exists("stage"), "parent emits without child fields");

    // ═══════════════════════════════════════════
    // withMany multi-field child
    // ═══════════════════════════════════════════
    var multi = log.withMany([
      {key: "manifest", value: "game-boy"},
      {key: "step", value: 4},
    ]);
    multi.info("register set");
    var multiCtx = entries[3].context;
    check(multiCtx.get("manifest") == "game-boy", "withMany sets manifest");
    check(multiCtx.get("step") == 4, "withMany sets step");

    // ═══════════════════════════════════════════
    // Level filtering
    // ═══════════════════════════════════════════
    var entries2:Array<LogEntry> = [];
    var filtered = new LogContext(null, function(e) entries2.push({level: e.level, message: e.message, context: e.context}), WARN);
    filtered.trace("hidden");
    filtered.info("hidden too");
    filtered.warn("visible");
    check(entries2.length == 1, "levels below min filtered, got " + entries2.length + " entries");
    check(entries2[0].message == "visible", "only WARN+ passes filter");

    // level() returns a re-thresholded child.
    var verbose = filtered.level(TRACE);
    verbose.trace("now visible");
    check(entries2.length == 2, "level() child lowers threshold");

    // ═══════════════════════════════════════════
    // emitCtx — per-entry extra context
    // ═══════════════════════════════════════════
    var entries3:Array<LogEntry> = [];
    var l3 = new LogContext(null, function(e) entries3.push({level: e.level, message: e.message, context: e.context}), TRACE);
    var extra = new StringMap<Dynamic>();
    extra.set("rule", "spacing");
    extra.set("value", 7);
    l3.refuseCtx("layout gap off", extra);
    check(entries3[0].context.get("rule") == "spacing", "emitCtx adds rule");
    check(entries3[0].context.get("value") == 7, "emitCtx adds value");

    // ═══════════════════════════════════════════
    // Compact formatting — scannable
    // ═══════════════════════════════════════════
    var f = LogContext.formatContext(bindingCtx());
    check(f.indexOf("attempt=1") >= 0, "formatContext renders int raw: " + f);
    check(f.indexOf("manifest=game-boy") >= 0, "simple string unquoted: " + f);
    check(f.indexOf('label="hello world"') >= 0, "space string quoted: " + f);
    check(f.indexOf("ok=true") >= 0, "bool raw: " + f);

    // ═══════════════════════════════════════════
    // Domain scenario: refusal loop log is fully contextual
    // ═══════════════════════════════════════════
    var domainEntries:Array<LogEntry> = [];
    var pipeline = new LogContext(null, function(e) domainEntries.push({level: e.level, message: e.message, context: e.context}), TRACE);
    var genLog = pipeline.withMany([
      {key: "stage", value: "generate"},
      {key: "attempt", value: 1},
      {key: "manifest", value: "game-boy"},
      {key: "step", value: 4},
    ]);
    genLog.info("producer called");
    var refusalCtx = new StringMap<Dynamic>();
    refusalCtx.set("rule", "spacing");
    refusalCtx.set("value", 7);
    refusalCtx.set("field", "gap");
    genLog.refuseCtx("layout gap 7 not a sealed spacing token and multiple of step 4", refusalCtx);
    var refusal = domainEntries[1];
    check(refusal.level == REFUSE, "domain: refusal logged at REFUSE");
    check(refusal.context.get("stage") == "generate", "domain: carries stage");
    check(refusal.context.get("attempt") == 1, "domain: carries attempt");
    check(refusal.context.get("manifest") == "game-boy", "domain: carries manifest");
    check(refusal.context.get("rule") == "spacing", "domain: carries rule");
    check(refusal.context.get("value") == 7, "domain: carries offending value");

    trace('TestLogContext: $passed passed, $failed failed');
    if (failed > 0) throw "Tests failed";
  }

  static function bindingCtx():StringMap<Dynamic> {
    var m = new StringMap<Dynamic>();
    m.set("attempt", 1);
    m.set("manifest", "game-boy");
    m.set("label", "hello world");
    m.set("ok", true);
    return m;
  }
}
