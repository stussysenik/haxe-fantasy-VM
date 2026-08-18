package;

import ir.IRNode;
import vm.VM64;
import tokens.NodeType;
import tokens.Opcode;

/**
 * TestVM64: The 64-bit pipeline.
 * Compiles IR to instructions, executes them. No JIT. No speculation.
 */
class TestVM64 {
    public function new() {}

    public function run():Bool {
        var ok = true;

        // Basic VM lifecycle
        var vm = new VM64();
        ok &= assertEq(16, vm.registers.length, "16 registers");
        ok &= assertEq(0, vm.pc, "pc starts at 0");
        ok &= assertCond(!vm.running, "not running initially");

        // Compile a simple IR tree
        var root = new IRNode(Container, "root");
        root.x = 0; root.y = 0; root.w = 100; root.h = 100;
        var label = new IRNode(Label, "label1");
        label.x = 0; label.y = 0; label.w = 50; label.h = 20;
        label.setProp("text", "Hello");
        root.addChild(label);

        var instructions = vm.compile(root);
        ok &= assertCond(instructions.length > 0, "compiled to instructions");
        ok &= assertCond(instructions[instructions.length - 1] == Opcode.OP_HALT, "ends with HALT");

        // Run produces output
        vm.run(instructions);
        ok &= assertCond(vm.output.length > 0, "execution produces output");
        ok &= assertCond(!vm.running, "stops after HALT");

        // Run directly from IR
        vm.reset();
        vm.runIR(root);
        ok &= assertCond(vm.output.length > 0, "runIR produces output");

        // Reset clears state
        vm.reset();
        ok &= assertEq(0, vm.pc, "pc reset");
        ok &= assertEq(0, vm.stack.length, "stack reset");
        ok &= assertEq(0, vm.output.length, "output reset");
        ok &= assertCond(vm.irRoot == null, "irRoot reset");

        // Conservation: stack ops don't leak
        var vm2 = new VM64();
        // Push 3, pop 3 -> stack should be empty
        // We can't test individual opcodes without the full instruction stream,
        // but we can verify the VM state is consistent after a run
        vm2.runIR(root);
        ok &= assertCond(vm2.stack.length < VM64.STACK_SIZE, "stack within bounds");

        // Depth limit: VM handles deep trees
        var deep = new IRNode(Container, "deep");
        var current = deep;
        for (i in 0...50) {
            var child = new IRNode(Container, 'level$i');
            current.addChild(child);
            current = child;
        }
        var vm3 = new VM64();
        vm3.runIR(deep);
        ok &= assertCond(vm3.output.length > 0, "deep tree executes");

        trace('TestVM64: ${ok ? "PASS" : "FAIL"}');
        return ok;
    }

    function assertEq(a:Dynamic, b:Dynamic, label:String):Bool {
        if (a != b) {
            trace('  FAIL $label: $a != $b');
            return false;
        }
        return true;
    }

    function assertCond(c:Bool, label:String):Bool {
        if (!c) {
            trace('  FAIL $label');
            return false;
        }
        return true;
    }

    private static var Container:NodeType = tokens.NodeType.Container;
    private static var Label:NodeType = tokens.NodeType.Label;
}
