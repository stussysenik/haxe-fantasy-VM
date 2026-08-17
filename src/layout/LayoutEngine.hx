/**
 * LayoutEngine.hx — The gen UI practice surface.
 *
 * IR LayoutNode → measured LayoutBox tree.
 * Pure function. Integer-only. Deterministic.
 * Flex-inspired: Row, Column, Stack, Grid.
 *
 * This is where the "visual frontend understanding" gets built.
 * Same algorithm a browser uses, but integer-only and fully typed.
 */
package layout;

import ir.Ir;

// A measured, positioned box — the output of the layout engine
typedef LayoutBox = {
  x:Int, y:Int,
  width:Int, height:Int,
  node:LayoutNode,
  children:Array<LayoutBox>,
}

typedef LayoutNode = ir.Ir.LayoutNode;

// Constraints from parent
typedef Constraints = {
  minWidth:Int, maxWidth:Int,
  minHeight:Int, maxHeight:Int,
}

class LayoutEngine {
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
  // Row Layout (horizontal flow)
  // ═══════════════════════════════════════════

  function layoutRow(node:LayoutNode, c:Constraints):LayoutBox {
    var availableWidth = c.maxWidth - (node.padding * 2);
    var availableHeight = c.maxHeight - (node.padding * 2);

    // Measure children
    var childBoxes:Array<LayoutBox> = [];
    var totalFr:Int = 0;
    var fixedWidth:Int = 0;
    var childCount = node.children.length;

    for (child in node.children) {
      switch child.width {
        case Fixed(px): fixedWidth += px;
        case Fr(f): totalFr += f;
        case Fill | Fit: totalFr += 1; // Treat as 1fr
      }
    }

    // Distribute remaining space to fractional children
    var remainingWidth = availableWidth - fixedWidth - (node.gap * (childCount - 1));
    var frValue = totalFr > 0 ? Math.floor(remainingWidth / totalFr) : 0;

    var x = node.padding;
    var maxY = 0;

    for (child in node.children) {
      var childWidth = switch child.width {
        case Fixed(px): px;
        case Fr(f): frValue * f;
        case Fill | Fit: frValue;
      }

      var childConstraints:Constraints = {
        minWidth: 0, maxWidth: childWidth,
        minHeight: 0, maxHeight: availableHeight,
      };

      var childBox = layout(child, childConstraints);
      childBox.x = x;
      childBox.y = node.padding + verticalAlign(node.align, childBox.height, availableHeight);

      childBoxes.push(childBox);
      x += childWidth + node.gap;
      maxY = Math.max(maxY, childBox.height);
    }

    var totalWidth = node.width.match(Fixed(px)) ? px : c.maxWidth;
    var totalHeight = node.height.match(Fixed(px)) ? px : (maxY + node.padding * 2);

    return {
      x: 0, y: 0,
      width: totalWidth, height: totalHeight,
      node: node,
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
      var childHeight = switch child.height {
        case Fixed(px): px;
        case _: Math.floor(availableHeight / node.children.length);
      };

      var childConstraints:Constraints = {
        minWidth: 0, maxWidth: availableWidth,
        minHeight: 0, maxHeight: childHeight,
      };

      var childBox = layout(child, childConstraints);
      childBox.x = node.padding + horizontalAlign(node.align, childBox.width, availableWidth);
      childBox.y = y;

      childBoxes.push(childBox);
      y += childHeight + node.gap;
      maxX = Math.max(maxX, childBox.width);
    }

    var totalWidth = node.width.match(Fixed(px)) ? px : (maxX + node.padding * 2);
    var totalHeight = node.height.match(Fixed(px)) ? px : (y - node.gap + node.padding);

    return {
      x: 0, y: 0,
      width: totalWidth, height: totalHeight,
      node: node,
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
      var childConstraints:Constraints = {
        minWidth: 0, maxWidth: availableWidth,
        minHeight: 0, maxHeight: availableHeight,
      };

      var childBox = layout(child, childConstraints);
      childBox.x = node.padding + horizontalAlign(node.align, childBox.width, availableWidth);
      childBox.y = node.padding + verticalAlign(node.align, childBox.height, availableHeight);

      childBoxes.push(childBox);
      maxW = Math.max(maxW, childBox.width);
      maxH = Math.max(maxH, childBox.height);
    }

    var totalWidth = node.width.match(Fixed(px)) ? px : (maxW + node.padding * 2);
    var totalHeight = node.height.match(Fixed(px)) ? px : (maxH + node.padding * 2);

    return {
      x: 0, y: 0,
      width: totalWidth, height: totalHeight,
      node: node,
      children: childBoxes,
    };
  }

  // ═══════════════════════════════════════════
  // Grid Layout
  // ═══════════════════════════════════════════

  function layoutGrid(node:LayoutNode, c:Constraints):LayoutBox {
    var availableWidth = c.maxWidth - (node.padding * 2);
    var availableHeight = c.maxHeight - (node.padding * 2);

    var cols = Math.ceil(Math.sqrt(node.children.length));
    var rows = Math.ceil(node.children.length / cols);
    var cellW = Math.floor(availableWidth / cols);
    var cellH = Math.floor(availableHeight / rows);

    var childBoxes:Array<LayoutBox> = [];

    for (i in 0...node.children.length) {
      var col = i % cols;
      var row = Math.floor(i / cols);
      var child = node.children[i];

      var childConstraints:Constraints = {
        minWidth: 0, maxWidth: cellW,
        minHeight: 0, maxHeight: cellH,
      };

      var childBox = layout(child, childConstraints);
      childBox.x = node.padding + col * cellW + horizontalAlign(node.align, childBox.width, cellW);
      childBox.y = node.padding + row * cellH + verticalAlign(node.align, childBox.height, cellH);

      childBoxes.push(childBox);
    }

    var totalWidth = node.width.match(Fixed(px)) ? px : c.maxWidth;
    var totalHeight = node.height.match(Fixed(px)) ? px : c.maxHeight;

    return {
      x: 0, y: 0,
      width: totalWidth, height: totalHeight,
      node: node,
      children: childBoxes,
    };
  }

  // ═══════════════════════════════════════════
  // Alignment helpers
  // ═══════════════════════════════════════════

  function horizontalAlign(align:Align, childWidth:Int, available:Int):Int {
    return switch align {
      case Start: 0;
      case Center: Math.floor((available - childWidth) / 2);
      case End: available - childWidth;
      case Stretch: 0; // Stretch is handled by constraints
      case SpaceBetween: 0; // Handled by gap distribution
    }
  }

  function verticalAlign(align:Align, childHeight:Int, available:Int):Int {
    return switch align {
      case Start: 0;
      case Center: Math.floor((available - childHeight) / 2);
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
      case Fit: 0; // Fit is resolved during measure pass
      case Fr(f): Math.floor(available * f / 100); // f is a percentage
    }
  }
}
