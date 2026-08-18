package studio;

import ir.IRNode;

/**
 * StudioStatus: The 10% status bar.
 * Shows validation state, node count, tree depth, selected node info.
 * Read-only. Never writes IR.
 */
class StudioStatus {
    public var canvas:StudioCanvas;
    public var message:String;
    public var errorCount:Int;
    public var nodeCount:Int;
    public var treeDepth:Int;

    public function new(canvas:StudioCanvas) {
        this.canvas = canvas;
        this.message = "Ready";
        this.errorCount = 0;
        this.nodeCount = 0;
        this.treeDepth = 0;
    }

    /**
     * Refresh status from current IR. Called after every operation.
     */
    public function refresh():Void {
        if (canvas.ir == null) {
            message = "No cartridge loaded";
            errorCount = 0;
            nodeCount = 0;
            treeDepth = 0;
            return;
        }

        var issues = canvas.validateLayout();
        errorCount = issues.length;
        nodeCount = canvas.ir.count();
        treeDepth = canvas.ir.depth();

        if (errorCount > 0) {
            message = '${errorCount} issue(s) - ${issues[0]}';
        } else if (canvas.selectedId != null) {
            message = 'Selected: ${canvas.selectedId} | Nodes: $nodeCount | Depth: $treeDepth';
        } else {
            message = 'Nodes: $nodeCount | Depth: $treeDepth | Clean';
        }
    }

    /**
     * Get a summary object for rendering.
     */
    public function getSummary():StatusSummary {
        refresh();
        return {
            message: message,
            errorCount: errorCount,
            nodeCount: nodeCount,
            treeDepth: treeDepth,
            hasSelection: canvas.selectedId != null,
            selectedId: canvas.selectedId
        };
    }
}

typedef StatusSummary = {
    var message:String;
    var errorCount:Int;
    var nodeCount:Int;
    var treeDepth:Int;
    var hasSelection:Bool;
    var selectedId:Null<String>;
}
