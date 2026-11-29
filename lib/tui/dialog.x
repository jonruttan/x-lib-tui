; # x-lib-tui -- terminal widgets
;
; ## tui/dialog.x -- a box of text over the screen, answered by a key
;
; @author [Jon Ruttan](jonruttan@gmail.com)
; @copyright 2026 Jon Ruttan
; @license MIT No Attribution (MIT-0)
;
; A dialog holds a title, lines of text, choices, each (KEY LABEL VALUE),
; and which choice is selected; with no choices any key closes it.  It
; holds no screen and reads no key: the application hands each key to
; (Dialog key), which answers nil while the dialog stays open and the
; answer when it closes, and draws the dialog over its own screen with
; (Dialog draw).
;
; A key is one as x/repl/term's (Term key) answers it and as editor/line
; takes it: a symbol naming a key, or a string of the text typed.  A
; choice's KEY is such a string.  enter answers the selected choice; left
; and right move the selection and stop at the ends, complete (Tab) moves
; it on and around; escape, interrupt and abort cancel.

(module tui/dialog)
(import x/type/class)
(import x/type/vector)
(import x/tui/style)
(import x/tui/screen Screen)
(import tui/tile Tile)

(import x/core/doors int+ int- int/ int< int= obj-make obj-ref obj-set! str-byte-len)
(def %dg-vector ((prim-ref (lit type) (lit of)) (Vector make 0 ())))
(def %dg-selected-style (Style make (lit (reverse)) () ()))

; A dialog is a vector: 0 title, 1 lines, 2 choices, 3 the selected
; choice's index.
(def %dg-get (fn (_ d k) (obj-ref d (int+ k 1))))
(def %dg-put! (fn (_ d k x) (obj-set! d (int+ k 1) x)))
(def %dg-new
  (fn (_ title lines choices)
    (def d (obj-make %dg-vector 5))
    (obj-set! d 0 4)
    (%dg-put! d 0 title) (%dg-put! d 1 lines) (%dg-put! d 2 choices) (%dg-put! d 3 0)
    d))
(def %dg-nth (fn (self l k) (match ((int= k 0) (first l)) (#t (self (rest l) (int- k 1))))))
(def %dg-value (fn (_ choice) (first (rest (rest choice)))))
(def %dg-join
  (fn (self l sep) (match ((eq? l ()) "") ((eq? (rest l) ()) (first l)) (#t (%str-concat (list (first l) sep (self (rest l) sep)))))))
; The choice whose KEY is the text KEY, or nil.
(def %dg-find
  (fn (self cs key)
    (match ((eq? cs ()) ())
           ((str=? key (first (first cs))) (first cs))
           (#t (self (rest cs) key)))))
(def %dg-cancel? (fn (_ key) (match ((eq? key (lit escape)) #t) ((eq? key (lit interrupt)) #t) (#t (eq? key (lit abort))))))
(def %dg-key!
  (fn (_ d key)
    (def cs (%dg-get d 2))
    (def at (%dg-get d 3))
    (def n (%length cs))
    (match
      ((eq? cs ()) (lit closed))
      ((%dg-cancel? key) (lit cancel))
      ((eq? key (lit enter)) (%dg-value (%dg-nth cs at)))
      ((eq? key (lit left)) (do (match ((int< 0 at) (%dg-put! d 3 (int- at 1))) (#t ())) ()))
      ((eq? key (lit right)) (do (match ((int< (int+ at 1) n) (%dg-put! d 3 (int+ at 1))) (#t ())) ()))
      ((eq? key (lit complete)) (do (%dg-put! d 3 (match ((int< (int+ at 1) n) (int+ at 1)) (#t 0))) ()))
      ((str? key) ((fn (_ c) (match ((eq? c ()) ()) (#t (%dg-value c)))) (%dg-find cs key)))
      (#t ()))))
; The choices' labels as one line, two cells between, the selected one
; reversed.
(def %dg-row
  (fn (self cs k at)
    (match ((eq? cs ()) ())
           (#t ((fn (_ run) (match ((eq? (rest cs) ()) (list run)) (#t (pair run (pair (list "  " 0) (self (rest cs) (int+ k 1) at))))))
                (list (first (rest (first cs))) (match ((int= k at) %dg-selected-style) (#t 0))))))))
(def %dg-tile
  (fn (_ d kind style)
    ((fn (_ text)
       ((fn (_ body)
          ((fn (_ boxed) (match ((int< (str-byte-len (%dg-get d 0)) 1) boxed) (#t (Tile titled boxed (%dg-get d 0) (lit left)))))
           (Tile border (Tile pad body 0 1 0 1 0) kind style)))
        (match ((eq? (%dg-get d 2) ()) text)
               (#t (Tile stack (list text (Tile text "" 0) (Tile lines (list (%dg-row (%dg-get d 2) 0 (%dg-get d 3)))))
                               (lit centre))))))
     (Tile text (%dg-join (%dg-get d 1) "\n") 0))))
(def %dg-middle (fn (_ room size) (match ((int< room size) 0) (#t (int/ (int- room size) 2)))))

(def-class Dialog ()
  (doc "A box of text over the screen, answered by a key: a title, lines, and choices or none."
    (example "(Dialog key (Dialog make \"Help\" (list \"q  quit\") ()) \"x\")" "'closed")
    (see make) (see confirm) (see key) (see draw))
  (static
    (method make (self (param title STRING "The title, \"\" for none") (param lines LIST "Lines of text")
                       (param choices LIST "(KEY LABEL VALUE) choices, KEY the text of a key, or nil for a dialog any key closes"))
      (doc "A dialog of LINES under TITLE, its first choice selected. With CHOICES, each LABEL is shown under the lines and a choice's KEY answers its VALUE; with none, any key closes it."
        (returns VECTOR "The dialog")
        (example "(Dialog key (Dialog make \"\" (list \"Save?\") (list (list \"y\" \"Yes\" 'save) (list \"n\" \"No\" 'drop))) \"n\")" "'drop"))
      (%dg-new title lines choices))
    (method confirm (self (param title STRING "The title, \"\" for none") (param question STRING "The question"))
      (doc "A dialog that asks QUESTION, answered #t by Yes or y and #f by No or n, Yes selected."
        (returns VECTOR "The dialog")
        (example "(Dialog key (Dialog confirm \"\" \"Quit?\") 'enter)" "#t")
        (example "(Dialog key (Dialog confirm \"\" \"Quit?\") \"n\")" "#f"))
      (%dg-new title (list question) (list (list "y" "Yes" #t) (list "n" "No" #f))))
    (method selected (self (param dialog VECTOR "A dialog"))
      (doc "The index of DIALOG's selected choice, from 0."
        (returns INTEGER "Index")
        (example "(do (def d (Dialog confirm \"\" \"Quit?\")) (Dialog key d 'right) (Dialog selected d))" "1"))
      (%dg-get dialog 3))
    (method key (self (param dialog VECTOR "A dialog") (param key ANY "A key: a symbol naming one, or the text typed"))
      (doc "What KEY does to DIALOG: nil while it stays open, else the answer. With no choices any key answers 'closed. With choices, a choice's KEY answers its VALUE and enter the selected choice's; left and right move the selection, stopping at the ends, and complete (Tab) moves it on and around; escape, interrupt and abort answer 'cancel. A VALUE of nil cannot be told from a dialog still open."
        (returns ANY "nil, 'closed, 'cancel, or a choice's VALUE")
        (example "(Dialog key (Dialog confirm \"\" \"Quit?\") 'escape)" "'cancel")
        (example "(Dialog key (Dialog confirm \"\" \"Quit?\") \"x\")" ""))
      (%dg-key! dialog key))
    (method tile (self (param dialog VECTOR "A dialog") (param kind SYMBOL "A kind from (Border kinds)")
                       (param style INTEGER "Style (x/tui/style) of the border and title"))
      (doc "DIALOG as a tile (tui/tile): its lines a cell in from a border of KIND, its title in the top edge, its choices' labels centred under a blank line, the selected one reversed."
        (returns LIST "A tile")
        (example "(Tile string (Dialog tile (Dialog make \"\" (list \"hi\") ()) 'ascii 0))" "\"+----+\\n| hi |\\n+----+\""))
      (%dg-tile dialog kind style))
    (method draw (self (param dialog VECTOR "A dialog") (param screen VECTOR "A screen (x/tui/screen)")
                       (param kind SYMBOL "A kind from (Border kinds)") (param style INTEGER "Style of the border and title"))
      (doc "Draw DIALOG in the middle of SCREEN, over what is there; one larger than the screen is drawn from its top left and cut at the edges."
        (returns ANY "nil")
        (example "(do (def s (Screen make 5 10)) (Dialog draw (Dialog make \"\" (list \"hi\") ()) s 'ascii 0) (Screen row-text s 2))" "\"  | hi |  \""))
      ((fn (_ t)
         (Tile draw t screen (%dg-middle (Screen rows screen) (Tile height t))
                             (%dg-middle (Screen cols screen) (Tile width t))))
       (%dg-tile dialog kind style)))))

(provide tui/dialog Dialog)
