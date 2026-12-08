; # x-lib-tui -- terminal widgets
;
; ## tui/grid.x -- rows of text under titled columns
;
; @author [Jon Ruttan](jonruttan@gmail.com)
; @copyright 2026 Jon Ruttan
; @license MIT No Attribution (MIT-0)
;
; A grid holds columns, each (TITLE WIDTH ALIGN), rows, each a list of
; strings a column, whether it picks a row, the cursor's index and the
; index of the first row shown.  A column's WIDTH nil is the widest of its
; title and its cells, as gum's table has it; ALIGN is left, right or
; centre.
;
; It holds no screen and reads no key.  The application hands each key to
; (Grid key), with the lines the grid is drawn on, and draws what
; (Grid tile) answers.  A grid that picks moves its cursor as tui/menu's
; does and answers the row under it to enter; one that does not scrolls.
;
; The tile is drawn as gum draws a table: a border, the titles, a rule
; under them, a line between columns and a cell between each line and its
; text.  Its styles and glyphs come from a look (tui/look).  A column that
; does not fit is dropped, and those after it.

(module tui/grid)
(import x/type/class)
(import x/type/vector)
(import x/tui/style)
(import x/tui/width text-width text-pad text-elide)
(import tui/tile tile-line-fill)
(import tui/border border-glyphs border-joins)
(import tui/look Look)

(import x/core/doors int+ int- int< int= obj-make obj-ref obj-set!)
(def %gd-vector ((prim-ref (lit type) (lit of)) (Vector make 0 ())))

; A grid is a vector: 0 columns, 1 rows, 2 picks, 3 cursor, 4 top.
(def %gd-get (fn (_ g k) (obj-ref g (int+ k 1))))
(def %gd-put! (fn (_ g k x) (obj-set! g (int+ k 1) x)))
(def %gd-new
  (fn (_ columns rows pick)
    (def g (obj-make %gd-vector 6))
    (obj-set! g 0 5)
    (%gd-put! g 0 columns) (%gd-put! g 1 rows) (%gd-put! g 2 pick) (%gd-put! g 3 0) (%gd-put! g 4 0)
    g))
(def %gd-nth (fn (self l k) (match ((eq? l ()) ()) ((int= k 0) (first l)) (#t (self (rest l) (int- k 1))))))
(def %gd-append (fn (self a b) (match ((eq? a ()) b) (#t (pair (first a) (self (rest a) b))))))
(def %gd-times (fn (self s n) (match ((int< n 1) "") (#t (%str-concat (list s (self s (int- n 1))))))))
(def %gd-max (fn (_ a b) (match ((int< a b) b) (#t a))))
(def %gd-count (fn (_ g) (%length (%gd-get g 1))))
; The lines rows are shown on, of H: H less the border, the titles and the
; rule, and never under one.
(def %gd-body (fn (_ h) (%gd-max (int- h 4) 1)))
(def %gd-clamp (fn (_ k lo hi) (match ((int< k lo) lo) ((int< hi k) hi) (#t k))))

; --- keys ------------------------------------------------------------------
; The cursor put on row AT, as near as there is one, and the top moved to
; show it on ROWS lines, as tui/menu does.
(def %gd-show!
  (fn (_ g at rows)
    (def n (%gd-count g))
    (def cur (%gd-clamp at 0 (%gd-max (int- n 1) 0)))
    (def top (%gd-get g 4))
    (%gd-put! g 3 cur)
    (%gd-put! g 4
      (%gd-clamp (match ((int< cur top) cur)
                        ((int< (int+ top (int- rows 1)) cur) (int- cur (int- rows 1)))
                        (#t top))
                 0 (%gd-max (int- n rows) 0)))
    ()))
(def %gd-scroll!
  (fn (_ g top rows) (%gd-put! g 4 (%gd-clamp top 0 (%gd-max (int- (%gd-count g) rows) 0))) ()))
(def %gd-key!
  (fn (_ g key h)
    (def rows (%gd-body h))
    (def pick (%gd-get g 2))
    (def at (match (pick (%gd-get g 3)) (#t (%gd-get g 4))))
    (def move! (match (pick %gd-show!) (#t %gd-scroll!)))
    (match
      ((eq? key (lit enter))
        (match ((not pick) ()) (#t (%gd-nth (%gd-get g 1) (%gd-get g 3)))))
      ((eq? key (lit up)) (move! g (int- at 1) rows))
      ((eq? key (lit down)) (move! g (int+ at 1) rows))
      ((eq? key (lit page-up)) (move! g (int- at rows) rows))
      ((eq? key (lit page-down)) (move! g (int+ at rows) rows))
      ((eq? key (lit home)) (move! g 0 rows))
      ((eq? key (lit end)) (move! g (%gd-count g) rows))
      (#t ()))))

; --- drawing ---------------------------------------------------------------
(def %gd-title (fn (_ col) (first col)))
(def %gd-width (fn (_ col) (first (rest col))))
(def %gd-align (fn (_ col) (first (rest (rest col)))))
(def %gd-cell (fn (_ row k) ((fn (_ c) (match ((eq? c ()) "") (#t c))) (%gd-nth row k))))
; Column K's cells: its WIDTH, or the widest of its title and cells.
(def %gd-col-width
  (fn (_ col k rows)
    (match ((eq? (%gd-width col) ())
             ((fn (go rs most) (match ((eq? rs ()) most) (#t (go (rest rs) (%gd-max most (text-width (%gd-cell (first rs) k)))))))
              rows (text-width (%gd-title col))))
           (#t (%gd-width col)))))
; The columns that fit in W cells, each (WIDTH ALIGN): each takes its
; cells, a cell either side and a line before it, and one line closes the
; last.  A first column too wide is cut to fit.
(def %gd-fit
  (fn (_ cols rows w)
    ((fn (go cs k used)
       (match ((eq? cs ()) ())
              (#t ((fn (_ cw)
                     (match ((not (int< w (int+ used (int+ cw 3)))) (pair (list cw (%gd-align (first cs))) (go (rest cs) (int+ k 1) (int+ used (int+ cw 3)))))
                            ((int= k 0) (match ((int< w 5) ()) (#t (list (list (int- w 4) (%gd-align (first cs)))))))
                            (#t ())))
                   (%gd-col-width (first cs) k rows)))))
     cols 0 1)))
(def %gd-used (fn (self fit) (match ((eq? fit ()) 1) (#t (int+ (int+ (first (first fit)) 3) (self (rest fit)))))))
; A rule across FIT: LEFT, the line glyph over each column with JOIN
; between, RIGHT.
(def %gd-rule
  (fn (_ fit left line join right style)
    (list (list (%str-concat
                  (list left
                        ((fn (go f) (match ((eq? f ()) "") ((eq? (rest f) ()) (%gd-times line (int+ (first (first f)) 2)))
                                           (#t (%str-concat (list (%gd-times line (int+ (first (first f)) 2)) join (go (rest f)))))))
                         fit)
                        right))
                style))))
; A line of CELLS across FIT, each fitted to its column in STYLE, the
; lines between in BSTYLE.
(def %gd-cells
  (fn (_ fit cells edge mark style bstyle)
    (pair (list edge bstyle)
      ((fn (go f k)
         (match ((eq? f ()) ())
                (#t (pair (list (%str-concat (list " " (text-pad (text-elide (%gd-cell cells k) (first (first f)) mark (lit end))
                                                                 (first (first f)) (first (rest (first f))))
                                                   " "))
                                style)
                          (pair (list edge bstyle) (go (rest f) (int+ k 1)))))))
       fit 0))))
(def %gd-take (fn (self l n) (match ((int< n 1) ()) ((eq? l ()) ()) (#t (pair (first l) (self (rest l) (int- n 1)))))))
(def %gd-drop (fn (self l n) (match ((int< n 1) l) ((eq? l ()) ()) (#t (self (rest l) (int- n 1))))))
(def %gd-tile
  (fn (_ g w h look)
    (def rows (%gd-get g 1))
    (def fit (%gd-fit (%gd-get g 0) rows w))
    (def b (border-glyphs (Look get look (lit border))))
    (def j (border-joins (Look get look (lit border))))
    (def bs (Look get look (lit border-style)))
    (def mark (Look get look (lit ellipsis)))
    (def head (Style with (Look get look (lit header)) (lit (bold))))
    (def sel (Look get look (lit selected)))
    (def fill (int- w (%gd-used fit)))
    (def body (%gd-max (int- h 4) 0))
    (def top (%gd-get g 4))
    (def line (fn (_ runs) (%gd-append runs (tile-line-fill fill 0))))
    (def g0 (fn (_ l k) (%gd-nth l k)))
    (def titles ((fn (self cs) (match ((eq? cs ()) ()) (#t (pair (%gd-title (first cs)) (self (rest cs)))))) (%gd-get g 0)))
    (def shown
      ((fn (go rs k left)
         (match ((int< left 1) ())
                (#t (pair (line (%gd-cells fit (match ((eq? rs ()) ()) (#t (first rs))) (g0 b 3) mark
                                  (match ((match ((%gd-get g 2) (int= k (%gd-get g 3))) (#t #f)) (match ((eq? rs ()) 0) (#t sel))) (#t 0))
                                  bs))
                          (go (match ((eq? rs ()) ()) (#t (rest rs))) (int+ k 1) (int- left 1))))))
       (%gd-drop rows top) top body))
    (match ((eq? fit ()) (list w (%gd-take ((fn (self n) (match ((int< n 1) ()) (#t (pair (tile-line-fill w 0) (self (int- n 1)))))) h) h)))
           (#t (list w
                 (%gd-take
                   (pair (line (%gd-rule fit (g0 b 0) (g0 b 1) (g0 j 0) (g0 b 2) bs))
                     (pair (line (%gd-cells fit titles (g0 b 3) mark head bs))
                       (pair (line (%gd-rule fit (g0 j 2) (g0 b 1) (g0 j 4) (g0 j 3) bs))
                         (%gd-append shown (list (line (%gd-rule fit (g0 b 5) (g0 b 6) (g0 j 1) (g0 b 7) bs)))))))
                   h))))))

(def-class Grid ()
  (doc "Rows of text under titled columns, as gum draws a table: scrolled, or with a cursor that picks a row, by keys the application hands it; drawn as a tile (tui/tile) in a look (tui/look)."
    (example "(Grid key (Grid make '((\"name\" () left)) '((\"one\") (\"two\")) #t) 'enter 8)" "(\"one\")")
    (see make) (see key) (see tile))
  (static
    (method make (self (param columns LIST "(TITLE WIDTH ALIGN) columns: WIDTH cells or nil for the widest, ALIGN left, right or centre")
                       (param rows LIST "Rows, each a list of strings, one a column")
                       (param pick BOOL "#t for a cursor that picks a row, #f to scroll"))
      (doc "A grid of ROWS under COLUMNS, the first row at the top and, when it picks, under the cursor."
        (returns VECTOR "The grid")
        (example "(Grid cursor (Grid make '((\"name\" () left)) '((\"one\")) #t))" "0"))
      (%gd-new columns rows pick))
    (method key (self (param grid VECTOR "A grid") (param key ANY "A key: a symbol naming one, or the text typed")
                      (param h INTEGER "Lines the grid is drawn on"))
      (doc "What KEY does to GRID. One that picks: enter answers the row under the cursor; up and down move it a row and stop at the ends, page-up and page-down a page, home and end to the first and last row. One that does not: the same keys scroll it. Every other key answers nil."
        (returns ANY "A row, or nil")
        (example "(do (def g (Grid make '((\"name\" () left)) '((\"one\") (\"two\")) #t)) (Grid key g 'down 8) (Grid key g 'enter 8))" "(\"two\")"))
      (%gd-key! grid key h))
    (method cursor (self (param grid VECTOR "A grid"))
      (doc "The index of the row under GRID's cursor, from 0." (returns INTEGER "Index")
        (example "(do (def g (Grid make '((\"n\" () left)) '((\"a\") (\"b\")) #t)) (Grid key g 'end 8) (Grid cursor g))" "1"))
      (%gd-get grid 3))
    (method top (self (param grid VECTOR "A grid"))
      (doc "The index of the first row GRID shows, from 0." (returns INTEGER "Index")
        (example "(do (def g (Grid make '((\"n\" () left)) '((\"a\") (\"b\") (\"c\")) #f)) (Grid key g 'end 6) (Grid top g))" "1"))
      (%gd-get grid 4))
    (method go! (self (param grid VECTOR "A grid") (param index INTEGER "A row's index, from 0")
                      (param h INTEGER "Lines the grid is drawn on"))
      (doc "Put GRID's cursor on row INDEX, or the nearest there is, scrolled into view; a grid that does not pick scrolls INDEX to the top."
        (returns ANY "nil")
        (example "(do (def g (Grid make '((\"n\" () left)) '((\"a\") (\"b\")) #t)) (Grid go! g 9 8) (Grid cursor g))" "1"))
      (match ((%gd-get grid 2) (%gd-show! grid index (%gd-body h))) (#t (%gd-scroll! grid index (%gd-body h)))))
    (method rows! (self (param grid VECTOR "A grid") (param rows LIST "Rows, each a list of strings")
                        (param h INTEGER "Lines the grid is drawn on"))
      (doc "Give GRID new ROWS, as when a table is read again: the cursor, or a scrolled grid's top, kept where it was as far as the rows allow."
        (returns ANY "nil")
        (example "(do (def g (Grid make '((\"n\" () left)) '((\"a\") (\"b\")) #t)) (Grid key g 'end 8) (Grid rows! g '((\"a\")) 8) (Grid cursor g))" "0"))
      (%gd-put! grid 1 rows)
      (match ((%gd-get grid 2) (%gd-show! grid (%gd-get grid 3) (%gd-body h)))
             (#t (%gd-scroll! grid (%gd-get grid 4) (%gd-body h)))))
    (method tile (self (param grid VECTOR "A grid") (param w INTEGER "Cells") (param h INTEGER "Lines")
                       (param look LIST "A look (tui/look)"))
      (doc "GRID as a tile W cells by H lines: a border of LOOK's border kind and border-style, the titles in its header style made bold, a rule, then a row a line from the first shown and the cursor's in its selected style. A cell too long ends in LOOK's ellipsis; columns that do not fit are dropped from the right, and the cells past the border are blank."
        (returns LIST "A tile")
        (example "(Tile height (Grid tile (Grid make '((\"n\" () left)) '((\"a\")) #f) 5 5 (Look default)))" "5"))
      (%gd-tile grid w h look))))

(provide tui/grid Grid)
