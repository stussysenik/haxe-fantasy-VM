;; ──────────────────────────────────────────────────────────────
;; run.fnl — Entry point for running the Fennel VM
;; ──────────────────────────────────────────────────────────────
;; Usage:
;;   fennel run.fml test          → run tests
;;   fennel run.fml repl 8        → start 8-bit REPL
;;   fennel run.fml repl 16       → start 16-bit REPL
;;   fennel run.fml repl 32       → start 32-bit REPL
;;   fennel run.fml repl 64       → start 64-bit REPL
;;   fennel run.fml asm prog.fasl  → assemble a file
;;   fennel run.fml run prog.bin   → run a binary
;; ──────────────────────────────────────────────────────────────

(local vm (require :src.vm))
(local asm (require :src.asm))
(local arch (require :arch.config))
(local test (require :test.test))

;; ── Run tests ──────────────────────────────────────────────────
(fn run-tests []
  (test.run-all))

;; ── Interactive REPL ───────────────────────────────────────────
;; Lets you type instructions and see results interactively.
(fn repl [bit-width]
  (let [config (arch.create (tonumber bit-width))
        v (vm.make config)]
    (print (string.format "\n═══ %s ═══" v.name))
    (print (arch.describe config))
    (print "Type 'help' for commands, 'quit' to exit.\n")
    
    (var running true)
    (while running
      (io.write (string.format "[%s]> " (string.lower v.name)))
      (let [line (io.read)]
        (when line
          (let [trimmed (string.gsub line "^%s*(.-)%s*$" "%1")]
            (cond
              (or (= trimmed "quit") (= trimmed "exit"))
              (set running false)
              
              (= trimmed "help")
              (print (.. "Commands:\n"
                         "  step      — execute one instruction\n"
                         "  run       — run until halt\n"
                         "  reset     — reset VM state\n"
                         "  regs      — show registers\n"
                         "  mem ADDR  — show memory at address\n"
                         "  load HEX  — load hex bytes into memory\n"
                         "  asm TEXT  — assemble and load\n"
                         "  state     — full VM state\n"
                         "  trace     — show execution trace\n"
                         "  quit      — exit REPL"))
              
              (= trimmed "step")
              (if (not v.running)
                (do (tset v :running true)
                    (vm.step v))
                (vm.step v))
              (print (vm.to-string v))
              
              (= trimmed "run")
              (do (tset v :running true)
                  (vm.run v)
                  (print (vm.to-string v)))
              
              (= trimmed "reset")
              (do (vm.reset v)
                  (print "VM reset."))
              
              (= trimmed "regs")
              (do (print "Registers:")
                  (for [i 1 config.registers]
                    (let [val (. v.R i)]
                      (when (not= val 0)
                        (print (string.format "  R%-2d = 0x%0" .. (/ config.data-bits 4) "x" i val))))))
              
              (= trimmed "state")
              (print (vm.to-string v))
              
              (= trimmed "trace")
              (do (print "Trace:")
                  (each [_ t (ipairs v.trace)]
                    (print (string.format "  %s" t))))
              
              (string.match trimmed "^load%s+(.+)")
              (let [hex (string.match trimmed "^load%s+(.+)")
                    bytes []
                    _ (each [h (string.gmatch hex "%x%d+")]
                        (table.insert bytes (tonumber h 16)))]
                (vm.load v bytes)
                (print (string.format "Loaded %d bytes." (length bytes))))
              
              (string.match trimmed "^asm%s+(.+)")
              (let [src (string.match trimmed "^asm%s+(.+)")
                    result (asm.assemble src config.bit-width)]
                (vm.load v result.bytecode)
                (print (string.format "Assembled: %d bytes" result.size)))
              
              (= trimmed "")
              true
              
              true
              (print (string.format "Unknown: %s" trimmed))))))))

;; ── Assemble a file ────────────────────────────────────────────
(fn assemble-file [filename]
  (let [f (io.open filename :r)]
    (if (not f)
      (print (string.format "Error: cannot open %s" filename))
      (let [src (f:read "*a")
            _ (f:close)
            ;; Auto-detect bit-width from filename or default to 16
            bit-width (if (string.match filename "8") 8
                       (if (string.match filename "32") 32
                       (if (string.match filename "64") 64
                       16)))
            result (asm.assemble src bit-width)]
        (print (string.format "Assembled %d bytes (%d labels)" 
                             result.size 
                             (length result.labels)))
        (each [name addr (pairs result.labels)]
          (print (string.format "  %s = 0x%04x" name addr)))
        (print "\nBytecode:")
        (print (asm.disasm result.bytecode bit-width))))))

;; ── Run a binary file ──────────────────────────────────────────
(fn run-file [filename bit-width]
  (let [f (io.open filename :rb")
        config (arch.create (tonumber (or bit-width 16)))
        v (vm.make config)]
    (if (not f)
      (print (string.format "Error: cannot open %s" filename))
      (let [data (f:read "*a")
            _ (f:close)
            bytes (icollect [i 1 (length data)] (string.byte data i))]
        (vm.load v bytes)
        (print (vm.to-string v))
        (print "\nRunning...")
        (vm.run v)
        (print "\nResult:")
        (print (vm.to-string v))))))

;; ── Main dispatch ──────────────────────────────────────────────
(fn main [args]
  (let [cmd (. args 1)]
    (cond
      (or (= cmd "test") (= cmd "tests"))
      (run-tests)
      
      (= cmd "repl")
      (repl (or (. args 2) 16))
      
      (= cmd "asm")
      (assemble-file (. args 2))
      
      (= cmd "run")
      (run-file (. args 2) (. args 3))
      
      true
      (do (print "Fantasy VM — All bit-widths supported")
          (print "")
          (print "Usage: fennel run.fnl <command> [args]"
                 "\n"
                 "\nCommands:"
                 "\n  test           Run test suite"
                 "\n  repl [8|16|32|64]  Start interactive REPL"
                 "\n  asm FILE       Assemble a file"
                 "\n  run FILE [BW]  Run a binary file")))))

;; If run as script
(when (not= (getenv "FENNEL_VM_LIBRARY"))
  (main arg))
