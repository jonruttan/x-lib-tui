; # x-lib-tui -- terminal widgets
;
; ## tui/tile.x -- a rectangle of styled text, and how tiles are put together
;
; @author [Jon Ruttan](jonruttan@gmail.com)
; @copyright 2026 Jon Ruttan
; @license MIT No Attribution (MIT-0)
;
; A tile is (WIDTH LINES): LINES a list of lines, a line a list of runs,
; a run (TEXT STYLE) with STYLE a style of x/tui/style.  Every line takes
; exactly WIDTH cells, so tiles join without measuring again.  A tile is
; plain lists: it is drawn on a screen (x/tui/screen) or written as a
; string only at the end.
;
; The model is Lip Gloss's: a tile is sized, padded, given a border and a
; margin, and tiles are joined beside one another or stacked.  A text is
; cut by whole characters (x/tui/width): where a wide one would straddle
; an edge, a space stands for the half.

(module tui/tile)
(import x/type/class)
(import x/codec/utf8 utf8-width)
(import x/protocol/str/str8 str-find-byte)
(import x/tui/width text-width text-fit text-pad text-elide)
(import x/tui/style style-sgr)
(import x/tui/screen Screen)
(import tui/border border-glyphs)

(import x/core/doors int+ int- int/ int< int= str-byte-len str-byte-sub)

; --- lists -----------------------------------------------------------------
(def %tl-map (fn (self f l) (match ((eq? l ()) ()) (#t (pair (f (first l)) (self f (rest l)))))))
(def %tl-append (fn (self a b) (match ((eq? a ()) b) (#t (pair (first a) (self (rest a) b))))))
(def %tl-rep (fn (self x n) (match ((int< n 1) ()) (#t (pair x (self x (int- n 1)))))))
(def %tl-first-n
  (fn (self l n) (match ((int< n 1) ()) ((eq? l ()) ()) (#t (pair (first l) (self (rest l) (int- n 1)))))))
(def %tl-nth (fn (self l k) (match ((int= k 0) (first l)) (#t (self (rest l) (int- k 1))))))
(def %tl-max (fn (_ a b) (match ((int< a b) b) (#t a))))
(def %tl-most (fn (self f l m) (match ((eq? l ()) m) (#t (self f (rest l) (%tl-max m (f (first l))))))))
(def %tl-times (fn (self s n) (match ((int< n 1) "") (#t (%str-concat (list s (self s (int- n 1))))))))

; --- lines -----------------------------------------------------------------
(def %tl-text (fn (_ run) (first run)))
(def %tl-style (fn (_ run) (first (rest run))))
(def %tl-line-width
  (fn (self line) (match ((eq? line ()) 0) (#t (int+ (text-width (%tl-text (first line))) (self (rest line)))))))
; N blank cells in STYLE: a line of one run, or of none.
(def %tl-fill
  (fn (_ n style) (match ((int< n 1) ()) (#t (list (list (text-pad "" n (lit left)) style))))))
; The first W cells of LINE.
(def %tl-take
  (fn (self line w)
    (match ((eq? line ()) ())
           ((int< w 1) ())
           (#t ((fn (_ run)
                  ((fn (_ tw)
                     (match ((int< w tw) (list (list (text-pad (%tl-text run) w (lit left)) (%tl-style run))))
                            (#t (pair run (self (rest line) (int- w tw))))))
                   (text-width (%tl-text run))))
                (first line))))))
; TEXT past its first N cells, N less than its width.
(def %tl-from (fn (_ s i) (str-byte-sub s i (int- (str-byte-len s) i))))
(def %tl-tail
  (fn (_ text n)
    ((fn (_ e)
       (match ((int= (text-width (str-byte-sub text 0 e)) n) (%tl-from text e))
              (#t (%str-concat (list " " (%tl-from text (int+ e (utf8-width text e))))))))
     (text-fit text 0 n))))
; LINE past its first N cells.
(def %tl-drop
  (fn (self line n)
    (match ((int< n 1) line)
           ((eq? line ()) ())
           (#t ((fn (_ run)
                  ((fn (_ tw)
                     (match ((int< n tw) (pair (list (%tl-tail (%tl-text run) n) (%tl-style run)) (rest line)))
                            (#t (self (rest line) (int- n tw)))))
                   (text-width (%tl-text run))))
                (first line))))))
; LINE in exactly W cells: cut, or filled in STYLE on the side ALIGN leaves.
(def %tl-fit
  (fn (_ line w align style)
    ((fn (_ n)
       (match ((int< n 0) (%tl-take line w))
              ((eq? align (lit left)) (%tl-append line (%tl-fill n style)))
              ((eq? align (lit right)) (%tl-append (%tl-fill n style) line))
              ((eq? align (lit centre))
                (%tl-append (%tl-fill (int/ n 2) style) (%tl-append line (%tl-fill (int- n (int/ n 2)) style))))
              (#t (Err raise (lit value) "Tile: an alignment is left, right or centre" align))))
     (int- w (%tl-line-width line)))))

; A line's width, its first W cells and N blank cells in a style, for the
; widgets that lay a line out themselves.
(def tile-line-width %tl-line-width)
(def tile-line-take %tl-take)
(def tile-line-fill %tl-fill)

; --- tiles ----------------------------------------------------------------
(def tile-width (fn (_ b) (first b)))
(def tile-lines (fn (_ b) (first (rest b))))
(def %tl-height (fn (_ b) (%length (tile-lines b))))
; A tile of LINES, as wide as the widest, the rest filled in STYLE.
(def %tl-make
  (fn (_ lines style)
    ((fn (_ w) (list w (%tl-map (fn (_ l) (%tl-fit l w (lit left) style)) lines)))
     (%tl-most %tl-line-width lines 0))))
; TEXT's lines, from byte I, last first on OUT.
(def %tl-split
  (fn (self text i out)
    ((fn (_ at)
       (match ((eq? at ()) (%reverse (pair (%tl-from text i) out)))
              (#t (self text (int+ at 1) (pair (str-byte-sub text i (int- at i)) out)))))
     (str-find-byte text 10 i))))
(def %tl-of-text
  (fn (_ text style)
    (%tl-make (%tl-map (fn (_ s) (match ((int= (str-byte-len s) 0) ()) (#t (list (list s style)))))
                       (%tl-split text 0 ()))
              style)))
(def %tl-size
  (fn (_ b w h align valign)
    ((fn (_ lines blank)
       ((fn (_ n)
          (list w
            (match ((int< n 1) (%tl-first-n lines h))
                   ((eq? valign (lit top)) (%tl-append lines (%tl-rep blank n)))
                   ((eq? valign (lit bottom)) (%tl-append (%tl-rep blank n) lines))
                   ((eq? valign (lit middle))
                     (%tl-append (%tl-rep blank (int/ n 2)) (%tl-append lines (%tl-rep blank (int- n (int/ n 2))))))
                   (#t (Err raise (lit value) "Tile: a vertical alignment is top, middle or bottom" valign)))))
        (int- h (%length lines))))
     (%tl-map (fn (_ l) (%tl-fit l w align 0)) (tile-lines b))
     (%tl-fill w 0))))
(def %tl-pad
  (fn (_ b top right bottom left style)
    ((fn (_ w)
       (list w
         (%tl-append (%tl-rep (%tl-fill w style) top)
           (%tl-append
             (%tl-map (fn (_ l) (%tl-append (%tl-fill left style) (%tl-append l (%tl-fill right style)))) (tile-lines b))
             (%tl-rep (%tl-fill w style) bottom)))))
     (int+ (tile-width b) (int+ left right)))))
(def %tl-border
  (fn (_ b kind style)
    ((fn (_ g w)
       (list (int+ w 2)
         (%tl-append
           (list (list (list (%str-concat (list (%tl-nth g 0) (%tl-times (%tl-nth g 1) w) (%tl-nth g 2))) style)))
           (%tl-append
             (%tl-map (fn (_ l) (pair (list (%tl-nth g 3) style) (%tl-append l (list (list (%tl-nth g 4) style)))))
                      (tile-lines b))
             (list (list (list (%str-concat (list (%tl-nth g 5) (%tl-times (%tl-nth g 6) w) (%tl-nth g 7))) style)))))))
     (border-glyphs kind) (tile-width b))))
; A title in B's first line, a cell in from the corner at least.  A tile
; under five cells wide, or with no line, is left as it is.
(def %tl-titled
  (fn (_ b text align)
    ((fn (_ w lines)
       (match
         ((int< w 5) b)
         ((eq? lines ()) b)
         (#t ((fn (_ top label)
                ((fn (_ tw)
                   ((fn (_ k)
                      (list w (pair (%tl-append (%tl-take top k)
                                      (pair (list label (%tl-style (first top))) (%tl-drop top (int+ k tw))))
                                    (rest lines))))
                    (match ((eq? align (lit left)) 1)
                           ((eq? align (lit right)) (int- (int- w 1) tw))
                           ((eq? align (lit centre)) (int/ (int- w tw) 2))
                           (#t (Err raise (lit value) "Tile: an alignment is left, right or centre" align)))))
                 (text-width label)))
              (first lines)
              (text-elide (%str-concat (list " " text " ")) (int- w 2) "…" (lit end))))))
     (tile-width b) (tile-lines b))))
; Lines joined pair by pair, each of A's with the one of B's beside it.
(def %tl-zip
  (fn (self a b) (match ((eq? a ()) ()) (#t (pair (%tl-append (first a) (first b)) (self (rest a) (rest b)))))))
(def %tl-beside
  (fn (_ tiles valign)
    ((fn (_ h)
       ((fn (go l w lines)
          (match ((eq? l ()) (list w lines))
                 (#t ((fn (_ s) (go (rest l) (int+ w (tile-width s)) (%tl-zip lines (tile-lines s))))
                      (%tl-size (first l) (tile-width (first l)) h (lit left) valign)))))
        tiles 0 (%tl-rep () h)))
     (%tl-most %tl-height tiles 0))))
(def %tl-stack
  (fn (_ tiles align)
    ((fn (_ w)
       ((fn (go l lines)
          (match ((eq? l ()) (list w lines))
                 (#t (go (rest l)
                         (%tl-append lines (%tl-map (fn (_ line) (%tl-fit line w align 0)) (tile-lines (first l))))))))
        tiles ()))
     (%tl-most tile-width tiles 0))))
(def %tl-draw
  (fn (_ b screen row col)
    ((fn (go lines r)
       (match ((eq? lines ()) ())
              (#t (do ((fn (run! line c)
                         (match ((eq? line ()) ())
                                (#t (do (Screen put screen r c (%tl-text (first line)) (%tl-style (first line)))
                                        (run! (rest line) (int+ c (text-width (%tl-text (first line)))))))))
                       (first lines) col)
                      (go (rest lines) (int+ r 1))))))
     (tile-lines b) row)))
(def %tl-line-string
  (fn (self line)
    (match ((eq? line ()) ())
           ((int= (%tl-style (first line)) 0) (pair (%tl-text (first line)) (self (rest line))))
           (#t (pair (style-sgr (%tl-style (first line)))
                     (pair (%tl-text (first line)) (pair "\x1b[0m" (self (rest line)))))))))
(def %tl-string
  (fn (_ b)
    ((fn (go lines)
       (match ((eq? lines ()) "")
              ((eq? (rest lines) ()) (%str-concat (%tl-line-string (first lines))))
              (#t (%str-concat (list (%str-concat (%tl-line-string (first lines))) "\n" (go (rest lines)))))))
     (tile-lines b))))

(def-class Tile ()
  (doc "A rectangle of styled text: sized, padded, bordered and joined with others, then drawn on a screen or written as a string."
    (example "(Tile string (Tile border (Tile text \"a\" 0) 'ascii 0))" "\"+-+\\n|a|\\n+-+\"")
    (see text) (see border) (see beside) (see draw))
  (static
    (method text (self (param text STRING "UTF-8 text, its lines parted by newlines")
                       (param style INTEGER "Style (x/tui/style)"))
      (doc "A tile of TEXT's lines in STYLE, as wide as the widest, the shorter ones filled in STYLE."
        (returns LIST "The tile")
        (example "(Tile width (Tile text \"ab\\ncde\" 0))" "3")
        (example "(Tile height (Tile text \"ab\\ncde\" 0))" "2"))
      (%tl-of-text text style))
    (method lines (self (param lines LIST "Lines, each a list of (TEXT STYLE) runs"))
      (doc "A tile of LINES, as wide as the widest, the shorter ones filled plain."
        (returns LIST "The tile")
        (example "(Tile string (Tile lines (list (list (list \"a\" 0) (list \"b\" 0)) (list (list \"c\" 0)))))" "\"ab\\nc \""))
      (%tl-make lines 0))
    (method width (self (param tile LIST "A tile"))
      (doc "TILE's width in cells." (returns INTEGER "Cells")
        (example "(Tile width (Tile text \"abc\" 0))" "3"))
      (tile-width tile))
    (method height (self (param tile LIST "A tile"))
      (doc "TILE's height in lines." (returns INTEGER "Lines")
        (example "(Tile height (Tile text \"abc\" 0))" "1"))
      (%tl-height tile))
    (method size (self (param tile LIST "A tile") (param w INTEGER "Cells") (param h INTEGER "Lines")
                       (param align SYMBOL "left, right or centre") (param valign SYMBOL "top, middle or bottom"))
      (doc "TILE in exactly W by H: a line cut at W or filled plain on the side ALIGN leaves, lines past H dropped or blank ones added where VALIGN leaves room. Raises a label 'value for another alignment."
        (returns LIST "The tile")
        (example "(Tile string (Tile size (Tile text \"ab\" 0) 4 2 'right 'bottom))" "\"    \\n  ab\""))
      (%tl-size tile w h align valign))
    (method pad (self (param tile LIST "A tile") (param top INTEGER "Lines above") (param right INTEGER "Cells after")
                      (param bottom INTEGER "Lines below") (param left INTEGER "Cells before")
                      (param style INTEGER "Style (x/tui/style)"))
      (doc "TILE with blank cells in STYLE around it."
        (returns LIST "The tile")
        (example "(Tile string (Tile pad (Tile text \"a\" 0) 0 2 0 1 0))" "\" a  \""))
      (%tl-pad tile top right bottom left style))
    (method margin (self (param tile LIST "A tile") (param top INTEGER "Lines above") (param right INTEGER "Cells after")
                         (param bottom INTEGER "Lines below") (param left INTEGER "Cells before"))
      (doc "TILE with plain blank cells around it: a pad in the plain style, for outside a border."
        (returns LIST "The tile")
        (example "(Tile width (Tile margin (Tile text \"a\" 0) 1 2 1 2))" "5"))
      (%tl-pad tile top right bottom left 0))
    (method border (self (param tile LIST "A tile") (param kind SYMBOL "A kind from (Border kinds)")
                         (param style INTEGER "Style (x/tui/style)"))
      (doc "TILE with a border of KIND around it, drawn in STYLE. Raises a label 'value for a kind there is not."
        (returns LIST "The tile, two cells wider and two lines taller")
        (example "(Tile string (Tile border (Tile text \"a\" 0) 'ascii 0))" "\"+-+\\n|a|\\n+-+\""))
      (%tl-border tile kind style))
    (method titled (self (param tile LIST "A tile with a border") (param text STRING "The title")
                         (param align SYMBOL "left, right or centre"))
      (doc "TILE with TEXT set into its first line, a space either side of it, in that line's style: a border's title. A title too long is cut with an ellipsis; a tile under five cells wide is left as it is. Raises a label 'value for another alignment."
        (returns LIST "The tile")
        (example "(Tile string (Tile titled (Tile border (Tile text \"abcdef\" 0) 'ascii 0) \"t\" 'left))" "\"+ t ---+\\n|abcdef|\\n+------+\""))
      (%tl-titled tile text align))
    (method beside (self (param tiles LIST "Tiles, left to right") (param valign SYMBOL "top, middle or bottom"))
      (doc "TILES joined side by side, the shorter ones given blank lines where VALIGN leaves room."
        (returns LIST "The tile")
        (example "(Tile string (Tile beside (list (Tile text \"a\\nb\" 0) (Tile text \"c\" 0)) 'bottom))" "\"a \\nbc\""))
      (%tl-beside tiles valign))
    (method stack (self (param tiles LIST "Tiles, top to bottom") (param align SYMBOL "left, right or centre"))
      (doc "TILES one above another, the narrower ones filled plain on the side ALIGN leaves."
        (returns LIST "The tile")
        (example "(Tile string (Tile stack (list (Tile text \"abc\" 0) (Tile text \"d\" 0)) 'right))" "\"abc\\n  d\""))
      (%tl-stack tiles align))
    (method draw (self (param tile LIST "A tile") (param screen VECTOR "A screen (x/tui/screen)")
                       (param row INTEGER "Row of its first line, from 0") (param col INTEGER "Column of its first cell, from 0"))
      (doc "Draw TILE on SCREEN with its first cell at ROW and COL, over what is there, cut at the screen's right and bottom edges."
        (returns ANY "nil")
        (example "(do (def s (Screen make 2 4)) (Tile draw (Tile text \"ab\" 0) s 1 1) (Screen row-text s 1))" "\" ab \""))
      (%tl-draw tile screen row col))
    (method string (self (param tile LIST "A tile"))
      (doc "TILE as text, a newline between lines, a run that is not plain between its SGR escape and a reset: for output a line at a time."
        (returns STRING "The text")
        (example "(Tile string (Tile text \"ab\\nc\" 0))" "\"ab\\nc \""))
      (%tl-string tile))))

(provide tui/tile Tile tile-width tile-lines tile-line-width tile-line-take tile-line-fill)
