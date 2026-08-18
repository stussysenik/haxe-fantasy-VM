# Technical Design — Cerebras Generative Cartridge Engine

## Architecture

```
www/
  generator.html         # Generative studio UI
  js/generator.js        # Frontend wiring
  css/generator.css      # Token-resolved styling
  vm64.js                # Compiled 64-bit VM (from build64.hxml)

src/
  generator/
    CerebrasClient.hx    # API client (BYOK)
    CartridgeGenerator.hx # Prompt → DSL → IR → validation
    PromptGrammar.hx     # Closed grammar context for Cerebras
    GeneratedCartridge.hx # Wrapper with provenance
```

## The Grammar Context (What Cerebras Sees)

The system prompt sent to Cerebras includes:

```
You are a cartridge generator for a 64-bit fantasy game console.
You produce cartridge DSL source code. The grammar is CLOSED.

RESOLUTION: 256 240 (default, can be overridden)
PALETTE: pico-8 (16 colors, indexed)

NODE KINDS (closed set, exactly 7):
  screen, layer, sprite, tilemap, text, layout, effect

LAYOUT DIRECTIONS: row, column, stack, grid
ALIGNMENTS: start, center, end, stretch, space-between
SIZING: fixed(px), fill, fit, fr(n)

TOKEN SEAM (no other values allowed):
  Colors: bg, surface, surface2, border, border-strong, text, text-dim, text-faint, accent, accent-hover, accent-pressed, danger
  Sizes: display(28), title(20), heading(15), body(13), label(12), caption(11)
  Spacing: 2, 4, 8, 12, 16, 24, 32, 48, 64

DSL FORMAT:
  ; @title <name>
  ; @author <name>
  ; @resolution <w> <h>
  
  (screen <w> <h>
    (palette pico-8)
    (layer <name>
      (sprite "<id>" :x <n> :y <n> :w <n> :h <n>)
      (text "<content>" :x <n> :y <n> :size <token>)
      (layout <dir> :gap <n> :align <align>
        (sprite ...)
        (text ...))
      (tilemap "<id>" <cols> <rows> :tile-size <n>)
      (effect shader "<name>" :intensity <n>)))

RULES:
1. Every pixel must be described in the IR — no runtime invention
2. No hex literals — use color tokens only
3. No px literals outside the token seam — use size/spacing tokens
4. No floats in layout — integer pixels only
5. No null — use explicit empty values
6. Every layout child must have a valid size
7. Sprite coordinates must be within screen bounds (0-255 x, 0-239 y)
8. Text content must be non-empty strings
9. Tilemap dimensions must be positive integers
10. Effects must reference valid shader names

OUTPUT: Valid cartridge DSL source. Nothing else.
```

## Generation Pipeline

1. **Ingest**: User types "A tiny platformer where you play as a red square jumping over blue triangles"
2. **Prompt**: System prompt (grammar) + user prompt (description) → Cerebras API
3. **Generate**: Cerebras returns DSL source
4. **Validate**: Tokenize → Parse → IR (full pipeline)
5. **Accept/Refuse**:
   - Valid IR → layout resolve → emit → VM → canvas (instant preview)
   - Invalid IR → extract refusal reason → send back to Cerebras as repair prompt
6. **Repair Loop**: Up to 3 attempts with cumulative refusal context
7. **Publish**: Valid cartridge → marketplace listing with auto-generated metadata

## Refinement Loop

After generation, user can:
- Ask for refinements in natural language ("make the player red", "add three enemies")
- Each refinement is a new Cerebras call with the current DSL + instruction
- The system validates the refined DSL before showing preview
- Refinements that break constraints are refused with specific reason

## CerebrasClient.hx

```haxe
class CerebrasClient {
  var apiKey:String;
  var baseUrl:String;
  var model:String;
  var temperature:Float;
  var maxTokens:Int;

  public function new(apiKey:String, model:String = "llama3.1-70b");
  public function generate(prompt:String, systemPrompt<String):String;
  public function generateWithRetry(prompt:String, systemPrompt:String, maxRetries:Int = 3):String;
}
```

- BYOK: API key stored in `localStorage`, never sent to our server
- No server-side proxy: browser → Cerebras API directly (CORS-enabled)
- Temperature 0.1 for deterministic generation
- Max 3 retries with exponential backoff

## CartridgeGenerator.hx

```haxe
class CartridgeGenerator {
  var cerebras:CerebrasClient;
  var grammar:PromptGrammar;
  var maxAttempts:Int;

  public function new(apiKey:String);
  public function generate(description:String):GenerationResult;
  public function refine(currentSource:String, instruction:String):GenerationResult;
  public function validate(source:String):ValidationResult;
}

enum GenerationResult {
  Success(source:String, ir:Cartridge, resolved:ResolvedCartridge);
  Failure(reason:String, attempt:Int, maxAttempts:Int);
}

enum ValidationResult {
  Valid(ir:Cartridge);
  Invalid(reason:String, line:Int, column:Int);
}
```

## PromptGrammar.hx

```haxe
class PromptGrammar {
  // The closed grammar sent to Cerebras as system prompt
  public static function systemPrompt():String;
  // Repair prompt template (appends refusal context)
  public static function repairPrompt(original:String, refusal:String):String;
  // Refinement prompt template (appends current DSL + instruction)
  public static function refinePrompt(currentSource:String, instruction:String):String;
}
```

## GeneratedCartridge.hx

```haxe
typedef GeneratedCartridge = {
  source:String,           // The DSL source
  ir:Cartridge,            // Parsed IR
  resolved:ResolvedCartridge, // Layout-resolved
  chunk:Chunk64,           // Compiled bytecode
  prompt:String,           // Original user prompt
  generations:Int,         // How many Cerebras attempts
  generatedAt:String,      // ISO timestamp
  published:Bool,          // Whether published to marketplace
  listing:StorefrontListing, // Marketplace listing (if published)
}
```

## Generator Studio UI (www/generator.html)

A single-page studio with:
- **Prompt input**: textarea for natural language description
- **Generate button**: triggers Cerebras generation
- **Preview canvas**: 256×240 at 2× scale (512×480), runs the 64-bit VM
- **Refine input**: textarea for refinement instructions
- **Refine button**: triggers Cerebras refinement
- **Source view**: read-only textarea showing current DSL source
- **Publish button**: sends to marketplace
- **Status strip**: generation state, attempt count, refusal reason (if any)

## Integration with Main64.hx

```haxe
// In Main64.hx boot():
untyped window.haxeGenerate = generateFromPrompt;
untyped window.haxeRefine = refineCartridge;

static function generateFromPrompt(description:String):Void {
  var generator = new CartridgeGenerator(apiKey);
  var result = generator.generate(description);
  switch result {
    case Success(source, ir, resolved):
      // Run in VM
      var chunk = emitter.emitResolved(resolved);
      vm.load(chunk);
      vm.execute();
      host.present();
    case Failure(reason, attempt, max):
      // Show refusal in UI
      untyped window.showRefusal(reason, attempt, max);
  }
}
```

## Error Handling

Every refusal names:
- The broken rule (from the 10 grammar rules)
- The token/line that broke it
- The expected value/domain

Example refusals:
- `"line 7: color 'neon-pink' not in token seam — use one of: bg, surface, surface2, border, border-strong, text, text-dim, text-faint, accent, accent-hover, accent-pressed, danger"`
- `"line 12: sprite x=300 out of bounds — must be 0-255 for 256-width screen"`
- `"line 15: layout child has no size — every child must have explicit or fractional size"`
- `"line 3: unknown node kind 'widget' — must be one of: screen, layer, sprite, tilemap, text, layout, effect"`
