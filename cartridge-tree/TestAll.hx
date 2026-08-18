package;

/**
 * TestAll: Runs every test suite in tree order.
 *
 * The test tree mirrors the module tree:
 *   shared/
 *     tokens/   -> TestTokenSet
 *     ir/       -> TestIRNode, TestIRCodec
 *     layout/   -> TestLayoutEngine
 *     vm/       -> TestVM64
 *     store/    -> (via TestMarketplace)
 *   cerebras-gen-cartridge/ -> TestGenerator
 *   gen-ui-studio/           -> TestStudio
 *   cartridge-marketplace/   -> TestMarketplace
 *   integration/             -> TestIntegration
 */
class TestAll {
    static function main() {
        var allPassed = true;
        var results = [];

        trace("");
        trace("============================================");
        trace("  CARTRIDGE TREE - UNIT TEST SUITE");
        trace("  Boring. Proven. Timeless.");
        trace("============================================");
        trace("");

        var suites:Array<{name:String, fn:Void->Bool}> = [
            { name: "TestTokenSet", fn: function() { return new TestTokenSet().run(); } },
            { name: "TestIRNode", fn: function() { return new TestIRNode().run(); } },
            { name: "TestIRCodec", fn: function() { return new TestIRCodec().run(); } },
            { name: "TestLayoutEngine", fn: function() { return new TestLayoutEngine().run(); } },
            { name: "TestVM64", fn: function() { return new TestVM64().run(); } },
            { name: "TestGenerator", fn: function() { return new TestGenerator().run(); } },
            { name: "TestStudio", fn: function() { return new TestStudio().run(); } },
            { name: "TestMarketplace", fn: function() { return new TestMarketplace().run(); } },
            { name: "TestIntegration", fn: function() { return new TestIntegration().run(); } },
        ];

        for (suite in suites) {
            var passed = suite.fn();
            results.push({name: suite.name, passed: passed});
            allPassed = allPassed && passed;
            trace("");
        }

        trace("============================================");
        trace("  RESULTS");
        trace("============================================");
        for (r in results) {
            trace('  ${r.passed ? "PASS" : "FAIL"}  ${r.name}');
        }
        trace("");
        trace('  TOTAL: ${results.length} suites');
        trace('  ${allPassed ? "ALL PASSED" : "SOME FAILED"}');
        trace("============================================");

        #if sys
        Sys.exit(allPassed ? 0 : 1);
        #elseif js
        if (!allPassed) {
            js.Syntax.code("process.exit(1)");
        }
        #end
    }
}
