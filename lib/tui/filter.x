; # x-lib-tui -- terminal widgets
;
; ## tui/filter.x -- a list narrowed by a query typed above it
;
; @author [Jon Ruttan](jonruttan@gmail.com)
; @copyright 2026 Jon Ruttan
; @license MIT No Attribution (MIT-0)
;
; A filter holds (LABEL VALUE) items, LABEL a text, how many may be marked
; (as tui/menu's limit), the query, an editor/line Line, and the items the
; query matches.  It holds no screen and reads no key.  The application
; hands each key to (Filter key), with the lines the filter is drawn on,
; and draws it with (Filter draw!).
;
; A query matches a label when its characters are in the label in order,
; an ASCII letter matching either case.  The items shown are those whose
; match is one unbroken run, then the rest, each by where the match starts
; and then in the items' order; an empty query shows every item.
;
; The query is a Line: edited as x-lang's own lines are, moved by
; character and word, killed and yanked.  Up and down, the pages, Tab,
; Enter and Escape are the list's; every other key is the line's.

(module tui/filter)
(import x/type/class)
(import x/type/vector)
(import x/tui/style)
(import x/tui/screen)
(import x/tui/width text-width text-cut)
(import x/codec/utf8 utf8-cp-at utf8-width)
(import tui/tile Tile tile-line-width tile-line-take tile-line-fill)
(import tui/look Look)
(import editor/line Line)

(import x/core/doors int+ int- int/ int< int= obj-make obj-ref obj-set! str-byte-len str-byte-sub)
(def %fl-vector ((prim-ref (lit type) (lit of)) (Vector make 0 ())))

; A filter is a vector: 0 items, 1 limit, 2 the query's Line, 3 the items
; shown, each (INDEX POSITIONS START), 4 cursor, 5 top, 6 the marked
; items' indexes.
(def %fl-get (fn (_ f k) (obj-ref f (int+ k 1))))
(def %fl-put! (fn (_ f k x) (obj-set! f (int+ k 1) x)))
(def %fl-nth (fn (self l k) (match ((int= k 0) (first l)) (#t (self (rest l) (int- k 1))))))
(def %fl-in? (fn (self k l) (match ((eq? l ()) #f) ((int= k (first l)) #t) (#t (self k (rest l))))))
(def %fl-without (fn (self k l) (match ((eq? l ()) ()) ((int= k (first l)) (rest l)) (#t (pair (first l) (self k (rest l)))))))
(def %fl-append (fn (self a b) (match ((eq? a ()) b) (#t (pair (first a) (self (rest a) b))))))
(def %fl-take (fn (self l n) (match ((int< n 1) ()) (#t (pair (first l) (self (rest l) (int- n 1)))))))
(def %fl-drop (fn (self l n) (match ((int< n 1) l) (#t (self (rest l) (int- n 1))))))
(def %fl-max (fn (_ a b) (match ((int< a b) b) (#t a))))
(def %fl-spaces (fn (self n) (match ((int< n 1) "") (#t (%str-concat (list " " (self (int- n 1))))))))
(def %fl-value (fn (_ item) (first (rest item))))
(def %fl-count (fn (_ f) (%length (%fl-get f 3))))
(def %fl-marking? (fn (_ f) (match ((eq? (%fl-get f 1) ()) #t) (#t (int< 0 (%fl-get f 1))))))
; The rows the list is shown on, of H: H less the query's line, and never
; under one.
(def %fl-body (fn (_ h) (%fl-max (int- h 1) 1)))

; --- matching --------------------------------------------------------------
; CP folded: an ASCII capital as its small letter.
(def %fl-fold (fn (_ cp) (match ((int< cp 65) cp) ((int< cp 91) (int+ cp 32)) (#t cp))))
; S's characters, each (OFFSET . CP), CP folded.
(def %fl-chars
  (fn (_ s)
    ((fn (go i n)
       (match ((int< i n) (pair (pair i (%fl-fold (utf8-cp-at s i))) (go (int+ i (utf8-width s i)) n)))
              (#t ())))
     0 (str-byte-len s))))
(def %fl-cps (fn (self cs) (match ((eq? cs ()) ()) (#t (pair (rest (first cs)) (self (rest cs)))))))
; The offsets of Q's characters, one after another from the first of CS;
; #f when they are not there.
(def %fl-run-at
  (fn (self cs q)
    (match ((eq? q ()) ())
           ((eq? cs ()) #f)
           ((int= (rest (first cs)) (first q))
             ((fn (_ more) (match ((eq? more #f) #f) (#t (pair (first (first cs)) more)))) (self (rest cs) (rest q))))
           (#t #f))))
; The first unbroken run of Q in CS.
(def %fl-run
  (fn (self cs q)
    (match ((eq? cs ()) #f)
           (#t ((fn (_ r) (match ((eq? r #f) (self (rest cs) q)) (#t r))) (%fl-run-at cs q))))))
; Q's characters in CS in order, each the first there is.
(def %fl-spread
  (fn (self cs q)
    (match ((eq? q ()) ())
           ((eq? cs ()) #f)
           ((int= (rest (first cs)) (first q))
             ((fn (_ more) (match ((eq? more #f) #f) (#t (pair (first (first cs)) more)))) (self (rest cs) (rest q))))
           (#t (self (rest cs) q)))))
; QUERY against TEXT: (RUN POSITIONS), RUN #t when the characters matched
; are one unbroken run, POSITIONS their byte offsets; #f when it does not
; match.
(def %fl-match
  (fn (_ query text)
    (def q (%fl-cps (%fl-chars query)))
    (def cs (%fl-chars text))
    ((fn (_ run)
       (match ((eq? run #f) ((fn (_ sp) (match ((eq? sp #f) #f) (#t (list #f sp)))) (%fl-spread cs q)))
              (#t (list #t run))))
     (%fl-run cs q))))

; The items shown, sorted by START and otherwise kept in order.
(def %fl-start (fn (_ e) (first (rest (rest e)))))
(def %fl-merge
  (fn (self a b)
    (match ((eq? a ()) b)
           ((eq? b ()) a)
           ((int< (%fl-start (first b)) (%fl-start (first a))) (pair (first b) (self a (rest b))))
           (#t (pair (first a) (self (rest a) b))))))
(def %fl-sort
  (fn (self l)
    ((fn (_ n)
       (match ((int< n 2) l)
              (#t ((fn (_ h) (%fl-merge (self (%fl-take l h)) (self (%fl-drop l h)))) (int/ n 2)))))
     (%length l))))
; The items QUERY matches, each (INDEX POSITIONS START): the unbroken
; runs, then the rest.
(def %fl-shown
  (fn (_ items query)
    ((fn (go is k runs spreads)
       (match ((eq? is ()) (%fl-append (%fl-sort (%reverse runs)) (%fl-sort (%reverse spreads))))
              (#t ((fn (_ m)
                     (match ((eq? m #f) (go (rest is) (int+ k 1) runs spreads))
                            (#t ((fn (_ e)
                                   (match ((first m) (go (rest is) (int+ k 1) (pair e runs) spreads))
                                          (#t (go (rest is) (int+ k 1) runs (pair e spreads)))))
                                 (list k (first (rest m))
                                       (match ((eq? (first (rest m)) ()) 0) (#t (first (first (rest m))))))))))
                   (%fl-match query (first (first is)))))))
     items 0 () ())))

; --- keys ------------------------------------------------------------------
(def %fl-new
  (fn (_ items limit text)
    (def f (obj-make %fl-vector 8))
    (obj-set! f 0 7)
    (%fl-put! f 0 items) (%fl-put! f 1 limit) (%fl-put! f 2 (Line make (lit filter) text ()))
    (%fl-put! f 3 ()) (%fl-put! f 4 0) (%fl-put! f 5 0) (%fl-put! f 6 ())
    f))
(def %fl-query (fn (_ f) ((fn (_ l) (l line)) (%fl-get f 2))))
; The items the query matches found again, the cursor on the first.
(def %fl-refilter!
  (fn (_ f)
    (%fl-put! f 3 (%fl-shown (%fl-get f 0) (%fl-query f)))
    (%fl-put! f 4 0) (%fl-put! f 5 0)
    ()))
; The cursor put on shown item AT, as near as there is one, and the top
; moved to show it on ROWS rows, as tui/menu does.
(def %fl-show!
  (fn (_ f at rows)
    (def n (%fl-count f))
    (def cur (match ((int< at 0) 0) ((int< at n) at) ((int< 0 n) (int- n 1)) (#t 0)))
    (def top (%fl-get f 5))
    (%fl-put! f 4 cur)
    (%fl-put! f 5
      ((fn (_ t) (match ((int< t 0) 0) (#t t)))
       ((fn (_ t) (match ((int< (int- n rows) t) (int- n rows)) (#t t)))
        (match ((int< cur top) cur)
               ((int< (int+ top (int- rows 1)) cur) (int- cur (int- rows 1)))
               (#t top)))))
    ()))
; The index of the item under the cursor.
(def %fl-at (fn (_ f) (first (%fl-nth (%fl-get f 3) (%fl-get f 4)))))
(def %fl-mark!
  (fn (_ f)
    (def marks (%fl-get f 6))
    (match
      ((not (%fl-marking? f)) ())
      ((int< (%fl-count f) 1) ())
      ((%fl-in? (%fl-at f) marks) (%fl-put! f 6 (%fl-without (%fl-at f) marks)))
      ((eq? (%fl-get f 1) ()) (%fl-put! f 6 (pair (%fl-at f) marks)))
      ((int< (%length marks) (%fl-get f 1)) (%fl-put! f 6 (pair (%fl-at f) marks)))
      (#t ()))
    ()))
; The marked items' values, in the items' order.
(def %fl-marked
  (fn (_ f)
    ((fn (go items k)
       (match ((eq? items ()) ())
              ((%fl-in? k (%fl-get f 6)) (pair (%fl-value (first items)) (go (rest items) (int+ k 1))))
              (#t (go (rest items) (int+ k 1)))))
     (%fl-get f 0) 0)))
(def %fl-cursor-value (fn (_ f) (%fl-value (%fl-nth (%fl-get f 0) (%fl-at f)))))
(def %fl-enter
  (fn (_ f)
    (match ((%fl-marking? f)
             (match ((not (eq? (%fl-get f 6) ())) (%fl-marked f))
                    ((int< (%fl-count f) 1) ())
                    (#t (list (%fl-cursor-value f)))))
           ((int< (%fl-count f) 1) ())
           (#t (%fl-cursor-value f)))))
(def %fl-cancel? (fn (_ key) (match ((eq? key (lit escape)) #t) ((eq? key (lit interrupt)) #t) (#t (eq? key (lit abort))))))
; KEY to the query's line, the items found again when the query changed.
(def %fl-type!
  (fn (_ f key)
    (def l (%fl-get f 2))
    (def before (l line))
    (l key! key)
    (match ((str=? before (l line)) ()) (#t (%fl-refilter! f)))))
(def %fl-key!
  (fn (_ f key h)
    (def rows (%fl-body h))
    (def at (%fl-get f 4))
    (match
      ((%fl-cancel? key) (lit cancel))
      ((eq? key (lit enter)) (%fl-enter f))
      ((eq? key (lit up)) (%fl-show! f (int- at 1) rows))
      ((eq? key (lit down)) (%fl-show! f (int+ at 1) rows))
      ((eq? key (lit page-up)) (%fl-show! f (int- at rows) rows))
      ((eq? key (lit page-down)) (%fl-show! f (int+ at rows) rows))
      ((eq? key (lit complete)) (do (%fl-mark! f) (%fl-show! f (int+ at 1) rows)))
      ; A line's search walks its history, and a filter's query has none.
      ((eq? key (lit search-back)) ())
      ((eq? key (lit search-forward)) ())
      (#t (%fl-type! f key)))))
; New ITEMS, a mark kept on each item whose value one marked had.
(def %fl-items!
  (fn (_ f items rows)
    (def was (%fl-marked f))
    (def at (%fl-get f 4))
    (%fl-put! f 0 items)
    (%fl-put! f 6
      ((fn (go is k) (match ((eq? is ()) ())
                            ((List includes? (%fl-value (first is)) was) (pair k (go (rest is) (int+ k 1))))
                            (#t (go (rest is) (int+ k 1)))))
       items 0))
    (%fl-refilter! f)
    (%fl-show! f at rows)))

; --- drawing ---------------------------------------------------------------
; LABEL as runs: the characters at POSITIONS in HIT, the rest in BASE.
(def %fl-runs
  (fn (_ label positions base hit)
    (def n (str-byte-len label))
    (def cut (fn (_ from to style rest) (match ((int< from to) (pair (list (str-byte-sub label from (int- to from)) style) rest)) (#t rest))))
    ((fn (go i from style ps)
       (match ((not (int< i n)) (cut from i style ()))
              (#t ((fn (_ on?)
                     ((fn (_ s2 ps2)
                        (match ((int= s2 style) (go (int+ i (utf8-width label i)) from style ps2))
                               (#t (cut from i style (go (int+ i (utf8-width label i)) i s2 ps2)))))
                      (match (on? hit) (#t base))
                      (match (on? (rest ps)) (#t ps))))
                   (match ((eq? ps ()) #f) (#t (int= (first ps) i)))))))
     0 0 base positions)))
; LINE in at most W cells, MARK for what is cut.
(def %fl-elide
  (fn (_ line w mark)
    (match ((int< w 1) ())
           ((int< w (tile-line-width line))
             (%fl-append (tile-line-take line (%fl-max (int- w (text-width mark)) 0)) (list (list (text-cut mark w) 0))))
           (#t line))))
; Shown entry E's line, W cells: the cursor's mark or blanks, its mark when
; marks are shown, its label with the characters matched in the look's
; match style; the cursor's line in its selected style.
(def %fl-line
  (fn (_ f e cur? w look)
    (def k (first e))
    (def base (match (cur? (Look get look (lit selected))) (#t 0)))
    (def cm (Look get look (lit cursor-mark)))
    (def head (match (cur? (list cm (Look get look (lit cursor)))) (#t (list (%fl-spaces (text-width cm)) 0))))
    (def marks (match ((%fl-marking? f)
                        (list (list (Look get look (match ((%fl-in? k (%fl-get f 6)) (lit mark)) (#t (lit unmark)))) base)))
                      (#t ())))
    (def line
      (%fl-elide (pair head (%fl-append marks (%fl-runs (first (%fl-nth (%fl-get f 0) k)) (first (rest e)) base (Look get look (lit match)))))
                 w (Look get look (lit ellipsis))))
    (%fl-append line (tile-line-fill (int- w (tile-line-width line)) 0))))
(def %fl-tile
  (fn (_ f w rows look)
    ((fn (go es k left)
       (match ((int< left 1) ())
              ((eq? es ()) (pair (tile-line-fill w 0) (go () k (int- left 1))))
              (#t (pair (%fl-line f (first es) (int= k (%fl-get f 4)) w look) (go (rest es) (int+ k 1) (int- left 1))))))
     (%fl-drop (%fl-get f 3) (%fl-get f 5)) (%fl-get f 5) rows)))
; The query's line on SCREEN at ROW from COL, W wide, the list under it:
; answers the cursor's column.
(def %fl-draw!
  (fn (_ f screen row col w h look)
    (def l (%fl-get f 2))
    (def cs (Style with (Look get look (lit cursor)) (lit (reverse))))
    (Screen fill screen row col w 0)
    (def at (l draw! screen row col w (Look get look (lit prompt-mark)) (Look get look (lit prompt)) () cs))
    (when (str=? (l line) "")
      ((fn (_ ph)
         (unless (str=? ph "")
           (Screen put screen row at ph (Look get look (lit faint)))
           (Screen put screen row at (text-cut ph 1) cs)))
       (text-cut (Look get look (lit placeholder)) (int- (int+ col w) at))))
    (Tile draw (list w (%fl-tile f w (int- h 1) look)) screen (int+ row 1) col)
    at))

(def-class Filter ()
  (doc "A list narrowed by a query typed above it, as gum's filter: the query a Line (editor/line), the list moved through and answered by keys the application hands it, drawn on a screen in a look (tui/look)."
    (example "(do (def f (Filter make '((\"apple\" 1) (\"banana\" 2)) 0)) (Filter key f \"n\" 6) (Filter key f 'enter 6))" "2")
    (see make) (see key) (see draw!) (see match))
  (static
    (method make (self (param items LIST "(LABEL VALUE) items, LABEL a text")
                       (param limit ANY "How many may be marked: 0 to pick one, a number, or nil for any number"))
      (doc "A filter of ITEMS, its query empty, every item shown, its cursor on the first and none marked."
        (returns VECTOR "The filter")
        (example "(Filter matches (Filter make '((\"a\" 1) (\"b\" 2)) 0))" "(0 1)"))
      ((fn (_ f) (%fl-refilter! f) f) (%fl-new items limit "")))
    (method key (self (param filter VECTOR "A filter") (param key ANY "A key: a symbol naming one, or the text typed")
                      (param h INTEGER "Lines the filter is drawn on, its query's included"))
      (doc "What KEY does to FILTER: nil while it stays open, else the answer. enter answers the VALUE under the cursor, or with marking the marked VALUES in the items' order, or the one under the cursor in a list when none is marked; with nothing shown it answers nil. escape, interrupt and abort answer 'cancel. up and down move the cursor an item and stop at the ends, page-up and page-down a page; complete (Tab) marks or unmarks the item under the cursor, where the limit allows, and moves down. Every other key edits the query, as a Line takes it, and the cursor goes to the first item it matches."
        (returns ANY "nil, 'cancel, a VALUE, or a list of VALUES")
        (example "(Filter key (Filter make '((\"a\" 1)) 0) 'escape 6)" "'cancel"))
      (%fl-key! filter key h))
    (method query (self (param filter VECTOR "A filter"))
      (doc "FILTER's query." (returns STRING "The query")
        (example "(do (def f (Filter make '((\"a\" 1)) 0)) (Filter key f \"x\" 6) (Filter query f))" "\"x\""))
      (%fl-query filter))
    (method query! (self (param filter VECTOR "A filter") (param text STRING "The query"))
      (doc "Make FILTER's query TEXT, its cursor at the end, as gum's --value: the items it matches shown, the cursor on the first."
        (returns ANY "nil")
        (example "(do (def f (Filter make '((\"ab\" 1) (\"cd\" 2)) 0)) (Filter query! f \"c\") (Filter matches f))" "(1)"))
      (%fl-put! filter 2 (Line make (lit filter) text ()))
      (%fl-refilter! filter))
    (method matches (self (param filter VECTOR "A filter"))
      (doc "The indexes of the items shown, from 0, in the order they are shown."
        (returns LIST "Indexes")
        (example "(do (def f (Filter make '((\"xay\" 1) (\"ab\" 2)) 0)) (Filter query! f \"a\") (Filter matches f))" "(1 0)"))
      ((fn (self es) (match ((eq? es ()) ()) (#t (pair (first (first es)) (self (rest es)))))) (%fl-get filter 3)))
    (method cursor (self (param filter VECTOR "A filter"))
      (doc "Where FILTER's cursor is among the items shown, from 0." (returns INTEGER "Index")
        (example "(do (def f (Filter make '((\"a\" 1) (\"b\" 2)) 0)) (Filter key f 'down 6) (Filter cursor f))" "1"))
      (%fl-get filter 4))
    (method top (self (param filter VECTOR "A filter"))
      (doc "Where the first item FILTER shows is among those shown, from 0." (returns INTEGER "Index")
        (example "(do (def f (Filter make '((\"a\" 1) (\"b\" 2) (\"c\" 3)) 0)) (Filter key f 'page-down 3) (Filter top f))" "1"))
      (%fl-get filter 5))
    (method marked (self (param filter VECTOR "A filter"))
      (doc "The marked items' VALUES, in the items' order." (returns LIST "Values")
        (example "(do (def f (Filter make '((\"a\" 1) (\"b\" 2)) ())) (Filter key f 'complete 6) (Filter marked f))" "(1)"))
      (%fl-marked filter))
    (method items! (self (param filter VECTOR "A filter") (param items LIST "(LABEL VALUE) items")
                         (param h INTEGER "Lines the filter is drawn on, its query's included"))
      (doc "Give FILTER new ITEMS, as when a list is read again: the query kept, an item marked whose VALUE a marked item had, the cursor kept where it was among those shown, or on the last when there are fewer."
        (returns ANY "nil")
        (example "(do (def f (Filter make '((\"a\" 1) (\"b\" 2)) ())) (Filter key f 'complete 6) (Filter items! f '((\"z\" 0) (\"a\" 1)) 6) (Filter marked f))" "(1)"))
      (%fl-items! filter items (%fl-body h)))
    (method match (self (param query STRING "A query") (param text STRING "A label"))
      (doc "Where QUERY matches TEXT: the byte offsets of the characters it matched, an unbroken run where there is one, else each the first there is in order; #f when it does not match. An ASCII letter matches either case."
        (returns ANY "A list of offsets, or #f")
        (example "(Filter match \"bn\" \"banana\")" "(0 2)")
        (example "(Filter match \"AN\" \"banana\")" "(1 2)")
        (example "(Filter match \"x\" \"banana\")" "#f"))
      ((fn (_ m) (match ((eq? m #f) #f) (#t (first (rest m))))) (%fl-match query text)))
    (method tile (self (param filter VECTOR "A filter") (param w INTEGER "Cells") (param rows INTEGER "Rows")
                       (param look LIST "A look (tui/look)"))
      (doc "FILTER's list, without its query, as a tile W cells by ROWS lines: an item a line from the first shown, the cursor's after the look's cursor-mark and in its selected style, the rest after blanks as wide; with marking, its mark or unmark glyph; the characters the query matched in its match style, and a label too long cut with its ellipsis."
        (returns LIST "A tile")
        (example "(Tile height (Filter tile (Filter make '((\"a\" 1)) 0) 6 3 (Look default)))" "3"))
      (list w (%fl-tile filter w rows look)))
    (method draw! (self (param filter VECTOR "A filter") (param screen VECTOR "A Screen")
                        (param row INTEGER "Its first row") (param col INTEGER "Its first column")
                        (param w INTEGER "Cells") (param h INTEGER "Lines, its query's included")
                        (param look LIST "A look (tui/look)"))
      (doc "FILTER drawn on SCREEN at ROW and COL, W cells by H lines: the query on the first line after LOOK's prompt-mark in its prompt style, the cell at the cursor in its cursor style reversed and, while the query is empty, its placeholder in its faint style; the list under it as (Filter tile) draws it. Answers the column of the query's cursor, for the terminal's."
        (returns INTEGER "The cursor's column")
        (example "(Filter draw! (Filter make '((\"a\" 1)) 0) (Screen make 4 10) 0 0 10 4 (Look default))" "2"))
      (%fl-draw! filter screen row col w h look))))

(provide tui/filter Filter)
