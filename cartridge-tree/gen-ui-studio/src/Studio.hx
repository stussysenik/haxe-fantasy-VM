package studio;

import ir.IRNode;
import ir.IRCodec;
import tokens.NodeType;

/**
 * Studio: The 60/30/10 Layout Practice Surface.
 * 60% canvas, 30% properties, 10% status.
 * Visual + text sync: both modes read/write the same IR.
 *
 * The studio doesn't bypass the IR - it generates it.
 * Every visual manipulation produces typed IR.
 */
class Studio {
    public var canvas:StudioCanvas;
    public var properties:StudioProperties;
    public var status:StudioStatus;
    public var textMode:Bool;

    // 60/30/10 layout ratios
    public static final CANVAS_RATIO = 0.60;
    public static final PROPERTIES_RATIO = 0.30;
    public static final STATUS_RATIO = 0.10;

    public function new(width:Int = 1920, height:Int = 1080) {
        canvas = new StudioCanvas(width, height);
        properties = new StudioProperties(canvas);
        status = new StudioStatus(canvas);
        textMode = false;
    }

    /**
     * Get the layout rectangles for the 60/30/10 split.
     * Returns {canvas, properties, status} rects.
     */
    public function getLayout(totalWidth:Int, totalHeight:Int):StudioLayout {
        var canvasW = Math.floor(totalWidth * CANVAS_RATIO);
        var propertiesW = Math.floor(totalWidth * PROPERTIES_RATIO);
        var statusH = Math.floor(totalHeight * STATUS_RATIO);

        return {
            canvas: { x: 0, y: 0, w: canvasW, h: totalHeight - statusH },
            properties: { x: canvasW, y: 0, w: propertiesW, h: totalHeight - statusH },
            status: { x: 0, y: totalHeight - statusH, w: totalWidth, h: statusH }
        };
    }

    /**
     * Toggle between visual and text mode.
     * Both modes read/write the same IR.
     */
    public function toggleMode():Void {
        textMode = !textMode;
    }

    /**
     * Get the current IR (the single source of truth).
     */
    public function getIR():Null<IRNode> {
        return canvas.ir;
    }

    /**
     * Load IR into the studio.
     */
    public function loadIR(ir:IRNode):Void {
        canvas.loadIR(ir);
        status.refresh();
    }

    /**
     * Export the current cartridge as an encoded string.
     */
    public function exportCartridge():String {
        return canvas.exportIR();
    }

    /**
     * Import a cartridge from an encoded string.
     */
    public function importCartridge(encoded:String):Bool {
        var result = canvas.importIR(encoded);
        status.refresh();
        return result;
    }

    /**
     * Create a new blank cartridge with a root container.
     */
    public function newCartridge(rootId:String = "root"):Void {
        var root = new IRNode(Container, rootId);
        root.x = 0; root.y = 0; root.w = 800; root.h = 600;
        canvas.loadIR(root);
        status.refresh();
    }

    /**
     * Find a node by ID in the current IR tree.
     */
    public function findNodeById(id:String):Null<IRNode> {
        if (canvas.ir == null) return null;
        return canvas.findNode(canvas.ir, id);
    }

    /**
     * Run the cartridge in the VM (preview mode).
     */
    public function preview():Array<String> {
        if (canvas.ir == null) return [];
        var vm = new vm.VM64();
        vm.runIR(canvas.ir);
        return vm.getTrace();
    }
}

typedef Rect = {
    var x:Int;
    var y:Int;
    var w:Int;
    var h:Int;
}

typedef StudioLayout = {
    var canvas:Rect;
    var properties:Rect;
    var status:Rect;
}
