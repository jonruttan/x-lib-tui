; # x-lib-tui -- terminal widgets
;
; ## tui/dialog.x -- a box of text over the screen, answered by a key
;
; @author [Jon Ruttan](jonruttan@gmail.com)
; @copyright 2026 Jon Ruttan
; @license MIT No Attribution (MIT-0)
;
; A dialog is (TITLE LINES CHOICES): a title, lines of text, and choices,
; each (KEY LABEL VALUE), or nil for a dialog any key closes.  It holds no
; screen and reads no key: the application hands each key to (Dialog key),
; which answers nil while the dialog stays open and the answer when it
; closes, and draws the dialog over its own screen with (Dialog draw).
;
; A KEY is what the application's key reader answers, compared with `=`.

(module tui/dialog)
(import x/type/class)
(import x/tui/screen Screen)
(import tui/tile Tile)

(import x/core/doors int- int/ int< str-byte-len)

(def %dg-title (fn (_ d) (first d)))
(def %dg-lines (fn (_ d) (first (rest d))))
(def %dg-choices (fn (_ d) (first (rest (rest d)))))
(def %dg-join
  (fn (self l sep) (match ((eq? l ()) "") ((eq? (rest l) ()) (first l)) (#t (%str-concat (list (first l) sep (self (rest l) sep)))))))
(def %dg-labels (fn (self cs) (match ((eq? cs ()) ()) (#t (pair (first (rest (first cs))) (self (rest cs)))))))
(def %dg-key
  (fn (_ d key)
    ((fn (go cs)
       (match ((eq? cs ()) ())
              ((= key (first (first cs))) (first (rest (rest (first cs)))))
              (#t (go (rest cs)))))
     (%dg-choices d))))
(def %dg-tile
  (fn (_ d kind style)
    ((fn (_ body)
       ((fn (_ boxed) (match ((int< (str-byte-len (%dg-title d)) 1) boxed) (#t (Tile titled boxed (%dg-title d) (lit left)))))
        (Tile border (Tile pad body 0 1 0 1 0) kind style)))
     (match ((eq? (%dg-choices d) ()) (Tile text (%dg-join (%dg-lines d) "\n") 0))
            (#t (Tile stack (list (Tile text (%dg-join (%dg-lines d) "\n") 0)
                                  (Tile text "" 0)
                                  (Tile text (%dg-join (%dg-labels (%dg-choices d)) "  ") 0))
                            (lit centre)))))))
(def %dg-middle (fn (_ room size) (match ((int< room size) 0) (#t (int/ (int- room size) 2)))))

(def-class Dialog ()
  (doc "A box of text over the screen, answered by a key: a title, lines, and choices or none."
    (example "(Dialog key (Dialog make \"Help\" (list \"q  quit\") ()) 32)" "'closed")
    (see make) (see key) (see draw))
  (static
    (method make (self (param title STRING "The title, \"\" for none") (param lines LIST "Lines of text")
                       (param choices LIST "(KEY LABEL VALUE) choices, or nil for a dialog any key closes"))
      (doc "A dialog of LINES under TITLE. With CHOICES, a choice's KEY answers its VALUE and its LABEL is shown under the lines; with none, any key closes it."
        (returns LIST "The dialog")
        (example "(Dialog key (Dialog make \"\" (list \"Save?\") (list (list 121 \"y yes\" #t) (list 110 \"n no\" #f))) 121)" "#t"))
      (list title lines choices))
    (method key (self (param dialog LIST "A dialog") (param key ANY "A key, as the application's key reader answers one"))
      (doc "What KEY does to DIALOG: nil while it stays open, else the answer. A dialog with no choices answers 'closed to any key; one with choices answers the VALUE of the choice whose KEY this is, and nil to any other."
        (returns ANY "nil, 'closed, or a choice's VALUE")
        (example "(Dialog key (Dialog make \"\" (list \"Save?\") (list (list 121 \"y yes\" 'yes))) 120)" ""))
      (match ((eq? (first (rest (rest dialog))) ()) (lit closed)) (#t (%dg-key dialog key))))
    (method tile (self (param dialog LIST "A dialog") (param kind SYMBOL "A kind from (Border kinds)")
                       (param style INTEGER "Style (x/tui/style) of the border and title"))
      (doc "DIALOG as a tile (tui/tile): its lines a cell in from a border of KIND, its title in the top edge, its choices' labels centred under a blank line."
        (returns LIST "A tile")
        (example "(Tile string (Dialog tile (Dialog make \"\" (list \"hi\") ()) 'ascii 0))" "\"+----+\\n| hi |\\n+----+\""))
      (%dg-tile dialog kind style))
    (method draw (self (param dialog LIST "A dialog") (param screen VECTOR "A screen (x/tui/screen)")
                       (param kind SYMBOL "A kind from (Border kinds)") (param style INTEGER "Style of the border and title"))
      (doc "Draw DIALOG in the middle of SCREEN, over what is there; one larger than the screen is drawn from its top left and cut at the edges."
        (returns ANY "nil")
        (example "(do (def s (Screen make 5 10)) (Dialog draw (Dialog make \"\" (list \"hi\") ()) s 'ascii 0) (Screen row-text s 2))" "\"  | hi |  \""))
      ((fn (_ t)
         (Tile draw t screen (%dg-middle (Screen rows screen) (Tile height t))
                             (%dg-middle (Screen cols screen) (Tile width t))))
       (%dg-tile dialog kind style)))))

(provide tui/dialog Dialog)
