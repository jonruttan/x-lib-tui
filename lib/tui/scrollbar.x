; # x-lib-tui -- terminal widgets
;
; ## tui/scrollbar.x -- where the view is in what it scrolls
;
; @author [Jon Ruttan](jonruttan@gmail.com)
; @copyright 2026 Jon Ruttan
; @license MIT No Attribution (MIT-0)
;
; A scrollbar is a tile (tui/tile): (Scrollbar column) one cell wide,
; (Scrollbar row) one line high.  TOTAL is how many lines or cells there
; are, SHOWN how many are in view, and the start the first one in view, as
; Menu's and Filter's top gives it.
;
; The thumb is the track's share of what is in view, at least one cell,
; in whole cells: a block for the top end of a thumb has no glyph.  It sits
; at the start only when the view starts at the first line, at the end only
; when the last line is in view, and between them in proportion, rounded to
; the nearest cell.  With nothing to scroll the bar is blank, so what is
; beside it stays where it is.  The glyphs and styles come from a look
; (tui/look).

(module tui/scrollbar)
(import x/type/class)
(import x/tui/style)
(import tui/look Look)

(import x/core/doors int* int+ int- int/ int<)

(def %sb-max (fn (_ a b) (match ((int< a b) b) (#t a))))
(def %sb-min (fn (_ a b) (match ((int< a b) a) (#t b))))
(def %sb-clamp (fn (_ x lo hi) (%sb-max lo (%sb-min x hi))))
(def %sb-map (fn (self f l) (match ((eq? l ()) ()) (#t (pair (f (first l)) (self f (rest l)))))))

; The thumb's start among SPAN places for AT of RANGE, past both ends:
; rounded to the nearest, kept off the ends when there is room.
(def %sb-mid
  (fn (_ at span range)
    ((fn (_ p) (match ((int< span 2) p) (#t (%sb-clamp p 1 (int- span 1)))))
     (int/ (int+ (int* (int* at span) 2) range) (int* range 2)))))
; The thumb along N cells as (START LENGTH), or nil with nothing to scroll.
(def %sb-thumb
  (fn (_ n total start shown)
    (match ((int< total 1) ())
           ((int< shown total)
             ((fn (_ len)
                ((fn (_ span range at)
                   (list (match ((int< at 1) 0)
                                ((int< at range) (%sb-mid at span range))
                                (#t span))
                         len))
                 (int- n len) (int- total shown) (%sb-clamp start 0 (int- total shown))))
              (%sb-clamp (int/ (int* n (%sb-max shown 0)) total) 1 n)))
           (#t ()))))
(def %sb-in? (fn (_ thumb i) (match ((int< i (first thumb)) #f) (#t (int< i (int+ (first thumb) (first (rest thumb))))))))
; N cells, each a (GLYPH STYLE) run: ON in the thumb, OFF on the track,
; blank with no thumb.
(def %sb-cells
  (fn (_ n thumb on off)
    ((fn (go i)
       (match ((int< i n)
                (pair (match ((eq? thumb ()) (list " " 0)) ((%sb-in? thumb i) on) (#t off))
                      (go (int+ i 1))))
              (#t ())))
     0)))
(def %sb-run (fn (_ look glyph style) (list (Look get look glyph) (Look get look style))))
(def %sb-along
  (fn (_ n total start shown look thumb track)
    (%sb-cells n (%sb-thumb n total start shown)
               (%sb-run look thumb (lit scroll-thumb-style))
               (%sb-run look track (lit scroll-track-style)))))

(def-class Scrollbar ()
  (doc "Where the view is in what it scrolls, as a column or a row; each a tile (tui/tile) drawn with a look (tui/look)."
    (example "(Tile height (Scrollbar column 4 8 0 4 (Look default)))" "4")
    (see column) (see row))
  (static
    (method column (self (param h INTEGER "Lines") (param total INTEGER "Lines there are")
                         (param top INTEGER "The first line in view") (param shown INTEGER "Lines in view")
                         (param look LIST "A look (tui/look)"))
      (doc "A column one cell wide and H lines tall: the thumb, LOOK's scroll-thumb in scroll-thumb-style, where SHOWN lines from TOP are in TOTAL; the rest scroll-track in scroll-track-style. Blank when TOTAL is not more than SHOWN."
        (returns LIST "A tile one cell wide")
        (example "(Tile string (Scrollbar column 4 8 4 4 (Look with (Look with (Look ascii (Look default)) 'scroll-thumb-style 0) 'scroll-track-style 0)))" "\"|\\n|\\n#\\n#\"")
        (example "(Tile string (Scrollbar column 2 2 0 2 (Look default)))" "\" \\n \""))
      (match ((int< h 1) (list 1 ()))
             (#t (list 1 (%sb-map (fn (_ c) (list c))
                                  (%sb-along h total top shown look (lit scroll-thumb) (lit scroll-track)))))))
    (method row (self (param w INTEGER "Cells") (param total INTEGER "Cells there are")
                      (param left INTEGER "The first cell in view") (param shown INTEGER "Cells in view")
                      (param look LIST "A look (tui/look)"))
      (doc "A row W cells wide, as column is: the thumb LOOK's scroll-thumb-row, the track scroll-track-row."
        (returns LIST "A tile one line high")
        (example "(Tile string (Scrollbar row 6 12 6 6 (Look with (Look with (Look ascii (Look default)) 'scroll-thumb-style 0) 'scroll-track-style 0)))" "\"---###\""))
      (match ((int< w 1) (list 0 (list ())))
             (#t (list w (list (%sb-along w total left shown look (lit scroll-thumb-row) (lit scroll-track-row)))))))))

(provide tui/scrollbar Scrollbar)
