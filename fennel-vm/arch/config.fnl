;; ──────────────────────────────────────────────────────────────
;; arch/config.fnl — Parametric Architecture Definitions
;; ──────────────────────────────────────────────────────────────

(local M {})

;; ── Bit-width presets ──────────────────────────────────────────

(local defaults
  {:8 {:data-bits 8
       :addr-bits 16
       :registers 8
       :stack-size 256
       :page-size 256
       :instruction-width 16
       :mask 0xff
       :pc-mask 0xffff
       :sp-base 0xff
       :opcodes {:NOP 0x00 :LOAD 0x01 :STORE 0x02 :PUSH 0x03
                 :POP 0x04 :ADD 0x05 :SUB 0x06 :MUL 0x07
                 :DIV 0x08 :AND 0x09 :OR 0x0A :XOR 0x0B
                 :NOT 0x0C :SHL 0x0D :SHR 0x0E :MOV 0x0F
                 :JMP 0x10 :JZ 0x11 :JNZ 0x12 :CALL 0x13
                 :RET 0x14 :CMP 0x15 :LIT 0x16 :LOADI 0x17
                 :STOREI 0x18 :HALT 0xFF}}

   :16 {:data-bits 16
        :addr-bits 16
        :registers 16
        :stack-size 1024
        :page-size 256
        :instruction-width 16
        :mask 0xffff
        :pc-mask 0xffff
        :sp-base 0x03ff
        :opcodes {:NOP 0x00 :LOAD 0x01 :STORE 0x02 :PUSH 0x03
                  :POP 0x04 :ADD 0x05 :SUB 0x06 :MUL 0x07
                  :DIV 0x08 :AND 0x09 :OR 0x0A :XOR 0x0B
                  :NOT 0x0C :SHL 0x0D :SHR 0x0E :MOV 0x0F
                  :JMP 0x10 :JZ 0x11 :JNZ 0x12 :CALL 0x13
                  :RET 0x14 :CMP 0x15 :LIT 0x16 :LOADI 0x17
                  :STOREI 0x18 :INC 0x19 :DEC 0x1A :HALT 0xFF}}

   :32 {:data-bits 32
        :addr-bits 24
        :registers 32
        :stack-size 4096
        :page-size 1024
        :instruction-width 32
        :mask 0xffffffff
        :pc-mask 0xffffff
        :sp-base 0x0fff
        :opcodes {:NOP 0x00 :LOAD 0x01 :STORE 0x02 :PUSH 0x03
                  :POP 0x04 :ADD 0x05 :SUB 0x06 :MUL 0x07
                  :DIV 0x08 :MOD 0x09 :AND 0x0A :OR 0x0B
                  :XOR 0x0C :NOT 0x0D :SHL 0x0E :SHR 0x0F
                  :MOV 0x10 :JMP 0x11 :JZ 0x12 :JNZ 0x13
                  :JGT 0x14 :JLT 0x15 :CALL 0x16
                  :RET 0x17 :CMP 0x18 :LIT 0x19 :LOADI 0x1A
                  :STOREI 0x1B :INC 0x1C :DEC 0x1D
                  :MULU 0x1E :DIVU 0x1F :HALT 0xFF}}

   :64 {:data-bits 64
        :addr-bits 32
        :registers 32
        :stack-size 65536
        :page-size 4096
        :instruction-width 32
        :mask 0xffffffffffffffff
        :pc-mask 0xffffffff
        :sp-base 0xffff
        :opcodes {:NOP 0x00 :LOAD 0x01 :STORE 0x02 :PUSH 0x03
                  :POP 0x04 :ADD 0x05 :SUB 0x06 :MUL 0x07
                  :DIV 0x08 :MOD 0x09 :AND 0x0A :OR 0x0B
                  :XOR 0x0C :NOT 0x0D :SHL 0x0E :SHR 0x0F
                  :MOV 0x10 :JMP 0x11 :JZ 0x12 :JNZ 0x13
                  :JGT 0x14 :JLT 0x15 :JGE 0x16 :JLE 0x17
                  :CALL 0x18 :RET 0x19 :CMP 0x1A :LIT 0x1B
                  :LOADI 0x1C :STOREI 0x1D :INC 0x1E :DEC 0x1F
                  :MULU 0x20 :DIVU 0x21 :ADDF 0x22 :SUBF 0x23
                  :MULF 0x24 :DIVF 0x25 :HALT 0xFF}}})

;; ── Architecture builder ───────────────────────────────────────

(fn M.create [bit-width ?overrides]
  (let [kw (if (= (type bit-width) :string) 
             bit-width 
             (tostring bit-width))
        base (or (. defaults kw)
                 (error (.. "Unknown arch: " kw 
                           " (use :8 :16 :32 or :64)")))
        overrides (or ?overrides {})
        config (collect [k v (pairs base)] k v)]
    (doto config
      (tset :bit-width (tonumber kw))
      (tset :max-memory (bit.lshift 1 config.addr-bits)))
    ;; merge overrides
    (each [k v (pairs overrides)]
      (tset config k v))
    config))

;; ── Helper: convert config to human-readable description ───────

(fn M.describe [config]
  (let [bits config.bit-width
        regs config.registers
        mem-kb (/ config.max-memory 1024)]
    (string.format "%d-bit VM | %d registers | %dKB RAM | %d-bit instructions"
                   bits regs mem-kb config.instruction-width)))

M
