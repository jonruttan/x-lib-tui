; # x-lib-tui -- terminal widgets
;
; ## tui/border.x -- the glyphs a border is drawn with
;
; @author [Jon Ruttan](jonruttan@gmail.com)
; @copyright 2026 Jon Ruttan
; @license MIT No Attribution (MIT-0)
;
; A border is eight glyphs, each one cell wide: the top-left corner, the
; top edge, the top-right corner, the left edge, the right edge, the
; bottom-left corner, the bottom edge and the bottom-right corner.  The
; kinds are Lip Gloss's: normal, rounded, thick, double and hidden (spaces),
; with ascii for a terminal that has no box-drawing characters.

(module tui/border)
(import x/type/class)

(def %bd-kinds
  (list (pair (lit normal)  (list "┌" "─" "┐" "│" "│" "└" "─" "┘"))
        (pair (lit rounded) (list "╭" "─" "╮" "│" "│" "╰" "─" "╯"))
        (pair (lit thick)   (list "┏" "━" "┓" "┃" "┃" "┗" "━" "┛"))
        (pair (lit double)  (list "╔" "═" "╗" "║" "║" "╚" "═" "╝"))
        (pair (lit hidden)  (list " " " " " " " " " " " " " " " "))
        (pair (lit ascii)   (list "+" "-" "+" "|" "|" "+" "-" "+"))))
(def %bd-find
  (fn (self kind l)
    (match ((eq? l ()) (Err raise (lit value) "Border: no such kind" kind))
           ((eq? (first (first l)) kind) (rest (first l)))
           (#t (self kind (rest l))))))
(def %bd-names (fn (self l) (match ((eq? l ()) ()) (#t (pair (first (first l)) (self (rest l)))))))
(def border-glyphs (fn (_ kind) (%bd-find kind %bd-kinds)))
; Where lines inside a border meet it or each other: down from the top,
; up from the bottom, in from the left, in from the right, and crossing.
(def %bd-joins
  (list (pair (lit normal)  (list "┬" "┴" "├" "┤" "┼"))
        (pair (lit rounded) (list "┬" "┴" "├" "┤" "┼"))
        (pair (lit thick)   (list "┳" "┻" "┣" "┫" "╋"))
        (pair (lit double)  (list "╦" "╩" "╠" "╣" "╬"))
        (pair (lit hidden)  (list " " " " " " " " " "))
        (pair (lit ascii)   (list "+" "+" "+" "+" "+"))))
(def border-joins (fn (_ kind) (%bd-find kind %bd-joins)))

(def-class Border ()
  (doc "The glyphs a border is drawn with, by kind."
    (example "(first (Border named 'ascii))" "\"+\"")
    (see named) (see kinds))
  (static
    (method named (self (param kind SYMBOL "A kind from (Border kinds)"))
      (doc "KIND's eight glyphs, each one cell wide: top-left, top, top-right, left, right, bottom-left, bottom, bottom-right. Raises a label 'value for a kind there is not."
        (returns LIST "Eight strings")
        (example "(Border named 'ascii)" "(\"+\" \"-\" \"+\" \"|\" \"|\" \"+\" \"-\" \"+\")"))
      (border-glyphs kind))
    (method joins (self (param kind SYMBOL "A kind from (Border kinds)"))
      (doc "KIND's five glyphs where lines inside a border meet it or each other, each one cell wide: down from the top, up from the bottom, in from the left, in from the right, and crossing. Raises a label 'value for a kind there is not."
        (returns LIST "Five strings")
        (example "(Border joins 'rounded)" "(\"┬\" \"┴\" \"├\" \"┤\" \"┼\")"))
      (border-joins kind))
    (method kinds (self)
      (doc "The kinds of border there are."
        (returns LIST "Symbols")
        (example "(Border kinds)" "('normal 'rounded 'thick 'double 'hidden 'ascii)"))
      (%bd-names %bd-kinds))))

(provide tui/border Border border-glyphs border-joins)
