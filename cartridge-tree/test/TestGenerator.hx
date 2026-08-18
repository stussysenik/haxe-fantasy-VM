package;

import ir.IRNode;
import ir.ValidationResult;
import generator.GrammarConstraint;
import generator.RepairLoop;

/**
 * TestGenerator: Grammar constraint and repair loop.
 */
class TestGenerator {
    public function new() {}

    public function run():Bool {
        var ok = true;

        var prompt = GrammarConstraint.buildSystemPrompt();
        ok &= assertCond(prompt.indexOf("container") != -1, "prompt has container");
        ok &= assertCond(prompt.indexOf("label") != -1, "prompt has label");
        ok &= assertCond(prompt.indexOf("button") != -1, "prompt has button");
        ok &= assertCond(prompt.indexOf("input") != -1, "prompt has input");
        ok &= assertCond(prompt.indexOf("image") != -1, "prompt has image");
        ok &= assertCond(prompt.indexOf("list") != -1, "prompt has list");
        ok &= assertCond(prompt.indexOf("spacer") != -1, "prompt has spacer");

        var validOutput = [
            "NODE container root 0 0 800 600",
            "NODE label title 16 16 200 40 text=Hello",
            "CHILD root title",
            "NODE button go_btn 16 64 88 32 label=Go OP_1",
            "CHILD root go_btn",
            "END"
        ].join("\n");

        var ir = GrammarConstraint.parseLLMOutput(validOutput);
        ok &= assertCond(ir != null, "valid LLM output parses");
        if (ir != null) {
            ok &= assertEq("root", ir.id, "root id");
            ok &= assertEq(2, ir.children.length, "2 children");
            ok &= assertEq("Hello", ir.children[0].getProp("text"), "label text prop");
            ok &= assertCond(switch(ir.validate()) { case Valid: true; case Invalid(_): false; }, "parsed IR validates");
        }

        var invalidType = "NODE video root 0 0 800 600\nEND";
        ok &= assertCond(GrammarConstraint.parseLLMOutput(invalidType) == null, "unknown type rejected");

        var invalidOpcode = "NODE container root 0 0 800 600 OP_999\nEND";
        ok &= assertCond(GrammarConstraint.parseLLMOutput(invalidOpcode) == null, "unknown opcode rejected");

        ok &= assertCond(GrammarConstraint.parseLLMOutput("REFUSE: cannot") == null, "REFUSE returns null");

        var attempts = 0;
        var mockLLM = function(prompt:String, key:String):String {
            attempts++;
            if (attempts < 3) return "NODE video root 0 0 800 600\nEND";
            return validOutput;
        };

        var result = RepairLoop.generate("make a form", "test-key", mockLLM);
        ok &= assertEq(3, attempts, "retried 3 times");
        ok &= assertCond(result != null, "eventually succeeded");

        var alwaysFail = function(prompt:String, key:String):String {
            return "NODE video root 0 0 800 600\nEND";
        };
        var failResult = RepairLoop.generate("anything", "key", alwaysFail);
        ok &= assertCond(failResult == null, "gives up after max retries");
        ok &= assertEq(RepairLoop.MAX_RETRIES, 3, "max retries is 3");

        trace('TestGenerator: ${ok ? "PASS" : "FAIL"}');
        return ok;
    }

    function assertEq(a:Dynamic, b:Dynamic, label:String):Bool {
        if (a != b) { trace('  FAIL $label: $a != $b'); return false; }
        return true;
    }

    function assertCond(c:Bool, label:String):Bool {
        if (!c) { trace('  FAIL $label'); return false; }
        return true;
    }
}
