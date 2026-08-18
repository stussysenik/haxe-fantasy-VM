package tokens;

/**
 * The closed token set. Exactly 7 node kinds, exactly the valid opcodes.
 * This is the single source of truth for what the grammar permits.
 * Nothing can be drawn that wasn't described here.
 */
enum abstract NodeType(String) to String {
    var Container = "container";
    var Label = "label";
    var Button = "button";
    var Input = "input";
    var Image = "image";
    var List = "list";
    var Spacer = "spacer";
}

/**
 * Valid opcodes the VM can execute. Closed set - no runtime extension.
 */
enum abstract Opcode(Int) to Int {
    var OP_NOP = 0x00;
    var OP_LOAD = 0x01;
    var OP_STORE = 0x02;
    var OP_PUSH = 0x03;
    var OP_POP = 0x04;
    var OP_ADD = 0x05;
    var OP_SUB = 0x06;
    var OP_MUL = 0x07;
    var OP_DIV = 0x08;
    var OP_JMP = 0x09;
    var OP_JZ = 0x0A;
    var OP_JNZ = 0x0B;
    var OP_CALL = 0x0C;
    var OP_RET = 0x0D;
    var OP_SEND = 0x0E;
    var OP_RECV = 0x0F;
    var OP_RENDER = 0x10;
    var OP_INPUT = 0x11;
    var OP_HALT = 0xFF;
}

/**
 * TokenSet: boring, proven, closed.
 * Validates that only the declared node kinds and opcodes exist.
 */
class TokenSet {
    public static final ALL_NODE_TYPES:Array<NodeType> = [
        Container, Label, Button, Input, Image, List, Spacer
    ];

    public static final ALL_OPCODES:Array<Opcode> = [
        OP_NOP, OP_LOAD, OP_STORE, OP_PUSH, OP_POP,
        OP_ADD, OP_SUB, OP_MUL, OP_DIV,
        OP_JMP, OP_JZ, OP_JNZ,
        OP_CALL, OP_RET,
        OP_SEND, OP_RECV,
        OP_RENDER, OP_INPUT,
        OP_HALT
    ];

    /**
     * Every surface, every generator, every VM calls this same method.
     * No node kind exists unless it's in the closed set.
     */
    public static function isValidNodeType(value:String):Bool {
        for (t in ALL_NODE_TYPES) {
            if ((t:String) == value) return true;
        }
        return false;
    }

    public static function isValidOpcode(value:Int):Bool {
        for (op in ALL_OPCODES) {
            if ((op:Int) == value) return true;
        }
        return false;
    }

    /**
     * Returns the closed vocabulary as a flat list.
     * Used by the generator to constrain the LLM output.
     */
    public static function vocabulary():Array<String> {
        var v = [];
        for (t in ALL_NODE_TYPES) v.push((t:String));
        for (op in ALL_OPCODES) v.push('OP_${Std.string(op)}');
        return v;
    }
}
