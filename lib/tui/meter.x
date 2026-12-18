; # x-lib-tui -- terminal widgets
;
; ## tui/meter.x -- how much of a total, as a bar
;
; @author [Jon Ruttan](jonruttan@gmail.com)
; @copyright 2026 Jon Ruttan
; @license MIT No Attribution (MIT-0)
;
; A meter shows amounts of a total, all integers.  PARTS is a list of
; (AMOUNT STYLE): each part is drawn after the one before it, in its own
; style, and what the parts leave of the total is the track, in the meter's
; style.  Amounts past the total are cut at it, and a total under one
; draws only the track.
;
; (Meter bar) is one row.  Its kind is block, solid cells in a part's
; foreground colour, or ascii, a | a cell as htop draws one.  A block bar
; of one part ends in an eighth of a cell, U+258F to U+2589, so it moves
; smoothly; with more parts each takes whole cells, the boundaries rounded
; down.  (Meter column) is one cell wide and filled from the bottom the
; same way, with U+2581 to U+2587.  (Meter gauge) is htop's row: a label,
; the bar in brackets, and a text over the bar's end, each of its cells in
; the style of the bar's cell under it.

(module tui/meter)
(import x/type/class)
(import x/tui/style)
(import x/tui/width text-width text-cut text-cut-start text-pad)
(import tui/tile Tile tile-line-width)

(import x/core/doors int* int+ int- int/ int% int< int=)
(def %mt-cvt (prim-ref (lit convert) (lit to)))
(def %mt-string (Type named STRING))
(def %mt-num (fn (_ n) (%mt-cvt n %mt-string 10)))

(def %mt-across (list "▏" "▎" "▍" "▌" "▋" "▊" "▉"))
(def %mt-up (list "▁" "▂" "▃" "▄" "▅" "▆" "▇"))
(def %mt-nth (fn (self l k) (match ((int= k 0) (first l)) (#t (self (rest l) (int- k 1))))))
(def %mt-append (fn (self a b) (match ((eq? a ()) b) (#t (pair (first a) (self (rest a) b))))))
(def %mt-times (fn (self s n) (match ((int< n 1) "") (#t (%str-concat (list s (self s (int- n 1))))))))
(def %mt-run (fn (_ s n style) (match ((int< n 1) ()) (#t (list (list (%mt-times s n) style))))))
(def %mt-amount (fn (_ part) (first part)))
(def %mt-style (fn (_ part) (first (rest part))))
; A part's foreground on the track's background: the style of a cell a
; part fills in part.
(def %mt-edge (fn (_ part-style style) (Style make () (Style fg part-style) (Style bg style))))
; AMOUNT of TOTAL as a count of N, between 0 and N.
(def %mt-share
  (fn (_ amount total n)
    (match ((int< total 1) 0)
           ((int< amount 0) 0)
           ((int< total amount) n)
           (#t (int/ (int* amount n) total)))))
; Each part's cells of N, the boundaries between parts rounded down: a
; list of (CELLS STYLE).
(def %mt-cells
  (fn (_ parts total n)
    ((fn (go ps sum before)
       (match ((eq? ps ()) ())
              (#t ((fn (_ end) (pair (list (int- end before) (%mt-style (first ps))) (go (rest ps) (int+ sum (%mt-amount (first ps))) end)))
                   (%mt-share (int+ sum (%mt-amount (first ps))) total n)))))
     parts 0 0)))
(def %mt-used (fn (self cells) (match ((eq? cells ()) 0) (#t (int+ (first (first cells)) (self (rest cells)))))))
(def %mt-one? (fn (_ parts) (match ((eq? parts ()) #f) (#t (eq? (rest parts) ())))))

; --- across ----------------------------------------------------------------
; One part's row in eighths of a cell: whole cells, the part of one, the
; track.
(def %mt-smooth
  (fn (_ w total part style)
    ((fn (_ e)
       ((fn (_ whole part-of)
          (%mt-append (%mt-run "█" whole (%mt-style part))
            (match ((int< 0 part-of)
                     (pair (list (%mt-nth %mt-across (int- part-of 1)) (%mt-edge (%mt-style part) style))
                           (%mt-run " " (int- (int- w whole) 1) style)))
                   (#t (%mt-run " " (int- w whole) style)))))
        (int/ e 8) (int% e 8)))
     (%mt-share (%mt-amount part) total (int* w 8)))))
(def %mt-whole
  (fn (_ w total parts glyph style)
    ((fn (_ cells)
       (%mt-append
         ((fn (go cs) (match ((eq? cs ()) ()) (#t (%mt-append (%mt-run glyph (first (first cs)) (first (rest (first cs)))) (go (rest cs))))))
          cells)
         (%mt-run " " (int- w (%mt-used cells)) style)))
     (%mt-cells parts total w))))
(def %mt-bar-line
  (fn (_ w total parts kind style)
    (match ((int< w 1) ())
           ((eq? kind (lit ascii)) (%mt-whole w total parts "|" style))
           ((eq? kind (lit block))
             (match ((%mt-one? parts) (%mt-smooth w total (first parts) style))
                    (#t (%mt-whole w total parts "█" style))))
           (#t (Err raise (lit value) "Meter: a kind is block or ascii" kind)))))
; RUNS of a bar from cell POS, with SHOWN, TW cells wide, laid over its
; cells from AT: each of its cells in the style of the bar's cell under it.
(def %mt-over
  (fn (self runs pos at shown tw)
    (match ((eq? runs ()) ())
           (#t ((fn (_ r end)
                  (match ((int< at end)
                           ((fn (_ from)
                              (%mt-append
                                (match ((int< pos from) (list (list (text-cut (first r) (int- from pos)) (first (rest r)))))
                                       (#t ()))
                                (pair (list (text-pad (text-cut-start shown (int- tw (int- from at))) (int- end from) (lit left))
                                            (first (rest r)))
                                      (self (rest runs) end at shown tw))))
                            (match ((int< pos at) at) (#t pos))))
                         (#t (pair r (self (rest runs) end at shown tw)))))
                (first runs) (int+ pos (text-width (first (first runs)))))))))
; A label as runs: text in STYLE, or runs as they are.
(def %mt-label (fn (_ label style) (match ((str? label) (list (list label style))) (#t label))))
(def %mt-label-width (fn (_ label) (match ((str? label) (text-width label)) (#t (tile-line-width label)))))
(def %mt-gauge
  (fn (_ w label total parts text kind style)
    ((fn (_ inner)
       (Tile size
         (Tile lines
           (list
             (match ((int< inner 1) (%mt-label label style))
                    (#t ((fn (_ shown)
                           (%mt-append (%mt-label label style)
                             (pair (list "[" style)
                               (%mt-append (%mt-over (%mt-bar-line inner total parts kind style) 0
                                                     (int- inner (text-width shown)) shown (text-width shown))
                                 (list (list "]" style))))))
                         (text-cut text inner))))))
         w 1 (lit left) (lit top)))
     (int- (int- w (%mt-label-width label)) 2))))

; --- up --------------------------------------------------------------------
; Row B from the bottom of one part's column filled to E eighths.
(def %mt-up-cell
  (fn (_ b e part-style style)
    ((fn (_ over)
       (match ((int< over 1) (list " " style))
              ((int< over 8) (list (%mt-nth %mt-up (int- over 1)) (%mt-edge part-style style)))
              (#t (list "█" part-style))))
     (int- e (int* b 8)))))
; The style of row B from the bottom among CELLS, or nil past them.
(def %mt-row-style
  (fn (self cells b)
    (match ((eq? cells ()) ())
           ((int< b (first (first cells))) (first (rest (first cells))))
           (#t (self (rest cells) (int- b (first (first cells))))))))
(def %mt-column
  (fn (_ h total parts style)
    (def one (%mt-one? parts))
    (def e (match (one (%mt-share (%mt-amount (first parts)) total (int* h 8))) (#t 0)))
    (def cells (match (one ()) (#t (%mt-cells parts total h))))
    ((fn (go b)
       (match ((int< b 0) ())
              (#t (pair (list (match (one (%mt-up-cell b e (%mt-style (first parts)) style))
                                     (#t ((fn (_ s) (match ((eq? s ()) (list " " style)) (#t (list "█" s))))
                                          (%mt-row-style cells b)))))
                        (go (int- b 1))))))
     (int- h 1))))

(def-class Meter ()
  (doc "How much of a total, as a bar across, a column up, or htop's labelled row; each a tile (tui/tile). Amounts and totals are integers."
    (example "(Tile string (Meter bar 8 4 '((2 0)) 'ascii 0))" "\"||||    \"")
    (see bar) (see gauge) (see column) (see percent))
  (static
    (method bar (self (param w INTEGER "Cells") (param total INTEGER "The whole")
                      (param parts LIST "(AMOUNT STYLE) parts, drawn one after another")
                      (param kind SYMBOL "block or ascii") (param style INTEGER "Style (x/tui/style) of the track"))
      (doc "A row W cells wide: each of PARTS its share of TOTAL in its own style, the rest the track in STYLE. A block bar of one part ends in an eighth of a cell; with more parts, and in ascii, a part takes whole cells. Raises a label 'value for another kind."
        (returns LIST "A tile one line high")
        (example "(Tile string (Meter bar 8 4 '((1 0) (2 0)) 'ascii 0))" "\"||||||  \"")
        (example "(Tile string (Meter bar 4 16 '((9 0)) 'block 0))" "\"██▎ \""))
      (list w (list (%mt-bar-line w total parts kind style))))
    (method gauge (self (param w INTEGER "Cells") (param label ANY "The label before the bar: text, or a line of (TEXT STYLE) runs")
                        (param total INTEGER "The whole") (param parts LIST "(AMOUNT STYLE) parts")
                        (param text STRING "Text over the bar's end, \"\" for none")
                        (param kind SYMBOL "block or ascii")
                        (param style INTEGER "Style of a text label, the brackets and the track"))
      (doc "htop's row, W cells wide: LABEL, then the bar of PARTS of TOTAL between brackets, TEXT over the bar's end. A cell of TEXT over a part takes the part's style, over the track STYLE. With no room for a bar, LABEL alone, cut at W."
        (returns LIST "A tile one line high")
        (example "(Tile string (Meter gauge 14 \"CPU\" 100 '((50 0)) \"50%\" 'ascii 0))" "\"CPU[||||  50%]\"")
        (example "(Tile string (Meter gauge 10 '((\"M\" 0) (\"em\" 0)) 100 '((50 0)) \"\" 'ascii 0))" "\"Mem[||   ]\""))
      (%mt-gauge w label total parts text kind style))
    (method column (self (param h INTEGER "Lines") (param total INTEGER "The whole")
                         (param parts LIST "(AMOUNT STYLE) parts, drawn from the bottom up")
                         (param style INTEGER "Style (x/tui/style) of the track"))
      (doc "A column one cell wide and H lines tall, filled from the bottom: each of PARTS its share of TOTAL in its own style. One part ends in an eighth of a cell; more take whole cells."
        (returns LIST "A tile one cell wide")
        (example "(Tile string (Meter column 2 16 '((10 0)) 0))" "\"▂\\n█\""))
      (list 1 (%mt-column h total parts style)))
    (method percent (self (param amount INTEGER "The amount") (param total INTEGER "The whole"))
      (doc "AMOUNT of TOTAL as a whole percentage, rounded down, between 0% and 100%; 0% for a total under one."
        (returns STRING "Digits and a percent sign")
        (example "(Meter percent 5 12)" "\"41%\"")
        (example "(Meter percent 9 0)" "\"0%\""))
      (%str-concat (list (%mt-num (%mt-share amount total 100)) "%")))))

(provide tui/meter Meter)
