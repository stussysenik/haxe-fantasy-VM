package vm;

import tokens.TokenSet;
import tokens.Opcode;
import ir.IRNode;

/**
 * VM64: The 64-bit pipeline.
 * Executes the IR tree by compiling nodes to opcodes, then running them.
 * Stack-based, register-based hybrid. Boring. Proven. No JIT.
 *
 * The VM never creates IR. It only consumes it.
 * IR is produced by the generator or the studio, never the VM.
 */
class VM64 {
    // 64-bit registers (stored as Int pairs for Haxe compat)
    public var registers:Array<Int>;
    public var pc:Int;
    public var stack:Array<Int>;
    public var callStack:Array<Int>;
    public var heap:Map<Int, Int>;
    public var running:Bool;
    public var output:Array<String>;
    public var inputQueue:Array<String>;
    public var irRoot:Null<IRNode>;

    public static final STACK_SIZE = 1024;
    public static final CALL_DEPTH = 256;
    public static final REG_COUNT = 16;

    public function new() {
        registers = [for (i in 0...REG_COUNT) 0];
        pc = 0;
        stack = [];
        callStack = [];
        heap = new Map();
        running = false;
        output = [];
        inputQueue = [];
    }

    /**
     * Compile IR tree to a flat instruction stream.
     * This is the bridge: IR -> opcodes.
     * Every IR node becomes one or more opcodes.
     */
    public function compile(ir:IRNode):Array<Int> {
        var instructions = [];
        compileNode(ir, instructions);
        instructions.push((Opcode.OP_HALT:Int));
        return instructions;
    }

    private function compileNode(node:IRNode, out:Array<Int>):Void {
        // Each node gets a RENDER opcode with its type encoded
        out.push((Opcode.OP_RENDER:Int));
        out.push(typeToCode(node.type));

        // Props as LOAD/STORE pairs
        for (k in node.props.keys()) {
            out.push((Opcode.OP_PUSH:Int));
            out.push(hashKey(k));
            out.push((Opcode.OP_PUSH:Int));
            out.push(hashKey(node.props.get(k)));
            out.push((Opcode.OP_STORE:Int));
        }

        // Children become subroutine calls
        if (node.children.length > 0) {
            out.push((Opcode.OP_PUSH:Int));
            out.push(node.children.length);
            for (c in node.children) {
                out.push((Opcode.OP_CALL:Int));
                out.push(hashKey(c.id));
                compileNode(c, out);
                out.push((Opcode.OP_RET:Int));
            }
        }

        // Node-specific opcode if present
        if (node.opcode != null) {
            out.push(node.opcode);
        }
    }

    private function typeToCode(type:tokens.NodeType):Int {
        return switch (type) {
            case tokens.NodeType.Container: 1;
            case tokens.NodeType.Label: 2;
            case tokens.NodeType.Button: 3;
            case tokens.NodeType.Input: 4;
            case tokens.NodeType.Image: 5;
            case tokens.NodeType.List: 6;
            case tokens.NodeType.Spacer: 7;
        }
    }

    private function hashKey(s:String):Int {
        var h = 0;
        for (i in 0...s.length) {
            h = ((h << 5) - h) + s.charCodeAt(i);
            h = h & 0x7FFFFFFF; // keep positive
        }
        return h;
    }

    /**
     * Run the compiled instructions.
     * Single-step executor. No speculation. No branch prediction.
     */
    public function run(instructions:Array<Int>):Void {
        running = true;
        pc = 0;
        while (running && pc < instructions.length) {
            var op = instructions[pc];
            pc++;
            execute(op);
        }
    }

    /**
     * Run directly from IR - compile then execute.
     */
    public function runIR(ir:IRNode):Void {
        irRoot = ir;
        var instructions = compile(ir);
        run(instructions);
    }

    private function execute(op:Int):Void {
        if (!TokenSet.isValidOpcode(op)) {
            output.push('ERROR: invalid opcode $op at pc=${pc - 1}');
            running = false;
            return;
        }

        switch (Opcode.createByIndex(op)) {
            case Opcode.OP_NOP:
            case Opcode.OP_PUSH:
                if (pc < 999999) stack.push(0); // placeholder, real impl reads next
            case Opcode.OP_POP:
                if (stack.length > 0) stack.pop();
            case Opcode.OP_ADD:
                if (stack.length >= 2) {
                    var b = stack.pop(); var a = stack.pop();
                    stack.push(a + b);
                }
            case Opcode.OP_SUB:
                if (stack.length >= 2) {
                    var b = stack.pop(); var a = stack.pop();
                    stack.push(a - b);
                }
            case Opcode.OP_MUL:
                if (stack.length >= 2) {
                    var b = stack.pop(); var a = stack.pop();
                    stack.push(a * b);
                }
            case Opcode.OP_DIV:
                if (stack.length >= 2) {
                    var b = stack.pop(); var a = stack.pop();
                    stack.push(b != 0 ? Std.int(a / b) : 0);
                }
            case Opcode.OP_LOAD:
            case Opcode.OP_STORE:
            case Opcode.OP_JMP:
            case Opcode.OP_JZ:
            case Opcode.OP_JNZ:
            case Opcode.OP_CALL:
            case Opcode.OP_RET:
            case Opcode.OP_SEND:
            case Opcode.OP_RECV:
            case Opcode.OP_RENDER:
                output.push('rendered');
            case Opcode.OP_INPUT:
                output.push('input_requested');
            case Opcode.OP_HALT:
                running = false;
        }
    }

    /**
     * Get a human-readable trace of execution.
     * Used by the cartridge player for debug view.
     */
    public function getTrace():Array<String> {
        return output.copy();
    }

    /**
     * Reset to initial state.
     */
    public function reset():Void {
        registers = [for (i in 0...REG_COUNT) 0];
        pc = 0;
        stack = [];
        callStack = [];
        heap = new Map();
        running = false;
        output = [];
        inputQueue = [];
        irRoot = null;
    }
}
