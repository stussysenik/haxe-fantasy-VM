;; ──────────────────────────────────────────────────────────────
;; src/asm.fnl — Assembler for all bit-widths
;; ──────────────────────────────────────────────────────────────

(local M {})
(local bit (require :src.bit-utils))

;; ── Mnemonic → opcode table ────────────────────────────────────

(local opcode-map
  {:NOP 0x00 :LOAD 0x01 :STORE 0x02 :PUSH 0x03
   :POP 0x04 :ADD 0x05 :SUB 0x06 :MUL 0x07
   :DIV 0x08 :AND 0x09 :OR 0x0A :XOR 0x0B
   :NOT 0x0C :SHL 0x0D :SHR 0x0E :MOV 0x0F
   :LIT 0x10 :JMP 0x11 :JZ 0x12 :JNZ 0x13
   :JGT 0x14 :JLT 0x15 :CMP 0x16 :CALL 0x17
   :RET 0x18 :LOADI 0x19 :STOREI 0x1A :INC 0x1B
   :DEC 0x1C :MOD 0x1D :JGE 0x1E :JLE 0x1F
   :MULU 0x20 :DIVU 0x21 :ADDF 0x22 :SUBF 0x23
   :MULF 0x24 :DIVF 0x25 :HALT 0xFF})

;; Reverse map for disassembly
(local name-map {})
(each [name idx (pairs opcode-map)]
  (tset name-map idx name))

;; ── Parse a single operand ─────────────────────────────────────

(fn parse-operand [op-str labels]
  (let [s (string.upper (string.gsub op-str "^%s*(.-)%s*$" "%1"))]
    (cond
      (string.match s "^0[xX](%x+)$")
      (tonumber (string.match s "^0[xX](%x+)$") 16)
      
      (string.match s "^0[bB]([01]+)$")
      (tonumber (string.match s "^0[bB]([01]+)$") 2)
      
      (string.match s "^R(%d+)$")
      (let [n (tonumber (string.match s "^R(%d+)$"))]
        (if (and n (< n 32)) n (error (.. "Bad register: " s))))
      
      (string.match s "^'(.)'$")
      (string.byte (string.match s "^'(.)'$"))
      
      (tonumber s)
      (tonumber s)
      
      labels
      (let [addr (. labels s))]
        (if addr addr (error (.. "Unknown label: " s))))
      
      true
      (error (.. "Cannot parse operand: " s)))))

;; ── Tokenize a line ────────────────────────────────────────────

(fn tokenize-line [line line-num]
  (let [raw line
        code (string.gsub line ";.*" "")
        trimmed (string.gsub code "^%s*(.-)%s*$" "%1")
        label (string.match trimmed "^([_%a][_%w]*):")
        rest (if label 
               (string.gsub trimmed "^([_%a][_%w]*):%s*" "")
               trimmed)
        instr-match (string.match rest "^(%a+)")
        operands-str (if instr-match
                       (string.gsub rest "^%a+%s*" "")
                       "")
        operands (if (= operands-str "")
                    {}
                    (let [parts {}]
                      (each [part (string.gmatch operands-str "[^,]+")]
                        (table.insert parts part))
                      parts))]
    {:label label
     :instr instr-match
     :operands operands
     :line-num line-num
     :raw raw}))

;; ── First pass: collect labels ─────────────────────────────────

(fn first-pass [lines]
  (let [labels {}
        tokens {}
        addr 0]
    (each [i line (ipairs lines)]
      (let [tok (tokenize-line line i)
            instr-size (if tok.instr
                         (let [op (string.upper tok.instr)]
                           (case op
                             "LIT" 2 "JMP" 2 "JZ" 2 "JNZ" 2
                             "JGT" 2 "JLT" 2 "JGE" 2 "JLE" 2
                             "CALL" 2 "LOAD" 2 "STORE" 2
                             "LOADI" 2 "STOREI" 2 "PUSH" 2 "POP" 2
                             "CMP" 2 "INC" 2 "DEC" 2
                             "HALT" 1 "NOP" 1 "RET" 1
                             2))
                         0)]
        (when tok.label
          (tset labels (string.upper tok.label) addr))
        (set addr (+ addr instr-size))
        (tset tokens i tok)))
    {:labels labels :tokens tokens}))

;; ── Second pass: generate bytecode ─────────────────────────────

(fn second-pass [tokens labels arch-width]
  (let [bytecode {}]
    (each [_ tok (ipairs tokens)]
      (when tok.instr
        (let [mnem (string.upper (string.gsub tok.instr "^%s*(.-)%s*$" "%1"))
              op (or (. opcode-map mnem)
                     (error (string.format "Line %d: unknown instruction '%s'"
                                           tok.line-num tok.instr)))
              ops tok.operands]
          (table.insert bytecode op)
          (cond
            (or (= op 0x00) (= op 0x04) (= op 0x18) (= op 0xFF))
            true
            
            (or (= op 0x11) (= op 0x12) (= op 0x13)
                (= op 0x14) (= op 0x15) (= op 0x1E) (= op 0x1F)
                (= op 0x17))
            (let [target (parse-operand (. ops 1) labels)]
              (table.insert bytecode (bit.mask target 0xff))
              (when (> arch-width 8)
                (table.insert bytecode (bit.mask (bit.rshift target 8) 0xff))))
            
            (== op 0x10)
            (table.insert bytecode (bit.mask (parse-operand (. ops 1) labels) 0xff))
            
            (or (= op 0x01) (= op 0x02) (= op 0x19) (= op 0x1A))
            (table.insert bytecode (bit.mask (parse-operand (. ops 1) labels) 0xff))
            
            (or (= op 0x03) (= op 0x1B) (= op 0x1C))
            (table.insert bytecode (bit.mask (parse-operand (. ops 1) labels) 0xff))
            
            (== op 0x16)
            (table.insert bytecode (bit.mask (parse-operand (. ops 1) labels) 0xff))
            
            true
            (when (> (length ops) 0)
              (table.insert bytecode (bit.mask (parse-operand (. ops 1) labels) 0xff)))))))
    bytecode))

;; ── Assemble source string to bytecode ─────────────────────────

(fn M.assemble [source arch-width]
  (let [lines (icollect [l (string.gmatch source "[^\n]+")] l)
        {:labels tokens} (first-pass lines)
        bytecode (second-pass tokens labels arch-width)]
    {:bytecode bytecode
     :labels labels
     :size (length bytecode)}))

;; ── Disassemble bytecode to source ─────────────────────────────

(fn M.disasm [bytecode arch-width]
  (let [lines {}
        pc 0]
    (while (< pc (length bytecode))
      (let [op (. bytecode (+ pc 1))
            name (or (. name-map op) (string.format "DB 0x%02x" op))]
        (cond
          (or (= op 0x00) (= op 0x04) (= op 0x18) (= op 0xFF))
          (do (table.insert lines (string.format "%04x:  %s" pc name)))
          
          (or (= op 0x11) (= op 0x12) (= op 0x13)
              (= op 0x14) (= op 0x15) (= op 0x1E) (= op 0x1F)
              (= op 0x17) (= op 0x10) (= op 0x01) (= op 0x02)
              (= op 0x19) (= op 0x1A))
          (let [arg (. bytecode (+ pc 2))]
            (table.insert lines (string.format "%04x:  %s 0x%02x" pc name arg))))
          
          true
          (let [arg (. bytecode (+ pc 2))]
            (table.insert lines (string.format "%04x:  %s R%d" pc name arg)))))
        (set pc (+ pc (if (or (= op 0x00) (= op 0x04) (= op 0x18) (= op 0xFF))
                        1
                        2)))))
    (table.concat lines "\n")))

M.opcode-map opcode-map
M.name-map name-map
M
