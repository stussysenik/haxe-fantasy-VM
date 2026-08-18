package generator;

import ir.IRNode;
import store.MembershipTier;

/**
 * Generator: The Cerebras Gen Cartridge entry point.
 * BYOK. Repair loop. Grammar constrained. Direct pipeline integration.
 *
 * This is the facade. The boring class that ties the other boring classes together.
 */
class Generator {
    public var apiKey:String;
    public var lastResult:Null<IRNode>;
    public var lastError:Null<String>;
    public var attemptsUsed:Int;

    public function new(apiKey:String) {
        this.apiKey = apiKey;
        this.lastResult = null;
        this.lastError = null;
        this.attemptsUsed = 0;
    }

    /**
     * Generate IR from a natural language description.
     * Uses the repair loop internally.
     */
    public function generate(description:String, ?existingIR:Null<IRNode> = null):Null<IRNode> {
        var result = RepairLoop.generate(description, apiKey, callCerebras, existingIR);
        if (result != null) {
            lastResult = result;
            lastError = null;
        } else {
            lastError = "Failed after " + RepairLoop.MAX_RETRIES + " attempts";
        }
        return result;
    }

    /**
     * Validate an IR tree. Returns true if it passes the closed grammar.
     */
    public function validate(ir:IRNode):Bool {
        switch (ir.validate()) {
            case Valid: return true;
            case Invalid(_): return false;
        }
    }

    /**
     * Check if a description can be generated without calling the API.
     * Quick pre-flight check.
     */
    public function canGenerate(description:String):Bool {
        return description != null && StringTools.trim(description).length > 0 && apiKey.length > 0;
    }

    /**
     * The actual Cerebras API call.
     * In production this hits the real endpoint. In tests it's mocked.
     */
    private function callCerebras(prompt:String, key:String):String {
        // This would be an HTTP call in production:
        // var http = new haxe.Http("https://api.cerebras.ai/v1/chat/completions");
        // http.setHeader("Authorization", "Bearer " + key);
        // http.setContentType("application/json");
        // http.postData(haxe.Json.stringify({ model: "llama3.1-70b", messages: [{ role: "user", content: prompt }] }));
        // For now, return empty - this is a stub for the pipeline integration
        return "";
    }
}
