/**
 * LogContext.hx — Structured logging with first-class context.
 *
 * vi/ux standard: every entry carries the *full* situation (stage, manifest,
 * rule, attempt, duration) so an operator can read one line and know exactly
 * what happened and why — no hunting across separate prints. Output is aligned
 * and scannable like a well-made TUI table.
 *
 * Context is immutable and threaded: `with(key, value)` returns a child that
 * inherits parent context. The pipeline never mutates a shared log; each stage
 * narrows its own view. That makes logs debuggable across async boundaries and
 * keeps the VM/host boundary clean (the VM logs; the host renders).
 *
 * Sink is injected. Default sink writes to trace(); browser builds expose
 * `window.haxeLog`; tests inject a capturing sink. The logger never touches
 * the DOM directly — that's what keeps it testable and keeps the VM pure.
 */
package log;

import haxe.ds.StringMap;

enum abstract LogLevel(Int) to Int {
  var TRACE = 0;
  var INFO = 1;
  var WARN = 2;
  var REFUSE = 3;   // domain level: a named-rule refusal (not an error)
  var FAIL = 4;     // pipeline-halting failure
}

typedef LogEntry = {
  level:LogLevel,
  message:String,
  context:StringMap<Dynamic>,
}

typedef Sink = LogEntry -> Void;

class LogContext {
  var fields:StringMap<Dynamic>;
  var sink:Sink;
  var minLevel:LogLevel;

  public function new(?fields:StringMap<Dynamic>, ?sink:Sink, ?minLevel:LogLevel) {
    this.fields = fields != null ? fields : new StringMap<Dynamic>();
    this.sink = sink != null ? sink : defaultSink();
    this.minLevel = minLevel != null ? minLevel : TRACE;
  }

  // ═══════════════════════════════════════════
  // Context threading — immutable children
  // ═══════════════════════════════════════════

  /** Return a child carrying `key => value` in addition to all parent fields. */
  public function with_(key:String, value:Dynamic):LogContext {
    var childFields = cloneFields();
    childFields.set(key, value);
    return new LogContext(childFields, sink, minLevel);
  }

  /** Child with several fields at once. */
  public function withMany(pairs:Array<{key:String, value:Dynamic}>):LogContext {
    var childFields = cloneFields();
    for (p in pairs) childFields.set(p.key, p.value);
    return new LogContext(childFields, sink, minLevel);
  }

  public function level(minLevel:LogLevel):LogContext {
    return new LogContext(cloneFields(), sink, minLevel);
  }

  // ═══════════════════════════════════════════
  // Emission
  // ═══════════════════════════════════════════

  public function trace(message:String) emit(TRACE, message);
  public function info(message:String) emit(INFO, message);
  public function warn(message:String) emit(WARN, message);
  public function refuse(message:String) emit(REFUSE, message);
  public function fail(message:String) emit(FAIL, message);

  /** Emit with extra context that applies to this entry only. */
  public function infoCtx(message:String, extra:StringMap<Dynamic>) emitCtx(INFO, message, extra);
  public function refuseCtx(message:String, extra:StringMap<Dynamic>) emitCtx(REFUSE, message, extra);

  function emit(level:LogLevel, message:String):Void {
    if ((level:Int) < (minLevel:Int)) return;
    sink({level: level, message: message, context: cloneFields()});
  }

  function emitCtx(level:LogLevel, message:String, extra:StringMap<Dynamic>):Void {
    if ((level:Int) < (minLevel:Int)) return;
    var merged = cloneFields();
    for (k in extra.keys()) merged.set(k, extra.get(k));
    sink({level: level, message: message, context: merged});
  }

  inline function cloneFields():StringMap<Dynamic> {
    var copy = new StringMap<Dynamic>();
    for (k in fields.keys()) copy.set(k, fields.get(k));
    return copy;
  }

  // ═══════════════════════════════════════════
  // Static helpers
  // ═══════════════════════════════════════════

  /** Five-char aligned label for a level. */
  public static function levelLabel(level:LogLevel):String {
    return switch (level) {
      case TRACE: "TRACE";
      case INFO: "INFO ";
      case WARN: "WARN ";
      case REFUSE: "REFUSE";
      case FAIL: "FAIL ";
      case _: "LOG  ";
    }
  }

  // ═══════════════════════════════════════════
  // Default + formatting sinks
  // ═══════════════════════════════════════════

  public static function defaultSink():Sink {
    return formatEntry;
  }

  public static function formatEntry(entry:LogEntry):Void {
    var ctxStr = formatContext(entry.context);
    var line = '[' + levelLabel(entry.level) + '] ' + (ctxStr.length > 0 ? ctxStr + '  ' : '') + entry.message;
    #if js
    var console = js.Browser.console;
    switch entry.level {
      case FAIL: console.error(line);
      case REFUSE: console.warn(line);
      case WARN: console.warn(line);
      case _: console.info(line);
    }
    #else
    trace(line);
    #end
  }

  /** Compact aligned context: `k=v k=v`. Bools/numbers print raw, strings quoted only if they contain spaces. */
  public static function formatContext(context:StringMap<Dynamic>):String {
    if (context == null) return "";
    var keys = [for (k in context.keys()) k];
    keys.sort(Reflect.compare);
    var parts = [];
    for (k in keys) {
      parts.push(k + '=' + formatValue(context.get(k)));
    }
    return parts.join(' ');
  }

  static function formatValue(v:Dynamic):String {
    if (v == null) return 'null';
    if (Std.isOfType(v, Bool)) return v ? 'true' : 'false';
    if (Std.isOfType(v, Int) || Std.isOfType(v, Float)) return Std.string(v);
    var s = Std.string(v);
    return ~/[\s"]/.match(s) ? '"' + s.split('"').join('\\"') + '"' : s;
  }
}
