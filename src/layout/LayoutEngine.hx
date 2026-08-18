/**
 * LayoutEngine.hx — The gen UI practice surface.
 *
 * IR LayoutNode → measured LayoutBox tree.
 * Pure function. Integer-only. Deterministic.
 * Flex-inspired: Row, Column, Stack, Grid.
 *
 * Handles LayoutChild enum: layouts can contain sprites, texts, tilemaps.
 */
package layout;

import ir.Ir;

// A measured, positioned box — the output of the layout engine
typedef LayoutBox = {
  x:Int, y:Int,
  width:Int, height:Int,
  child:LayoutChild,
  children:Array<LayoutBox>,
}

typedef LayoutNode = ir.Ir.LayoutNode;
typedef LayoutChild = ir.Ir.LayoutChild;
typedef LayoutDir = ir.Ir.LayoutDir;
typedef Align = ir.Ir.Align;
typedef Size = ir.Ir.Size;
typedef SpriteNode = ir.Ir.SpriteNode;
typedef TextNode = ir.Ir.TextNode;
typedef TilemapNode = ir.Ir.TilemapNode;

// Constraints from parent
typedef Constraints = {
  minWidth:Int, maxWidth:Int,
  minHeight:Int, maxHeight:Int,
}

class LayoutEngine {
  public function new() {}

  // The core: IR LayoutNode → measured LayoutBox
  public function layout(node:LayoutNode, constraints:Constraints):LayoutBox {
    return switch node.dir {
      case Row: layoutRow(node, constraints);
      case Column: layoutColumn(node, constraints);
      case Stack: layoutStack(node, constraints);
      case Grid: layoutGrid(node, constraints);
    }
  }

  // ═══════════════════════════════════════════
  // Intrinsic size for non-layout children
  // ═══════════════════════════════════════════

  function intrinsicSize(child:LayoutChild):{ w:Int, h:Int } {
    return switch child {
      case LLayout(node):
        // For nested layouts, use fixed size or default
        var w = switch node.width {
          case Fixed(px): px;
          case _: 64;
        };
        var h = switch node.height {
          case Fixed(px): px;
          case _: 32;
        };
        { w: w, h: h };

      case LSprite(sprite):
        { w: sprite.width, h: sprite.height };

      case LText(text):
        // Estimate: ~6px per character, 8px line height
        { w: text.content.length * 6, h: 8 };

      case LTilemap(tilemap):
        { w: tilemap.cols * tilemap.tileSize, h: tilemap.rows * tilemap.tileSize };
    }
  }

  // ═══════════════════════════════════════════
  // Row Layout (horizontal flow)
  // ═══════════════════════════════════════════

  function layoutRow(node:LayoutNode, c:Constraints):LayoutBox {
    var availableWidth = c.maxWidth - (node.padding * 2);
    var availableHeight = c.maxHeight - (node.padding * 2);

    var childBoxes:Array<LayoutBox> = [];
    var totalFr:Int = 0;
    var fixedWidth:Int = 0;
    var childCount = node.children.length;

    // First pass: measure children
    for (child in node.children) {
      switch child {
        case LLayout(n):
          switch n.width {
            case Fixed(px): fixedWidth += px;
            case Fr(f): totalFr += f;
            case Fill | Fit: totalFr += 1;
          }
        case LSprite(s):
          fixedWidth += s.width;
        case LText(t):
          fixedWidth += t.content.length * 6;
        case LTilemap(t):
          fixedWidth += t.cols * t.tileSize;
      }
    }

    // Distribute remaining space
    var remainingWidth = availableWidth - fixedWidth - (node.gap * (childCount > 0 ? childCount - 1 : 0));
    var frValue = totalFr > 0 ? Std.int(Math.floor(remainingWidth / totalFr)) : 0;

    var x = node.padding;
    var maxY = 0;

    for (child in node.children) {
      var childWidth = switch child {
        case LLayout(n):
          switch n.width {
            case Fixed(px): px;
            case Fr(f): frValue * f;
            case Fill | Fit: frValue;
          }
        case LSprite(s): s.width;
        case LText(t): t.content.length * 6;
        case LTilemap(t): t.cols * t.tileSize;
      };

      var intrinsic = intrinsicSize(child);
      var childConstraints:Constraints = {
        minWidth: 0, maxWidth: childWidth,
        minHeight: 0, maxHeight: availableHeight,
      };

      var childBox = layoutChild(child, childConstraints);
      childBox.x = x;
      childBox.y = node.padding + verticalAlign(node.align, childBox.height, availableHeight);

      childBoxes.push(childBox);
      x += childWidth + node.gap;
      maxY = Std.int(Math.max(maxY, childBox.height));
    }

    var totalWidth = switch node.width {
      case Fixed(px): px;
      case _: c.maxWidth;
    };
    var totalHeight = switch node.height {
      case Fixed(px): px;
      case _: (maxY + node.padding * 2);
    };

    return {
      x: 0, y: 0,
      width: totalWidth, height: totalHeight,
      child: LLayout(node),
      children: childBoxes,
    };
  }

  // ═══════════════════════════════════════════
  // Column Layout (vertical flow)
  // ═══════════════════════════════════════════

  function layoutColumn(node:LayoutNode, c:Constraints):LayoutBox {
    var availableWidth = c.maxWidth - (node.padding * 2);
    var availableHeight = c.maxHeight - (node.padding * 2);

    var childBoxes:Array<LayoutBox> = [];
    var y = node.padding;
    var maxX = 0;

    for (child in node.children) {
      var intrinsic = intrinsicSize(child);
      var childHeight = switch child {
        case LLayout(n):
          switch n.height {
            case Fixed(px): px;
            case _: Std.int(Math.floor(availableHeight / node.children.length));
          }
        case _: intrinsic.h;
      };

      var childConstraints:Constraints = {
        minWidth: 0, maxWidth: availableWidth,
        minHeight: 0, maxHeight: childHeight,
      };

      var childBox = layoutChild(child, childConstraints);
      childBox.x = node.padding + horizontalAlign(node.align, childBox.width, availableWidth);
      childBox.y = y;

      childBoxes.push(childBox);
      y += childHeight + node.gap;
      maxX = Std.int(Math.max(maxX, childBox.width));
    }

    var totalWidth = switch node.width {
      case Fixed(px): px;
      case _: (maxX + node.padding * 2);
    };
    var totalHeight = switch node.height {
      case Fixed(px): px;
      case _: (y - node.gap + node.padding);
    };

    return {
      x: 0, y: 0,
      width: totalWidth, height: totalHeight,
      child: LLayout(node),
      children: childBoxes,
    };
  }

  // ═══════════════════════════════════════════
  // Stack Layout (absolute overlap)
  // ═══════════════════════════════════════════

  function layoutStack(node:LayoutNode, c:Constraints):LayoutBox {
    var availableWidth = c.maxWidth - (node.padding * 2);
    var availableHeight = c.maxHeight - (node.padding * 2);

    var childBoxes:Array<LayoutBox> = [];
    var maxW = 0;
    var maxH = 0;

    for (child in node.children) {
      var intrinsic = intrinsicSize(child);
      var childConstraints:Constraints = {
        minWidth: 0, maxWidth: availableWidth,
        minHeight: 0, maxHeight: availableHeight,
      };

      var childBox = layoutChild(child, childConstraints);
      childBox.x = node.padding + horizontalAlign(node.align, childBox.width, availableWidth);
      childBox.y = node.padding + verticalAlign(node.align, childBox.height, availableHeight);

      childBoxes.push(childBox);
      maxW = Std.int(Math.max(maxW, childBox.width));
      maxH = Std.int(Math.max(maxH, childBox.height));
    }

    var totalWidth = switch node.width {
      case Fixed(px): px;
      case _: (maxW + node.padding * 2);
    };
    var totalHeight = switch node.height {
      case Fixed(px): px;
      case _: (maxH + node.padding * 2);
    };

    return {
      x: 0, y: 0,
      width: totalWidth, height: totalHeight,
      child: LLayout(node),
      children: childBoxes,
    };
  }

  // ═══════════════════════════════════════════
  // Grid Layout
  // ═══════════════════════════════════════════

  function layoutGrid(node:LayoutNode, c:Constraints):LayoutBox {
    var availableWidth = c.maxWidth - (node.padding * 2);
    var availableHeight = c.maxHeight - (node.padding * 2);

    var cols = Std.int(Math.ceil(Math.sqrt(node.children.length)));
    if (cols < 1) cols = 1;
    var rows = Std.int(Math.ceil(node.children.length / cols));
    var cellW = Std.int(Math.floor(availableWidth / cols));
    var cellH = Std.int(Math.floor(availableHeight / rows));

    var childBoxes:Array<LayoutBox> = [];

    for (i in 0...node.children.length) {
      var col = i % cols;
      var row = Std.int(Math.floor(i / cols));
      var child = node.children[i];

      var childConstraints:Constraints = {
        minWidth: 0, maxWidth: cellW,
        minHeight: 0, maxHeight: cellH,
      };

      var childBox = layoutChild(child, childConstraints);
      childBox.x = node.padding + col * cellW + horizontalAlign(node.align, childBox.width, cellW);
      childBox.y = node.padding + row * cellH + verticalAlign(node.align, childBox.height, cellH);

      childBoxes.push(childBox);
    }

    var totalWidth = switch node.width {
      case Fixed(px): px;
      case _: c.maxWidth;
    };
    var totalHeight = switch node.height {
      case Fixed(px): px;
      case _: c.maxHeight;
    };

    return {
      x: 0, y: 0,
      width: totalWidth, height: totalHeight,
      child: LLayout(node),
      children: childBoxes,
    };
  }

  // ═══════════════════════════════════════════
  // Layout a single child (any type)
  // ═══════════════════════════════════════════

  function layoutChild(child:LayoutChild, c:Constraints):LayoutBox {
    return switch child {
      case LLayout(node):
        layout(node, c);
      case LSprite(sprite):
        {
          x: 0, y: 0,
          width: sprite.width, height: sprite.height,
          child: child,
          children: [],
        };
      case LText(text):
        {
          x: 0, y: 0,
          width: text.content.length * 6, height: 8,
          child: child,
          children: [],
        };
      case LTilemap(tilemap):
        {
          x: 0, y: 0,
          width: tilemap.cols * tilemap.tileSize,
          height: tilemap.rows * tilemap.tileSize,
          child: child,
          children: [],
        };
    }
  }

  // ═══════════════════════════════════════════
  // Alignment helpers
  // ═══════════════════════════════════════════

  function horizontalAlign(align:Align, childWidth:Int, available:Int):Int {
    return switch align {
      case Start: 0;
      case Center: Std.int(Math.floor((available - childWidth) / 2));
      case End: available - childWidth;
      case Stretch: 0;
      case SpaceBetween: 0;
    }
  }

  function verticalAlign(align:Align, childHeight:Int, available:Int):Int {
    return switch align {
      case Start: 0;
      case Center: Std.int(Math.floor((available - childHeight) / 2));
      case End: available - childHeight;
      case Stretch: 0;
      case SpaceBetween: 0;
    }
  }

  // ═══════════════════════════════════════════
  // Token resolution
  // ═══════════════════════════════════════════

  public function resolveSize(size:Size, available:Int):Int {
    return switch size {
      case Fixed(px): px;
      case Fill: available;
      case Fit: 0;
      case Fr(f): Std.int(Math.floor(available * f / 100));
    }
  }
}
