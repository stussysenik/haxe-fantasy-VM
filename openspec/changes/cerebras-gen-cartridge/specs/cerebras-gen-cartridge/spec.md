# Spec: Cerebras Generative Cartridge Engine

## ADDED Requirements

### Requirement: Grammar-Constrained Generation
SHALL Cerebras generate cartridge DSL that conforms to the closed grammar.

#### Scenario: Valid cartridge generated
- GIVEN a user prompt "A tiny platformer with a red player and blue enemies"
- WHEN the system sends the prompt with grammar context to Cerebras
- THEN the response is valid cartridge DSL that passes tokenization, parsing, and IR validation

#### Scenario: Invalid generation refused
- GIVEN a Cerebras response containing an unknown node kind "widget"
- WHEN the system validates the generated DSL
- THEN generation is refused with reason "unknown node kind 'widget' — must be one of: screen, layer, sprite, tilemap, text, layout, effect"

#### Scenario: Hex literal refused
- GIVEN a Cerebras response containing `0xFF00FF` outside the token seam
- WHEN the system validates the generated DSL
- THEN generation is refused with reason "hex literal '0xFF00FF' not in token seam — use color tokens only"

#### Scenario: Float in layout refused
- GIVEN a Cerebras response containing a fractional pixel value like `x: 12.5`
- WHEN the system validates layout nodes
- THEN generation is refused with reason "float value '12.5' in layout — integer pixels only"

### Requirement: Deterministic Generation
SHALL the same prompt with the same grammar context produce the same cartridge DSL (within temperature 0.1 tolerance).

#### Scenario: Same prompt → same output
- GIVEN a prompt "A space shooter with a green ship"
- WHEN the system generates twice with the same API key and model
- THEN both outputs produce byte-identical IR after parsing

#### Scenario: Different prompt → different output
- GIVEN two different prompts "A space shooter" and "A puzzle game"
- WHEN the system generates both
- THEN the IR node kinds and structure differ between the two outputs

### Requirement: Repair Loop
SHALL invalid generations be sent back to Cerebras with refusal context for repair.

#### Scenario: First attempt fails, second succeeds
- GIVEN a first generation attempt produces invalid DSL with "unknown node kind 'widget'"
- WHEN the system sends the original prompt + refusal reason as repair context
- THEN the second attempt produces valid DSL (within 3 total attempts)

#### Scenario: All attempts fail
- GIVEN 3 consecutive generation attempts all produce invalid DSL
- WHEN the third attempt fails
- THEN the system returns `Failure` with the last refusal reason and `attempts: 3`

#### Scenario: Repair preserves intent
- GIVEN a first attempt with a sprite at x=300 (out of bounds)
- WHEN the system repairs with "sprite x=300 out of bounds — must be 0-255"
- THEN the repaired generation has the sprite at a valid x coordinate

### Requirement: BYOK Authentication
SHALL the user provide their own Cerebras API key, stored only in browser localStorage.

#### Scenario: Key persisted across sessions
- GIVEN a user enters their Cerebras API key
- WHEN they close and reopen the browser
- THEN the key is pre-filled from localStorage

#### Scenario: No server-side key storage
- GIVEN any Cerebras API request
- WHEN the request is sent
- THEN the API key is sent directly from browser to Cerebras API (no proxy, no server storage)

#### Scenario: Key can be changed
- GIVEN a user has an existing API key
- WHEN they enter a new key and save
- THEN the new key is used for all subsequent requests

### Requirement: Instant Preview
SHALL a valid generated cartridge render in the canvas within 500ms of generation completion.

#### Scenario: Preview after generation
- GIVEN a successful generation produces valid IR
- WHEN the system emits bytecode and loads the VM
- THEN the canvas displays the rendered cartridge within 500ms

#### Scenario: Preview after refinement
- GIVEN a user refines a generated cartridge
- WHEN the refined cartridge is valid
- THEN the canvas updates to show the refined cartridge within 500ms

### Requirement: Refinement Loop
SHALL a user can refine a generated cartridge with natural language instructions.

#### Scenario: Color change refinement
- GIVEN a generated cartridge with a blue player sprite
- WHEN the user says "make the player red"
- THEN the refined cartridge has the player sprite's color token changed to "accent" (or appropriate red token)

#### Scenario: Add element refinement
- GIVEN a generated cartridge with two enemies
- WHEN the user says "add one more enemy"
- THEN the refined cartridge has three enemies with valid positions

#### Scenario: Invalid refinement refused
- GIVEN a refinement that would produce invalid DSL
- WHEN the system validates the refined output
- THEN the refinement is refused with the specific rule broken, keeping the previous valid cartridge

### Requirement: Publish to Marketplace
SHALL a valid generated cartridge be publishable to the marketplace.

#### Scenario: Publish flow
- GIVEN a generated cartridge that passes validation
- WHEN the user clicks "Publish"
- THEN a `StorefrontListing` is created with auto-generated title, description, and category

#### Scenario: Published cartridge playable
- GIVEN a published cartridge in the marketplace
- WHEN a player loads the cartridge
- THEN the 64-bit VM executes the cartridge and renders it on canvas

#### Scenario: Generated metadata
- GIVEN a cartridge generated from "A space shooter with a green ship"
- WHEN published
- THEN the listing title contains "Space Shooter" and the category is `Arcade`

### Requirement: Face Law Compliance
SHALL generated cartridges render as pixel-perfect, opinionated retro games.

#### Scenario: Integer-only rendering
- GIVEN any generated cartridge
- WHEN rendered on canvas
- THEN all pixel coordinates are integers (no sub-pixel drift, no anti-aliasing)

#### Scenario: Deterministic rendering
- GIVEN the same generated cartridge
- WHEN rendered multiple times
- THEN all rendered frames are byte-identical

#### Scenario: Token-only colors
- GIVEN any generated cartridge
- WHEN the IR is inspected
- THEN all color values resolve to tokens in the closed color set (no hex literals)

#### Scenario: Constrained palette
- GIVEN any generated cartridge
- WHEN the palette is inspected
- THEN it is one of: pico-8, nes, game-boy, grayscale

### Requirement: 64-bit VM Execution
SHALL generated cartridges execute on the 64-bit VM (not the 32-bit legacy VM).

#### Scenario: 64-bit opcodes
- GIVEN a generated cartridge
- WHEN emitted by Emitter64
- THEN the bytecode uses Opcode64 (I64Add, FAdd, etc.) not the 32-bit Opcode set

#### Scenario: 64-bit host API
- GIVEN a generated cartridge running in the VM
- WHEN the VM makes host calls
- THEN calls go through HostAPI64 (Canvas2DHost64) implementing 32-bit RGBA framebuffer

#### Scenario: Camera support
- GIVEN a generated cartridge with a camera offset
- WHEN rendered
- THEN the CameraSet opcode applies the offset to all draw calls

### Requirement: Error Reporting
SHALL every generation failure produce a specific, actionable refusal reason.

#### Scenario: Refusal names rule
- GIVEN a generation failure
- WHEN the refusal is displayed
- THEN the message names the specific grammar rule that was broken

#### Scenario: Refusal names location
- GIVEN a generation failure at line 7
- WHEN the refusal is displayed
- THEN the message includes the line number and token that broke the rule

#### Scenario: Refusal names expected value
- GIVEN a generation failure for an invalid node kind
- WHEN the refusal is displayed
- THEN the message lists the valid options (the closed set)
