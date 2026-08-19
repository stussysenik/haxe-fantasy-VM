/**
 * TestRunner.hx — Runs all tests, reports pass/fail.
 */
package;

class TestRunner {
  static function main() {
    var totalPassed = 0;
    var totalFailed = 0;
    var failures:Array<String> = [];

    // Run each test module
    runTest("TestIr", function() TestIr.main(), failures);
    runTest("TestCompiler", function() TestCompiler.main(), failures);
    runTest("TestLayout", function() TestLayout.main(), failures);
    runTest("TestVM", function() TestVM.main(), failures);
    runTest("TestConstraint", function() TestConstraint.main(), failures);
    runTest("TestGeneratorRefusal", function() TestGeneratorRefusal.main(), failures);
    runTest("TestLogContext", function() TestLogContext.main(), failures);

    trace("");
    trace("═══════════════════════════════════════");
    if (failures.length == 0) {
      trace("ALL TESTS PASSED ✓");
    } else {
      trace("FAILURES (" + failures.length + "):");
      for (f in failures) {
        trace("  ✗ " + f);
      }
    }
    trace("═══════════════════════════════════════");
  }

  static function runTest(name:String, fn:Void->Void, failures:Array<String>):Void {
    try {
      fn();
      trace("  ✓ " + name);
    } catch (e:Dynamic) {
      failures.push(name + ": " + e);
      trace("  ✗ " + name + ": " + e);
    }
  }
}
