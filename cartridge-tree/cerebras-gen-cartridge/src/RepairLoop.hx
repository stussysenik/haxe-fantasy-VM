package generator;

import ir.IRNode;
import ir.ValidationResult;

/**
 * RepairLoop: Invalid -> refusal context -> retry up to 3x.
 * This is the boring part. This is what makes it reliable.
 *
 * Each failure feeds the previous refusal back into the prompt.
 * The LLM sees what it did wrong and tries again.
 * 3 attempts max - then we give up and return null.
 */
class RepairLoop {
    public static final MAX_RETRIES = 3;

    /**
     * Attempt to generate IR from a natural language description.
     * BYOK: user's API key in localStorage. We don't hold it.
     * We pass it to the Cerebras endpoint as a bearer token.
     *
     * The actual HTTP call is abstracted behind a function pointer
     * so we can test it without a real API key.
     */
    public static function generate(
        description:String,
        apiKey:String,
        callLLM:String->String->String, // prompt, apiKey -> response text
        ?existingIR:Null<IRNode> = null
    ):Null<IRNode> {
        var systemPrompt = GrammarConstraint.buildSystemPrompt();
        var userPrompt = buildUserPrompt(description, existingIR);
        var lastError = "";

        for (attempt in 0...MAX_RETRIES) {
            var fullPrompt = systemPrompt + "\n" + userPrompt;
            if (lastError.length > 0) {
                fullPrompt += "\n\nPREVIOUS ATTEMPT FAILED: " + lastError + "\nTry again.\n";
            }

            var response = callLLM(fullPrompt, apiKey);
            var ir = GrammarConstraint.parseLLMOutput(response);

            if (ir != null) {
                // Validate against the closed grammar
                switch (ir.validate()) {
                    case Valid: return ir;
                    case Invalid(msg): lastError = msg;
                }
            } else {
                lastError = "Output did not parse as valid IR. Check node types and format.";
            }
        }

        return null; // exhausted retries
    }

    private static function buildUserPrompt(description:String, ?existingIR:Null<IRNode>):String {
        var sb = new StringBuf();
        sb.add("Generate a cartridge IR tree for: ");
        sb.add(description);
        sb.add("\n\n");
        sb.add("Constraints:\n");
        sb.add("- Use only the 7 node types listed in the system prompt.\n");
        sb.add("- All coordinates must be multiples of 8 (snap to grid).\n");
        sb.add("- Minimum node size: 8x8. Maximum: 3840x2160.\n");
        sb.add("- Every node needs a unique ID (use short alphanumeric).\n");
        sb.add("- The first NODE line is the root.\n");

        if (existingIR != null) {
            sb.add("\nExisting IR to modify:\n");
            sb.add(IRCodec.encode(existingIR));
        }

        return sb.toString();
    }
}
