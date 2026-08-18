;; ──────────────────────────────────────────────────────────────
;; test/test.fnl — Test Suite for All Architecture Widths
;; ──────────────────────────────────────────────────────────────

(local M {})
(local vm (require :src.vm))
(local asm (require :src.asm))
(local bit (require :src.bit-utils))
(local arch (require :arch.config))

;; ── Test framework ─────────────────────────────────────────────
(var pass-count 0)
(var fail-count 0)

(fn reset-stats []
  (set pass-count 0)
  (set fail-count 0))

(fn assert-eq [actual expected label]
  (if (= actual expected)
    (do (set pass-count (+ pass-count 1)) true)
    (do (set fail-count (+ fail-count 1))
        (io.stderr:write (string.format "  FAIL %s: expected %s, got %s\n"
                                        label expected actual))
        false)))

(fn assert-cond [val label]
  (assert-eq val true label))

(fn suite-header [name]
  (print (string.format "\n── %s ──" name)))

;; ── Test: Architecture configs ─────────────────────────────────

(fn test-arch-config []
  (suite-header "Architecture Configs")
  (let [c8 (arch.create :8)
        c16 (arch.create :16)
        c32 (arch.create :32)
        c64 (arch.create :64)]
    (assert-eq c8.bit-width 8 "8-bit width")
    (assert-eq c8.data-bits 8 "8-bit data")
    (assert-eq c8.addr-bits 16 "8-bit addr")
    (assert-eq c8.max-memory 65536 "8-bit mem = 64KB")
    (assert-eq c8.registers 8 "8-bit regs")
    (assert-eq c8.mask 0xff "8-bit mask")
    (assert-eq c16.bit-width 16 "16-bit width")
    (assert-eq c16.data-bits 16 "16-bit data")
    (assert-eq c16.max-memory 65536 "16-bit mem = 64KB")
    (assert-eq c16.registers 16 "16-bit regs")
    (assert-eq c16.mask 0xffff "16-bit mask")
    (assert-eq c32.bit-width 32 "32-bit width")
    (assert-eq c32.data-bits 32 "32-bit data")
    (assert-eq c32.addr-bits 24 "32-bit addr")
    (assert-eq c32.max-memory 16777216 "32-bit mem = 16MB")
    (assert-eq c32.registers 32 "32-bit regs")
    (assert-eq c64.bit-width 64 "64-bit width")
    (assert-eq c64.data-bits 64 "64-bit data")
    (assert-eq c64.addr-bits 32 "64-bit addr")
    (assert-eq c64.registers 32 "64-bit regs")
    (let [custom (arch.create :8 {:registers 16 :addr-bits 20})]
      (assert-eq custom.registers 16 "custom regs")
      (assert-eq custom.addr-bits 20 "custom addr")
      (assert-eq custom.max-memory 1048576 "custom mem = 1MB"))))

;; ── Test: Bit utilities ────────────────────────────────────────

(fn test-bit-utils []
  (suite-header "Bit Utilities")
  (assert-eq (bit.band 0xff 0x0f) 0x0f "band")
  (assert-eq (bit.bor 0xf0 0x0f) 0xff "bor")
  (assert-eq (bit.bxor 0xff 0x0f) 0xf0 "bxor")
  (assert-eq (bit.mask 0x1ff 8) 0xff "mask to 8 bits")
  (assert-eq (bit.mask 0x1ffff 16) 0xffff "mask to 16 bits")
  (assert-eq (bit.lshift 1 8) 0x100 "lshift")
  (assert-eq (bit.rshift 0x100 8) 1 "rshift")
  (assert-eq (bit.get-bit 0x04 2) 1 "get-bit set")
  (assert-eq (bit.get-bit 0x04 1) 0 "get-bit clear")
  (assert-eq (bit.set-bit 0x00 3 1) 0x08 "set-bit")
  (assert-eq (bit.set-bit 0xff 3 0) 0xf7 "clear-bit"))

;; ── Test: 8-bit VM basics ─────────────────────────────────────

(fn test-vm-8bit []
  (suite-header "8-bit VM")
  (let [v (vm.make :8)]
    (assert-eq v.config.bit-width 8 "vm is 8-bit")
    (assert-eq (length v.R) 8 "8 registers")
    (assert-eq v.SP 0xff "SP at 0xff")
    (vm.mem-write v 0x100 0x42)
    (assert-eq (vm.mem-read v 0x100) 0x42 "mem write/read")
    (vm.reg-write v 0 0x1ff)
    (assert-eq (vm.reg-read v 0) 0xff "reg masked to 8 bits")
    (vm.stack-push v 0xAB)
    (assert-eq (vm.stack-pop v) 0xAB "stack push/pop")
    (vm.set-flag v vm.FLAG_ZERO 1)
    (assert-eq (vm.get-flag v vm.FLAG_ZERO) 1 "flag set")
    (vm.set-flag v vm.FLAG_ZERO 0)
    (assert-eq (vm.get-flag v vm.FLAG_ZERO) 0 "flag clear")))

;; ── Test: 16-bit VM basics ────────────────────────────────────

(fn test-vm-16bit []
  (suite-header "16-bit VM")
  (let [v (vm.make :16)]
    (assert-eq v.config.bit-width 16 "vm is 16-bit")
    (assert-eq (length v.R) 16 "16 registers")
    (assert-eq v.SP 0x03ff "SP at 0x03ff")
    (vm.reg-write v 0 0xABCD)
    (assert-eq (vm.reg-read v 0) 0xABCD "16-bit reg value")
    (vm.reg-write v 1 0x1FFFF)
    (assert-eq (vm.reg-read v 1) 0xFFFF "16-bit mask")
    (vm.mem-write-word v 0x100 0x1234)
    (assert-eq (vm.mem-read-word v 0x100) 0x1234 "mem word r/w")))

;; ── Test: 32-bit VM basics ────────────────────────────────────

(fn test-vm-32bit []
  (suite-header "32-bit VM")
  (let [v (vm.make :32)]
    (assert-eq v.config.bit-width 32 "vm is 32-bit")
    (assert-eq (length v.R) 32 "32 registers")
    (assert-eq v.config.addr-bits 24 "24-bit addr")
    (vm.reg-write v 0 0xDEADBEEF)
    (assert-eq (vm.reg-read v 0) 0xDEADBEEF "32-bit reg value")
    (vm.mem-write-word v 0x100 0x11223344)
    (assert-eq (vm.mem-read-word v 0x100) 0x11223344 "32-bit mem word")))

;; ── Test: 64-bit VM basics ────────────────────────────────────

(fn test-vm-64bit []
  (suite-header "64-bit VM")
  (let [v (vm.make :64)]
    (assert-eq v.config.bit-width 64 "vm is 64-bit")
    (assert-eq (length v.R) 32 "32 registers")
    (assert-eq v.config.addr-bits 32 "32-bit addr")
    (vm.reg-write v 0 0xDEADBEEFCAFEBABE)
    (assert-eq (vm.reg-read v 0) 0xDEADBEEFCAFEBABE "64-bit reg value")))

;; ── Test: ALU operations at all widths ────────────────────────

(fn test-alu-all-widths []
  (suite-header "ALU Operations (all widths)")
  (each [_ bw (ipairs [8 16 32 64])]
    (let [v (vm.make bw)
          mask (bit.mask (- 1) bw)
          max-val (- (bit.lshift 1 bw) 1)]
      (vm.reg-write v 0 max-val)
      (vm.load v [0x05 0x01 0xFF])  ; ADD 1, HALT
      (vm.run v 100)
      (assert-eq (vm.reg-read v 0) 0 
                 (.. bw "-bit: ADD overflow wraps to 0"))
      (vm.reset v)
      (vm.reg-write v 0 0)
      (vm.load v [0x06 0x01 0xFF])  ; SUB 1, HALT
      (vm.run v 100)
      (assert-eq (vm.reg-read v 0) max-val
                 (.. bw "-bit: SUB underflow wraps to max")))))

;; ── Test: Assembler ────────────────────────────────────────────

(fn test-assembler []
  (suite-header "Assembler")
  (let [result (asm.assemble "MOV R0, 42\nADD R0, 1\nHALT" 8)]
    (assert-cond (> result.size 0) "8-bit assemble produces bytes"))
  (let [result (asm.assemble "LOOP: ADD R0, 1\nCMP R0, 10\nJNZ LOOP\nHALT" 8)]
    (assert-cond (. result.labels.LOOP) "label LOOP found"))
  (let [result (asm.assemble "MOV R0, 0x1234\nHALT" 16)]
    (assert-cond (> result.size 0) "16-bit assemble produces bytes"))
  (let [result (asm.assemble "MOV R0, 0xDEADBEEF\nHALT" 32)]
    (assert-cond (> result.size 0) "32-bit assemble produces bytes")))

;; ── Test: Program execution ────────────────────────────────────

(fn test-programs []
  (suite-header "Program Execution")
  ;; 8-bit: count from 0 to 5
  (let [v (vm.make :8)
        prog [0x10 0x00    ; LIT 0 → R0 = 0
              0x10 0x01    ; LIT 1 → R1 = 1
              0x05 0x01    ; ADD R0, 1
              0x16 0x05    ; CMP R0, 5
              0x12 0x04    ; JNZ back to ADD (addr 4)
              0xFF]]        ; HALT
    (vm.load v prog)
    (vm.run v 1000)
    (assert-eq (vm.reg-read v 0) 5 "8-bit: count to 5"))
  ;; 16-bit: sum 1..10
  (let [v (vm.make :16)
        prog [0x10 0x00    ; LIT 0 → R0 (sum)
              0x10 0x01    ; LIT 1 → R1 (counter)
              0x05 0x01    ; ADD R0, R1
              0x1B 0x01    ; INC R1
              0x16 0x0A    ; CMP R1, 10
              0x12 0x04    ; JNZ loop
              0xFF]]        ; HALT
    (vm.load v prog)
    (vm.run v 1000)
    (assert-eq (vm.reg-read v 0) 55 "16-bit: sum 1..10 = 55"))
  ;; 32-bit: factorial of 5
  (let [v (vm.make :32)
        prog [0x10 0x05    ; LIT 5 → R0 (n)
              0x10 0x01    ; LIT 1 → R1 (result)
              0x07 0x00    ; MUL R1, R0
              0x1C 0x00    ; DEC R0
              0x16 0x00    ; CMP R0, 0
              0x12 0x04    ; JNZ loop
              0xFF]]        ; HALT
    (vm.load v prog)
    (vm.run v 1000)
    (assert-eq (vm.reg-read v 1) 120 "32-bit: 5! = 120")))

;; ── Test: Cross-width consistency ──────────────────────────────

(fn test-cross-width []
  (suite-header "Cross-Width Consistency")
  (each [_ bw (ipairs [8 16 32 64])]
    (let [v (vm.make bw)
          prog [0x10 0x03 0x05 0x04 0x07 0x02 0xFF]]  ; (3+4)*2 = 14
      (vm.load v prog)
      (vm.run v 100)
      (assert-eq (vm.reg-read v 0) 14
                 (.. bw "-bit: (3+4)*2 = 14"))))
  ;; 8-bit overflow vs 16-bit no-overflow
  (let [v8 (vm.make :8)
        v16 (vm.make :16)]
    (vm.load v8 [0x10 0xC8 0x05 0x64 0xFF])  ; 200 + 100
    (vm.run v8 100)
    (assert-eq (vm.reg-read v8 0) 44 "8-bit: 200+100 wraps to 44")
    (vm.load v16 [0x10 0xC8 0x05 0x64 0xFF])  ; 200 + 100
    (vm.run v16 100)
    (assert-eq (vm.reg-read v16 0) 300 "16-bit: 200+100 = 300")))

;; ── Test: Memory operations ────────────────────────────────────

(fn test-memory []
  (suite-header "Memory Operations")
  (let [v (vm.make :16)]
    (vm.reg-write v 0 0x42)
    (vm.mem-write v 0x200 0x42)
    (assert-eq (vm.mem-read v 0x200) 0x42 "mem store/read byte")
    (vm.mem-write-word v 0x300 0x1234)
    (assert-eq (vm.mem-read-word v 0x300) 0x1234 "mem store/read word")))

;; ── Test: Stack operations ─────────────────────────────────────

(fn test-stack []
  (suite-header "Stack Operations")
  (each [_ bw (ipairs [8 16 32])]
    (let [v (vm.make bw)
          test-val (if (== bw 8) 0xAB 
                     (if (== bw 16) 0x1234 0xDEADBEEF))]
      (vm.stack-push v test-val)
      (let [popped (vm.stack-pop v)]
        (assert-eq popped test-val 
                   (.. bw "-bit: stack push/pop"))))))

;; ── Test: Flag operations ──────────────────────────────────────

(fn test-flags []
  (suite-header "Flag Operations")
  (let [v (vm.make :16)]
    (vm.update-flags v 0)
    (assert-eq (vm.get-flag v vm.FLAG_ZERO) 1 "zero flag on zero result")
    (vm.update-flags v 0x8000)
    (assert-eq (vm.get-flag v vm.FLAG_SIGN) 1 "sign flag on MSB set")
    (vm.update-flags v 0x7FFF)
    (assert-eq (vm.get-flag v vm.FLAG_SIGN) 0 "sign flag clear on positive")))

;; ── Test: Halt behavior ───────────────────────────────────────

(fn test-halt []
  (suite-header "Halt Behavior")
  (let [v (vm.make :8)
        halt-called [false]]
    (tset v :on-halt (fn [vm] (tset halt-called 1 true)))
    (vm.load v [0x05 0x01 0xFF 0x05 0x01])  ; ADD, HALT, ADD (unreachable)
    (vm.run v 100)
    (assert-cond (. halt-called 1) "halt callback fired")
    (assert-eq (vm.get-flag v vm.FLAG_HALT) 1 "halt flag set")
    (assert-eq v.running false "VM stopped")))

;; ── Test: Cycle counting ───────────────────────────────────────

(fn test-cycles []
  (suite-header "Cycle Counting")
  (let [v (vm.make :8)]
    (vm.load v [0x00 0x00 0x00 0xFF])  ; NOP NOP NOP HALT
    (vm.run v 100)
    (assert-eq v.cycles 4 "4 cycles for 4 instructions")))

;; ── Run all tests ──────────────────────────────────────────────

(fn M.run-all []
  (reset-stats)
  (print "═══════════════════════════════════════════════")
  (print "  FANTASY VM — TEST SUITE (all bit-widths)")
  (print "═══════════════════════════════════════════════")
  (test-arch-config)
  (test-bit-utils)
  (test-vm-8bit)
  (test-vm-16bit)
  (test-vm-32bit)
  (test-vm-64bit)
  (test-alu-all-widths)
  (test-assembler)
  (test-programs)
  (test-cross-width)
  (test-memory)
  (test-stack)
  (test-flags)
  (test-halt)
  (test-cycles)
  (print "\n═══════════════════════════════════════════════")
  (print (string.format "  RESULTS: %d passed, %d failed" pass-count fail-count))
  (print "═══════════════════════════════════════════════")
  (if (== fail-count 0)
    (do (print "  ALL TESTS PASSED ✓") true)
    (do (print (string.format "  %d TEST(S) FAILED ✗" fail-count)) false)))

M
