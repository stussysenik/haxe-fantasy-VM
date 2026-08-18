;; ──────────────────────────────────────────────────────────────
;; src/bit_utils.fnl — Portable Bitwise Operations
;; ──────────────────────────────────────────────────────────────

(local M {})

;; Detect available bit library
(local bit (or (and (not (= :function (type (and bit32 bit32.band)))) bit32)
              (and (not (= :function (type (and bit bit.band)))) bit)
              nil))

;; Pure Lua fallback for 32-bit bitwise operations
(fn pure-bor [a b]
  (let [p 1 r 0]
    (for [i 0 31]
      (let [ra (% a 2) rb (% b 2)
            _ (set a (math.floor (/ a 2)))
            _ (set b (math.floor (/ b 2)))]
        (when (or (= ra 1) (= rb 1))
          (set r (+ r p))))
      (set p (* p 2)))
    r))

(fn pure-band [a b]
  (let [p 1 r 0]
    (for [i 0 31]
      (let [ra (% a 2) rb (% b 2)
            _ (set a (math.floor (/ a 2)))
            _ (set b (math.floor (/ b 2)))]
        (when (and (= ra 1) (= rb 1))
          (set r (+ r p))))
      (set p (* p 2)))
    r))

(fn pure-bxor [a b]
  (let [p 1 r 0]
    (for [i 0 31]
      (let [ra (% a 2) rb (% b 2)
            _ (set a (math.floor (/ a 2)))
            _ (set b (math.floor (/ b 2)))]
        (when (~= ra rb)
          (set r (+ r p))))
      (set p (* p 2)))
    r))

(fn pure-lshift [a n]
  (let [r a]
    (for [i 1 n] (set r (* r 2)))
    r))

(fn pure-rshift [a n]
  (let [r a]
    (for [i 1 n] (set r (math.floor (/ r 2))))
    r))

(fn pure-not [a]
  (- -1 a))

;; Native wrappers
(fn M.band [a b] (if bit (bit.band a b) (pure-band a b)))
(fn M.bor  [a b] (if bit (bit.bor  a b) (pure-bor  a b)))
(fn M.bxor [a b] (if bit (bit.bxor a b) (pure-bxor a b)))
(fn M.bnot [a]   (if bit (bit.bnot a)   (pure-not a)))
(fn M.lshift [a n] (if bit (bit.lshift a n) (pure-lshift a n)))
(fn M.rshift [a n] (if bit (bit.rshift a n) (pure-rshift a n)))

;; ── Mask value to n bits ────────────────────────────────────────
(fn M.mask [val bits]
  (M.band val (- (M.lshift 1 bits) 1)))

;; ── Sign extend from n bits to full integer ─────────────────────
(fn M.sign-extend [val bits]
  (let [msb (M.lshift 1 (- bits 1))]
    (if (== (M.band val msb) 0)
      val
      (M.bor val (- 0 (M.lshift 1 bits))))))

;; ── Get bit at position ─────────────────────────────────────────
(fn M.get-bit [val pos]
  (if (== (M.band val (M.lshift 1 pos)) 0) 0 1))

;; ── Set bit at position ─────────────────────────────────────────
(fn M.set-bit [val pos bit]
  (if (== bit 0)
    (M.band val (M.bnot (M.lshift 1 pos)))
    (M.bor val (M.lshift 1 pos))))

M.has-native-bit? (not= nil bit)
M
