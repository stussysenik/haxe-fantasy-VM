package marketplace;

import ir.IRNode;
import vm.VM64;

/**
 * CartridgePlayer: Runs the VM64, handles input.
 * The player doesn't create or modify IR - it only executes it.
 * Input flows in, render commands flow out. One direction.
 */
class CartridgePlayer {
    public var vm:VM64;
    public var cartridge:Null<Cartridge>;
    public var state:PlayerState;
    public var renderLog:Array<String>;
    public var inputLog:Array<String>;

    public function new() {
        this.vm = new VM64();
        this.cartridge = null;
        this.state = Idle;
        this.renderLog = [];
        this.inputLog = [];
    }

    /**
     * Load a cartridge for playback.
     */
    public function load(cart:Cartridge):Void {
        this.cartridge = cart;
        this.vm.reset();
        this.state = Ready;
        this.renderLog = [];
        this.inputLog = [];
    }

    /**
     * Start playback. Compiles IR and runs the VM.
     */
    public function play():Void {
        if (cartridge == null) return;
        vm.reset();
        state = Playing;
        var instructions = vm.compile(cartridge.ir);
        vm.run(instructions);
        state = Finished;
        renderLog = vm.getTrace();
    }

    /**
     * Step through one instruction at a time.
     * Used for debugging in the player UI.
     */
    public function step():Bool {
        if (cartridge == null) return false;
        // Simplified: full run for now
        play();
        return true;
    }

    /**
     * Provide input to the running cartridge.
     * The cartridge requested input via OP_INPUT.
     */
    public function provideInput(value:String):Void {
        inputLog.push(value);
        vm.inputQueue.push(value);
    }

    /**
     * Reset the player to initial state.
     */
    public function reset():Void {
        vm.reset();
        state = cartridge != null ? Ready : Idle;
        renderLog = [];
        inputLog = [];
    }

    /**
     * Get playback statistics.
     */
    public function getStats():PlayerStats {
        return {
            state: state,
            instructionCount: vm.pc,
            stackDepth: stackDepth(),
            renderCalls: renderLog.length,
            inputCalls: inputLog.length
        };
    }

    private function stackDepth():Int {
        return vm.stack.length;
    }
}

enum PlayerState {
    Idle;
    Ready;
    Playing;
    Paused;
    Finished;
    Error;
}

typedef PlayerStats = {
    var state:PlayerState;
    var instructionCount:Int;
    var stackDepth:Int;
    var renderCalls:Int;
    var inputCalls:Int;
}
