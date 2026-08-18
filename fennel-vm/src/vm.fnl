;; ──────────────────────────────────────────────────────────────
;; src/vm.fnl — Parametric Fantasy VM Core
;; ──────────────────────────────────────────────────────────────
;; One VM implementation supports :8 :16 :32 :64 bit modes.
;; Every value stored in a register or memory is masked to :data-bits.
;; ──────────────────────────────────────────────────────────────

(local M {})
(local bit (require :src.bit-utils))
(local arch (require :arch.config))

;; ── Flag register bits ─────────────────────────────────────────
(local FLAG_ZERO 0x01)
(local FLAG_CARRY 0x02)
(local FLAG_OVERFLOW 0x04)
(local FLAG_SIGN 0x08)
(local FLAG_HALT 0x10)

;; ── Create a new VM state from architecture config ─────────────

(fn M.make [arch-config]
  (let [config (if (= (type arch-config) :table)
                 arch-config
                 (arch.create arch-config))
        mem-size config.max-memory]
    {:config config
     :name (.. "fantasy-" (config.bit-width) "bit")
     :R (collect [i 1 config.registers] i 0)
     :PC 0
     :SP config.sp-base
     :FLAGS 0
     :IVT 0
     :mem (collect [i 1 mem-size] i 0)
     :rom {:start 0 :size 0 :data {}}
     :io {:display-addr 0 :display-w 128 :display-h 128
          :display-bpp 4 :input-addr 0 :timer-addr 0
          :timer-ticks 0 :timer-rate 1000}
     :running false
     :cycles 0
     :trace {}
     :display (collect [i 1 (* 128 128 4)] i 0)
     :input {:keys {} :mouse {:x 0 :y 0 :buttons {}}}
     :on-halt nil :on-trace nil :on-io-read nil :on-io-write nil}))

;; ── Reset the VM ───────────────────────────────────────────────

(fn M.reset [vm]
  (each [i _ (ipairs vm.R)] (tset vm.R i 0))
  (tset vm :PC 0)
  (tset vm :SP vm.config.sp-base)
  (tset vm :FLAGS 0)
  (tset vm :running false)
  (tset vm :cycles 0)
  (tset vm :trace {}))

;; ── Mask a value to data-bits ──────────────────────────────────

(fn mask-val [vm val]
  (bit.mask val vm.config.data-bits))

;; ── Memory read (byte-addressable) ─────────────────────────────

(fn M.mem-read [vm addr]
  (let [masked-addr (bit.mask addr vm.config.addr-bits)
        config vm.config]
    (when (< masked-addr config.max-memory)
      (. vm.mem (+ masked-addr 1)))))

;; ── Memory write (byte-addressable) ────────────────────────────

(fn M.mem-write [vm addr val]
  (let [masked-addr (bit.mask addr vm.config.addr-bits)
        masked-val (bit.mask val 8)]
    (when (< masked-addr vm.config.max-memory)
      (tset vm.mem (+ masked-addr 1) masked-val))))

;; ── Read a full-width word from memory (little-endian) ─────────

(fn M.mem-read-word [vm addr]
  (let [config vm.config
        bytes (math.max 1 (/ config.data-bits 8))
        val 0]
    (for [i 0 (- bytes 1)]
      (let [byte-val (or (M.mem-read vm (+ addr i)) 0)]
        (set val (bit.bor val (bit.lshift byte-val (* i 8))))))
    (bit.mask val config.data-bits)))

;; ── Write a full-width word to memory (little-endian) ──────────

(fn M.mem-write-word [vm addr val]
  (let [config vm.config
        bytes (math.max 1 (/ config.data-bits 8))
        masked-val (bit.mask val config.data-bits)]
    (for [i 0 (- bytes 1)]
      (let [byte-val (bit.band (bit.rshift masked-val (* i 8)) 0xff)]
        (M.mem-write vm (+ addr i) byte-val)))))

;; ── Push to stack (grows downward) ─────────────────────────────

(fn M.stack-push [vm val]
  (let [config vm.config
        bytes (math.max 1 (/ config.data-bits 8))]
    (tset vm :SP (- vm.SP bytes))
    (M.mem-write-word vm vm.SP val)))

;; ── Pop from stack ─────────────────────────────────────────────

(fn M.stack-pop [vm]
  (let [config vm.config
        bytes (math.max 1 (/ config.data-bits 8))
        val (M.mem-read-word vm vm.SP)]
    (tset vm :SP (+ vm.SP bytes))
    val))

;; ── Register access (with masking) ─────────────────────────────

(fn M.reg-read [vm idx]
  (let [i (+ (bit.mask idx (- vm.config.registers 1)) 1)]
    (. vm.R i)))

(fn M.reg-write [vm idx val]
  (let [i (+ (bit.mask idx (- vm.config.registers 1)) 1)
        masked (mask-val vm val)]
    (when (and (>= i 1) (<= i vm.config.registers))
      (tset vm.R i masked))))

;; ── Flag operations ────────────────────────────────────────────

(fn M.set-flag [vm flag bit-val]
  (let [new-flags (if (== bit-val 1)
                    (bit.bor vm.FLAGS flag)
                    (bit.band vm.FLAGS (bit.bnot flag)))]
    (tset vm :FLAGS new-flags)))

(fn M.get-flag [vm flag]
  (if (== (bit.band vm.FLAGS flag) 0) 0 1))

;; Update flags based on ALU result

(fn M.update-flags [vm result]
  (let [config vm.config
        data-bits config.data-bits
        sign-bit (- data-bits 1)
        masked (bit.mask result data-bits)
        is-zero (== masked 0)
        is-sign (not (== (bit.band masked (bit.lshift 1 sign-bit)) 0))]
    (M.set-flag vm FLAG_ZERO (if is-zero 1 0))
    (M.set-flag vm FLAG_SIGN (if is-sign 1 0))
    (M.set-flag vm FLAG_CARRY (if (> result (bit.mask result data-bits)) 1 0))))

;; ── Fetch next instruction byte ────────────────────────────────

(fn fetch-byte [vm]
  (let [byte (or (M.mem-read vm vm.PC) 0)]
    (tset vm :PC (bit.mask (+ vm.PC 1) vm.config.addr-bits))
    byte))

;; ── Fetch a full-width instruction ─────────────────────────────

(fn fetch-instruction [vm]
  (let [config vm.config
        width config.instruction-width
        bytes (math.max 1 (/ width 8))
        val 0]
    (if (== bytes 1)
      (fetch-byte vm)
      (progn
        (for [i 0 (- bytes 1)]
          (let [byte (fetch-byte vm)]
            (set val (bit.bor val (bit.lshift byte (* i 8))))))
        val))))

;; ── Decode an instruction ──────────────────────────────────────

(fn decode [vm raw]
  (let [config vm.config
        width config.instruction-width]
    (if (== width 16)
      ;; 16-bit: 8-bit opcode + 8-bit operand
      (let [op (bit.rshift raw 8)
            operand (bit.band raw 0xff)]
        {:op op :operand operand :raw raw})
      ;; 32-bit: 8-bit opcode + 3x8-bit fields
      (let [op (bit.rshift raw 24)
            rd (bit.band (bit.rshift raw 16) 0xff)
            rs (bit.band (bit.rshift raw 8) 0xff)
            rt (bit.band raw 0xff)]
        {:op op :rd rd :rs rs :rt rt :raw raw}))))

;; ── Execute a single instruction ───────────────────────────────

(fn execute [vm decoded]
  (let [config vm.config
        op decoded.op
        operand decoded.operand
        pc-snapshot vm.PC]
    
    (cond
      ;; ── NOP ──
      (== op 0x00) true
      
      ;; ── LOAD: R[0] = mem[operand] ──
      (== op 0x01)
      (M.reg-write vm 0 (or (M.mem-read vm operand) 0))
      
      ;; ── STORE: mem[operand] = R[0] ──
      (== op 0x02)
      (M.mem-write vm operand (M.reg-read vm 0))
      
      ;; ── PUSH: push R[operand] ──
      (== op 0x03)
      (M.stack-push vm (M.reg-read vm operand))
      
      ;; ── POP: R[operand] = pop() ──
      (== op 0x04)
      (M.reg-write vm operand (M.stack-pop vm))
      
      ;; ── ADD ──
      (== op 0x05)
      (let [b (if (> config.data-bits 8)
                (M.reg-read vm operand)
                operand)
            result (+ (M.reg-read vm 0) b)]
        (M.reg-write vm 0 result)
        (M.update-flags vm result))
      
      ;; ── SUB ──
      (== op 0x06)
      (let [b (if (> config.data-bits 8)
                (M.reg-read vm operand)
                operand)
            result (- (M.reg-read vm 0) b)]
        (M.reg-write vm 0 result)
        (M.update-flags vm result))
      
      ;; ── MUL ──
      (== op 0x07)
      (let [b (if (> config.data-bits 8)
                (M.reg-read vm operand)
                operand)
            result (* (M.reg-read vm 0) b)]
        (M.reg-write vm 0 result)
        (M.update-flags vm result))
      
      ;; ── DIV ──
      (== op 0x08)
      (let [b (if (> config.data-bits 8)
                (M.reg-read vm operand)
                operand)
            result (if (== b 0) 0 (math.floor (/ (M.reg-read vm 0) b)))]
        (M.reg-write vm 0 result)
        (M.update-flags vm result))
      
      ;; ── AND ──
      (== op 0x09)
      (let [b (if (> config.data-bits 8)
                (M.reg-read vm operand)
                operand)
            result (bit.band (M.reg-read vm 0) b)]
        (M.reg-write vm 0 result)
        (M.update-flags vm result))
      
      ;; ── OR ──
      (== op 0x0A)
      (let [b (if (> config.data-bits 8)
                (M.reg-read vm operand)
                operand)
            result (bit.bor (M.reg-read vm 0) b)]
        (M.reg-write vm 0 result)
        (M.update-flags vm result))
      
      ;; ── XOR ──
      (== op 0x0B)
      (let [b (if (> config.data-bits 8)
                (M.reg-read vm operand)
                operand)
            result (bit.bxor (M.reg-read vm 0) b)]
        (M.reg-write vm 0 result)
        (M.update-flags vm result))
      
      ;; ── NOT ──
      (== op 0x0C)
      (let [result (bit.bnot (M.reg-read vm 0))]
        (M.reg-write vm 0 result)
        (M.update-flags vm result))
      
      ;; ── SHL ──
      (== op 0x0D)
      (let [b (if (> config.data-bits 8)
                (M.reg-read vm operand)
                operand)
            result (bit.lshift (M.reg-read vm 0) b)]
        (M.reg-write vm 0 result)
        (M.update-flags vm result))
      
      ;; ── SHR ──
      (== op 0x0E)
      (let [b (if (> config.data-bits 8)
                (M.reg-read vm operand)
                operand)
            result (bit.rshift (M.reg-read vm 0) b)]
        (M.reg-write vm 0 result)
        (M.update-flags vm result))
      
      ;; ── MOV ──
      (== op 0x0F)
      (let [val (if (> config.data-bits 8)
                  (M.reg-read vm operand)
                  operand)]
        (M.reg-write vm 0 val))
      
      ;; ── LIT: R[0] = fetch next byte ──
      (== op 0x10)
      (let [imm (fetch-byte vm)]
        (M.reg-write vm 0 imm))
      
      ;; ── JMP ──
      (== op 0x11)
      (let [target (if (== config.data-bits 8)
                     (fetch-byte vm)
                     operand)]
        (tset vm :PC (bit.mask target config.addr-bits)))
      
      ;; ── JZ ──
      (== op 0x12)
      (when (== (M.get-flag vm FLAG_ZERO) 1)
        (let [target (if (== config.data-bits 8)
                       (fetch-byte vm)
                       operand)]
          (tset vm :PC (bit.mask target config.addr-bits))))
      
      ;; ── JNZ ──
      (== op 0x13)
      (when (== (M.get-flag vm FLAG_ZERO) 0)
        (let [target (if (== config.data-bits 8)
                       (fetch-byte vm)
                       operand)]
          (tset vm :PC (bit.mask target config.addr-bits))))
      
      ;; ── JGT ──
      (== op 0x14)
      (when (and (== (M.get-flag vm FLAG_ZERO) 0)
                 (== (M.get-flag vm FLAG_SIGN) 0))
        (let [target (if (== config.data-bits 8)
                       (fetch-byte vm)
                       operand)]
          (tset vm :PC (bit.mask target config.addr-bits))))
      
      ;; ── JLT ──
      (== op 0x15)
      (when (== (M.get-flag vm FLAG_SIGN) 1)
        (let [target (if (== config.data-bits 8)
                       (fetch-byte vm)
                       operand)]
          (tset vm :PC (bit.mask target config.addr-bits))))
      
      ;; ── CMP ──
      (== op 0x16)
      (let [b (if (> config.data-bits 8)
                (M.reg-read vm operand)
                operand)
            result (- (M.reg-read vm 0) b)]
        (M.update-flags vm result))
      
      ;; ── CALL ──
      (== op 0x17)
      (let [target (if (== config.data-bits 8)
                     (fetch-byte vm)
                     operand)]
        (M.stack-push vm vm.PC)
        (tset vm :PC (bit.mask target config.addr-bits)))
      
      ;; ── RET ──
      (== op 0x18)
      (tset vm :PC (bit.mask (M.stack-pop vm) config.addr-bits))
      
      ;; ── LOADI ──
      (== op 0x19)
      (M.reg-write vm 0 (or (M.mem-read vm (M.reg-read vm operand)) 0))
      
      ;; ── STOREI ──
      (== op 0x1A)
      (M.mem-write vm (M.reg-read vm operand) (M.reg-read vm 0))
      
      ;; ── INC ──
      (== op 0x1B)
      (let [result (+ (M.reg-read vm operand) 1)]
        (M.reg-write vm operand result)
        (M.update-flags vm result))
      
      ;; ── DEC ──
      (== op 0x1C)
      (let [result (- (M.reg-read vm operand) 1)]
        (M.reg-write vm operand result)
        (M.update-flags vm result))
      
      ;; ── HALT ──
      (== op 0xFF)
      (do (tset vm :running false)
          (tset vm :FLAGS (bit.bor vm.FLAGS FLAG_HALT))
          (when vm.on-halt (vm.on-halt vm))
          false)
      
      ;; ── Unknown opcode ──
      true
      (do (table.insert vm.trace 
                       (string.format "Unknown opcode 0x%02x at PC=0x%04x" 
                                     op pc-snapshot))
          true))))

;; ── Step one instruction ──────────────────────────────────────

(fn M.step [vm]
  (when vm.running
    (let [raw (fetch-instruction vm)
          decoded (decode vm raw)
          continue (execute vm decoded)]
      (tset vm :cycles (+ vm.cycles 1))
      (when vm.on-trace (vm.on-trace vm decoded))
      continue)))

;; ── Run until halt or max-cycles ───────────────────────────────

(fn M.run [vm ?max-cycles]
  (let [max (or ?max-cycles 1000000)]
    (tset vm :running true)
    (while (and vm.running (< vm.cycles max))
      (M.step vm))
    vm))

;; ── Load program into memory ───────────────────────────────────

(fn M.load [vm program ?start-addr]
  (let [addr (or ?start-addr 0)]
    (when (< addr vm.config.max-memory)
      (tset vm.rom :start addr)
      (tset vm.rom :size (math.min (length program) 
                                    (- vm.config.max-memory addr)))
      (each [i v (ipairs program)]
        (tset vm.mem (+ addr i) v)))
    vm))

;; ── Get VM state as string ─────────────────────────────────────

(fn M.to-string [vm]
  (let [config vm.config
        lines {}]
    (table.insert lines (string.format "═══ %s ═══" vm.name))
    (table.insert lines (arch.describe config))
    (table.insert lines "")
    (table.insert lines "Registers:")
    (for [i 1 config.registers]
      (when (not= (. vm.R i) 0)
        (table.insert lines 
                     (string.format "  R%-2d = 0x%0" .. (/ config.data-bits 4) "x (%d)" 
                                   i (. vm.R i) (. vm.R i))))))
    (table.insert lines (string.format "  PC   = 0x%04x" vm.PC))
    (table.insert lines (string.format "  SP   = 0x%04x" vm.SP))
    (table.insert lines (string.format "  FLAGS= 0x%02x (Z=%d C=%d S=%d H=%d)"
                                     vm.FLAGS
                                     (M.get-flag vm FLAG_ZERO)
                                     (M.get-flag vm FLAG_CARRY)
                                     (M.get-flag vm FLAG_SIGN)
                                     (M.get-flag vm FLAG_HALT)))
    (table.insert lines (string.format "Cycles: %d" vm.cycles))
    (table.insert lines (string.format "Running: %s" (if vm.running "yes" "no")))
    (table.concat lines "\n")

M.FLAG_ZERO FLAG_ZERO
M.FLAG_CARRY FLAG_CARRY
M.FLAG_OVERFLOW FLAG_OVERFLOW
M.FLAG_SIGN FLAG_SIGN
M.FLAG_HALT FLAG_HALT
M
