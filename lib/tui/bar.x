; # x-lib-tui -- terminal widgets
;
; ## tui/bar.x -- one row across: a status line, a title bar, a key strip
;
; @author [Jon Ruttan](jonruttan@gmail.com)
; @copyright 2026 Jon Ruttan
; @license MIT No Attribution (MIT-0)
;
; A bar is a tile (tui/tile) one line high.  (Bar line) has three parts,
; one at the start, one in the middle and one at the end, each a text, a
; list of (TEXT STYLE) runs, or nil for none.  When they do not all fit,
; the end part is kept, the start part is cut with an ellipsis, and the
; middle part is dropped: the end is where an application keeps what must
; stay in view, a position or a count.  A cell parts two parts that meet.
;
; (Bar keys) is a strip of keys and what they do, as many whole pairs as
; fit; (Bar strip) is htop's, a key and its label with nothing between.

(module tui/bar)
(import x/type/class)
(import tui/tile tile-line-width tile-line-take tile-line-fill)

(import x/core/doors int+ int- int/ int< str-byte-len)

(def %br-append (fn (self a b) (match ((eq? a ()) b) (#t (pair (first a) (self (rest a) b))))))
; A part as a line: nil none, a text one run in STYLE, runs as they are.
(def %br-part
  (fn (_ part style)
    (match ((eq? part ()) ())
           ((str? part) (match ((int< 0 (str-byte-len part)) (list (list part style))) (#t ())))
           (#t part))))
; LINE in at most W cells, an ellipsis in STYLE for what is cut.
(def %br-elide
  (fn (_ line w style)
    (match ((int< w 1) ())
           ((int< w (tile-line-width line)) (%br-append (tile-line-take line (int- w 1)) (list (list "…" style))))
           (#t line))))
(def %br-line
  (fn (_ w left centre right style)
    (def r (tile-line-take (%br-part right style) w))
    (def rw (tile-line-width r))
    ; What the start part may take: the row less the end part and a cell
    ; between them.
    (def room (match ((int< 0 rw) (int- (int- w rw) 1)) (#t w)))
    (def l (%br-elide (%br-part left style) room style))
    (def lw (tile-line-width l))
    (def c (%br-part centre style))
    (def cw (tile-line-width c))
    (def at (int/ (int- w cw) 2))
    ; The middle part is shown where a cell is left either side of it.
    (def lo (match ((int< 0 lw) (int+ lw 1)) (#t 0)))
    (def hi (match ((int< 0 rw) (int- (int- w rw) 1)) (#t w)))
    (def shown (match ((int< cw 1) #f) ((int< at lo) #f) ((int< hi (int+ at cw)) #f) (#t #t)))
    (list w
      (list
        (match
          (shown
            (%br-append l
              (%br-append (tile-line-fill (int- at lw) style)
                (%br-append c
                  (%br-append (tile-line-fill (int- (int- w rw) (int+ at cw)) style) r)))))
          (#t (%br-append l (%br-append (tile-line-fill (int- (int- w rw) lw) style) r))))))))
; A pair's runs, SEP between the key and what it does.
(def %br-pair
  (fn (_ p key-style label-style sep)
    (list (list (first p) key-style) (list (%str-concat (list sep (first (rest p)))) label-style))))
; As many whole pairs as fit in W, SEP in each and BETWEEN cells between.
(def %br-keys
  (fn (_ w pairs key-style label-style sep between)
    ((fn (go ps line used)
       (match
         ((eq? ps ()) (list w (list (%br-append line (tile-line-fill (int- w used) label-style)))))
         (#t ((fn (_ runs gap)
                ((fn (_ n)
                   (match ((int< w (int+ used n)) (go () line used))
                          (#t (go (rest ps)
                                  (%br-append line (%br-append (tile-line-fill gap label-style) runs))
                                  (int+ used n)))))
                 (int+ gap (tile-line-width runs))))
              (%br-pair (first ps) key-style label-style sep)
              (match ((int< 0 used) between) (#t 0))))))
     pairs () 0)))

(def-class Bar ()
  (doc "One row across: a line with a start, a middle and an end, or a strip of keys and what they do. Each answers a tile (tui/tile) one line high."
    (example "(Tile string (Bar line 12 \"a\" () \"z\" 0))" "\"a          z\"")
    (see line) (see keys) (see strip))
  (static
    (method line (self (param w INTEGER "Cells") (param left ANY "The start part: text, (TEXT STYLE) runs, or nil")
                       (param centre ANY "The middle part") (param right ANY "The end part")
                       (param style INTEGER "Style (x/tui/style) of a text part and of the cells between"))
      (doc "A row W cells wide: LEFT at its start, CENTRE in its middle, RIGHT at its end. When they do not fit, RIGHT is kept, LEFT is cut with an ellipsis, and CENTRE is dropped."
        (returns LIST "A tile one line high")
        (example "(Tile string (Bar line 11 \"ab\" \"mid\" \"yz\" 0))" "\"ab  mid  yz\"")
        (example "(Tile string (Bar line 8 \"a long name\" \"mid\" \"3/9\" 0))" "\"a l… 3/9\""))
      (%br-line w left centre right style))
    (method keys (self (param w INTEGER "Cells") (param pairs LIST "(KEY LABEL) pairs of text")
                       (param key-style INTEGER "Style (x/tui/style) of a key")
                       (param label-style INTEGER "Style of what a key does, and of the cells between"))
      (doc "A strip W cells wide of keys and what they do, two cells between pairs: as many whole pairs as fit, from the first."
        (returns LIST "A tile one line high")
        (example "(Tile string (Bar keys 16 '((\"q\" \"quit\") (\"?\" \"help\")) 0 0))" "\"q quit  ? help  \"")
        (example "(Tile string (Bar keys 10 '((\"q\" \"quit\") (\"?\" \"help\")) 0 0))" "\"q quit    \""))
      (%br-keys w pairs key-style label-style " " 2))
    (method strip (self (param w INTEGER "Cells") (param pairs LIST "(KEY LABEL) pairs of text")
                        (param key-style INTEGER "Style (x/tui/style) of a key")
                        (param label-style INTEGER "Style of what a key does, and of the cells after the pairs"))
      (doc "htop's strip, W cells wide: each key then what it does, with nothing between them or between pairs; a label's own spaces part one pair from the next. As many whole pairs as fit, from the first."
        (returns LIST "A tile one line high")
        (example "(Tile string (Bar strip 18 '((\"F1\" \"Help  \") (\"F3\" \"Search\")) 0 0))" "\"F1Help  F3Search  \"")
        (example "(Tile string (Bar strip 12 '((\"F1\" \"Help  \") (\"F3\" \"Search\")) 0 0))" "\"F1Help      \""))
      (%br-keys w pairs key-style label-style "" 0))))

(provide tui/bar Bar)
