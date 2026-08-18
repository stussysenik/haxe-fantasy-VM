# Spec: Generative UI Studio

## ADDED Requirements

### Requirement: Visual Layout Creation
SHALL the studio allow creating layout containers and children visually.

#### Scenario: Create a row layout
- GIVEN a blank canvas in the studio
- WHEN the user clicks "Add Layout" and selects "row"
- THEN a `LayoutNode` with `dir: Row` is added to the cartridge IR

#### Scenario: Add sprite to layout
- GIVEN a row layout on the canvas
- WHEN the user clicks "Add Sprite" and enters name "player"
- THEN a `SpriteNode` is added as a child of the layout with default position (0, 0) and size (16, 16)

#### Scenario: Add text to layout
- GIVEN a column layout on the canvas
- WHEN the user clicks "Add Text" and enters "SCORE: 0"
- THEN a `TextNode` is added as a child of the layout with the content "SCORE: 0"

### Requirement: Constraint Enforcement
SHALL the studio enforce integer-only positions and token-only sizes.

#### Scenario: Float position refused
- GIVEN a sprite at position (128, 120)
- WHEN the user drags it to (128.5, 120.3)
- THEN the position snaps to (128, 120) — no float values stored in IR

#### Scenario: Out-of-bounds refused
- GIVEN a sprite at position (250, 230) with size (16, 16)
- WHEN the user drags it to (250, 230) (would extend to 266, 246 — beyond 256×240)
- THEN the sprite is clamped to (240, 224) — the maximum position where it fits

#### Scenario: Invalid size refused
- GIVEN a layout child with size `Fixed(0)`
- WHEN the user resizes it to 0×0
- THEN the studio shows a red outline with tooltip "size must be positive"

### Requirement: Real-time IR Preview
SHALL every visual manipulation update the IR and re-render the canvas.

#### Scenario: Move updates IR
- GIVEN a sprite at (10, 20)
- WHEN the user drags it to (50, 60)
- THEN the sprite's `x` and `y` in the IR are updated to (50, 60) and the canvas re-renders

#### Scenario: Resize updates IR
- GIVEN a sprite with size (16, 16)
- WHEN the user resizes it to (32, 32)
- THEN the sprite's `width` and `height` in the IR are updated to (32, 32)

#### Scenario: Layout direction change updates IR
- GIVEN a row layout with three children
- WHEN the user changes the direction to "column"
- THEN the layout's `dir` is updated to `Column` and children are repositioned vertically

### Requirement: Visual ↔ Text Sync
SHALL the studio maintain one IR source of truth across visual and text modes.

#### Scenario: Visual → Text
- GIVEN a cartridge with a row layout containing two sprites
- WHEN the user switches to text mode
- THEN the DSL source shows the layout with two sprite children

#### Scenario: Text → Visual
- GIVEN a cartridge in text mode with a column layout
- WHEN the user adds a third child in the DSL and switches to visual mode
- THEN the canvas shows the column layout with three children

#### Scenario: Invalid text blocks switch
- GIVEN a cartridge in text mode with invalid DSL (unknown node kind)
- WHEN the user tries to switch to visual mode
- THEN the switch is refused with the specific parse error shown

### Requirement: Layer Management
SHALL the studio support multiple layers with z-index ordering.

#### Scenario: Add layer
- GIVEN a cartridge with one layer "game"
- WHEN the user adds a layer "ui"
- THEN the cartridge has two layers with z-index 0 (game) and 1 (ui)

#### Scenario: Layer visibility toggle
- GIVEN a cartridge with two visible layers
- WHEN the user toggles the "game" layer visibility off
- THEN the "game" layer's `visible` is set to false and its children are not rendered

#### Scenario: Layer selection
- GIVEN a cartridge with layers "background", "game", "ui"
- WHEN the user selects the "game" layer
- THEN only children of the "game" layer are editable in the canvas

### Requirement: Save/Load
SHALL the studio serialize and deserialize cartridges to/from JSON.

#### Scenario: Save cartridge
- GIVEN a cartridge with a row layout and two sprites
- WHEN the user clicks "Save"
- THEN the cartridge IR is serialized to JSON and stored in localStorage

#### Scenario: Load cartridge
- GIVEN a previously saved cartridge in localStorage
- WHEN the user clicks "Load"
- THEN the JSON is deserialized to IR and the canvas re-renders

#### Scenario: Round-trip fidelity
- GIVEN a cartridge with specific positions, sizes, and layout properties
- WHEN saved to JSON and loaded back
- THEN the loaded IR is byte-identical to the original

### Requirement: Publish from Studio
SHALL the studio allow publishing directly to the marketplace.

#### Scenario: Publish flow
- GIVEN a valid cartridge in the studio
- WHEN the user clicks "Publish"
- THEN a `StorefrontListing` is created and the cartridge appears in the marketplace

#### Scenario: Auto-generated metadata
- GIVEN a cartridge with title "Pixel Jumper" and sprites "player", "enemy"
- WHEN published
- THEN the listing title is "Pixel Jumper" and the category is auto-detected as `Platformer`

### Requirement: 64-bit VM Execution
SHALL the studio render cartridges using the 64-bit VM.

#### Scenario: 64-bit rendering
- GIVEN a cartridge in the studio
- WHEN rendered on canvas
- THEN the 64-bit VM (`VM64`) executes the bytecode via `Canvas2DHost64`

#### Scenario: Camera support
- GIVEN a cartridge with a camera offset
- WHEN rendered in the studio
- THEN the camera offset is applied to all draw calls

### Requirement: Face Law Compliance
SHALL the studio render as a pixel-perfect, opinionated tool.

#### Scenario: Integer-only rendering
- GIVEN any cartridge in the studio
- WHEN rendered on canvas
- THEN all pixel coordinates are integers (no sub-pixel drift)

#### Scenario: Deterministic rendering
- GIVEN the same cartridge
- WHEN rendered multiple times
- THEN all rendered frames are byte-identical

#### Scenario: Token-only colors
- GIVEN any cartridge in the studio
- WHEN the IR is inspected
- THEN all color values resolve to tokens in the closed color set
