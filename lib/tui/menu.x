; # x-lib-tui -- terminal widgets
;
; ## tui/menu.x -- a list of items, one under the cursor, some marked
;
; @author [Jon Ruttan](jonruttan@gmail.com)
; @copyright 2026 Jon Ruttan
; @license MIT No Attribution (MIT-0)
;
; A menu holds items, each (LABEL VALUE) with LABEL a text or a list of
; (TEXT STYLE) runs, the cursor's index, the index of the first item shown,
; and the marked items.  Its limit says how many may be marked, as gum's
; choose has it: 0 for a menu that picks one item, a number for that many,
; nil for any number.
;
; It holds no screen and reads no key.  The application hands each key to
; (Menu key), with the rows the menu is drawn on, and draws what
; (Menu tile) answers, in a look (tui/look).  A key is one as
; x/repl/term's (Term key) answers
; it: enter answers, escape, interrupt and abort cancel, up, down,
; page-up, page-down, home and end move the cursor, and a space marks the
; item under it.
;
; The first item shown stays where it is until the cursor leaves the rows,
; then moves just far enough to show it.

(module tui/menu)
(import x/type/class)
(import x/type/vector)
(import x/tui/width text-width text-cut)
(import tui/tile tile-line-width tile-line-take tile-line-fill)
(import tui/look Look)

(import x/core/doors int+ int- int< int= obj-make obj-ref obj-set!)
(def %mn-vector ((prim-ref (lit type) (lit of)) (Vector make 0 ())))

; A menu is a vector: 0 items, 1 limit, 2 cursor, 3 top, 4 the marked
; items' indexes.
(def %mn-get (fn (_ m k) (obj-ref m (int+ k 1))))
(def %mn-put! (fn (_ m k x) (obj-set! m (int+ k 1) x)))
(def %mn-new
  (fn (_ items limit)
    (def m (obj-make %mn-vector 6))
    (obj-set! m 0 5)
    (%mn-put! m 0 items) (%mn-put! m 1 limit) (%mn-put! m 2 0) (%mn-put! m 3 0) (%mn-put! m 4 ())
    m))
(def %mn-nth (fn (self l k) (match ((int= k 0) (first l)) (#t (self (rest l) (int- k 1))))))
(def %mn-in? (fn (self k l) (match ((eq? l ()) #f) ((int= k (first l)) #t) (#t (self k (rest l))))))
(def %mn-without (fn (self k l) (match ((eq? l ()) ()) ((int= k (first l)) (rest l)) (#t (pair (first l) (self k (rest l)))))))
(def %mn-append (fn (self a b) (match ((eq? a ()) b) (#t (pair (first a) (self (rest a) b))))))
(def %mn-count (fn (_ m) (%length (%mn-get m 0))))
(def %mn-value (fn (_ item) (first (rest item))))
(def %mn-marking? (fn (_ m) (match ((eq? (%mn-get m 1) ()) #t) (#t (int< 0 (%mn-get m 1))))))
; The cursor put on item AT, as near as there is one, and the top moved to
; show it on ROWS rows.
(def %mn-show!
  (fn (_ m at rows)
    (def n (%mn-count m))
    (def cur (match ((int< at 0) 0) ((int< at n) at) ((int< 0 n) (int- n 1)) (#t 0)))
    (def top (%mn-get m 3))
    (%mn-put! m 2 cur)
    ; No row is left blank under the last item while an item waits above
    ; the first.
    (%mn-put! m 3
      ((fn (_ t) (match ((int< t 0) 0) (#t t)))
       ((fn (_ t) (match ((int< (int- n rows) t) (int- n rows)) (#t t)))
        (match ((int< cur top) cur)
               ((int< (int+ top (int- rows 1)) cur) (int- cur (int- rows 1)))
               (#t top)))))
    ()))
(def %mn-mark!
  (fn (_ m)
    (def at (%mn-get m 2))
    (def marks (%mn-get m 4))
    (match
      ((not (%mn-marking? m)) ())
      ((int< (%mn-count m) 1) ())
      ((%mn-in? at marks) (%mn-put! m 4 (%mn-without at marks)))
      ((eq? (%mn-get m 1) ()) (%mn-put! m 4 (pair at marks)))
      ((int< (%length marks) (%mn-get m 1)) (%mn-put! m 4 (pair at marks)))
      (#t ()))
    ()))
; The marked items' values, in the items' order.
(def %mn-marked
  (fn (_ m)
    ((fn (go items k)
       (match ((eq? items ()) ())
              ((%mn-in? k (%mn-get m 4)) (pair (%mn-value (first items)) (go (rest items) (int+ k 1))))
              (#t (go (rest items) (int+ k 1)))))
     (%mn-get m 0) 0)))
(def %mn-cancel? (fn (_ key) (match ((eq? key (lit escape)) #t) ((eq? key (lit interrupt)) #t) (#t (eq? key (lit abort))))))
(def %mn-key!
  (fn (_ m key rows)
    (def at (%mn-get m 2))
    (match
      ((%mn-cancel? key) (lit cancel))
      ((eq? key (lit enter))
        (match ((%mn-marking? m) (%mn-marked m))
               ((int< (%mn-count m) 1) ())
               (#t (%mn-value (%mn-nth (%mn-get m 0) at)))))
      ((eq? key (lit up)) (%mn-show! m (int- at 1) rows))
      ((eq? key (lit down)) (%mn-show! m (int+ at 1) rows))
      ((eq? key (lit page-up)) (%mn-show! m (int- at rows) rows))
      ((eq? key (lit page-down)) (%mn-show! m (int+ at rows) rows))
      ((eq? key (lit home)) (%mn-show! m 0 rows))
      ((eq? key (lit end)) (%mn-show! m (int- (%mn-count m) 1) rows))
      ((match ((str? key) (str=? key " ")) (#t #f)) (%mn-mark! m))
      (#t ()))))

; --- drawing ---------------------------------------------------------------

(def %mn-max (fn (_ a b) (match ((int< a b) b) (#t a))))
(def %mn-spaces (fn (self n) (match ((int< n 1) "") (#t (%str-concat (list " " (self (int- n 1))))))))
(def %mn-label (fn (_ label) (match ((str? label) (list (list label 0))) (#t label))))

; LINE in at most W cells, MARK for what is cut.
(def %mn-elide
  (fn (_ line w mark)
    (match ((int< w 1) ())
           ((int< w (tile-line-width line))
             (%mn-append (tile-line-take line (%mn-max (int- w (text-width mark)) 0)) (list (list (text-cut mark w) 0))))
           (#t line))))

; LINE with each unstyled run in STYLE, as tui/filter draws its cursor's line.
(def %mn-restyle
  (fn (self line style)
    (match ((eq? line ()) ())
           (#t (pair (match ((int= (first (rest (first line))) 0) (list (first (first line)) style)) (#t (first line)))
                     (self (rest line) style))))))

; Item K's line, W cells: the look's mark or as many blanks when marks are
; shown, its label, the look's ellipsis for what is cut; the cursor's line
; in the look's selected style to the edge.
(def %mn-line
  (fn (_ m item k w look)
    (def style (match ((int= k (%mn-get m 2)) (Look get look (lit selected))) (#t 0)))
    (def mark (Look get look (lit mark)))
    (def line
      (%mn-restyle
        (%mn-elide
          (match ((%mn-marking? m)
                   (pair (list (match ((%mn-in? k (%mn-get m 4)) mark) (#t (%mn-spaces (text-width mark)))) 0)
                         (%mn-label (first item))))
                 (#t (%mn-label (first item))))
          w (Look get look (lit ellipsis)))
        style))
    (%mn-append line (tile-line-fill (int- w (tile-line-width line)) style))))

(def %mn-tile
  (fn (_ m w rows look)
    ((fn (go items k left)
       (match ((int< left 1) ())
              ((eq? items ()) (pair (tile-line-fill w 0) (go () k (int- left 1))))
              ((int< k (%mn-get m 3)) (go (rest items) (int+ k 1) left))
              (#t (pair (%mn-line m (first items) k w look) (go (rest items) (int+ k 1) (int- left 1))))))
     (%mn-get m 0) 0 rows)))

(def-class Menu ()
  (doc "A list of items, one under the cursor, some marked: moved through and answered by keys the application hands it, drawn as a tile (tui/tile)."
    (example "(Menu key (Menu make '((\"one\" 1) (\"two\" 2)) 0) 'enter 5)" "1")
    (see make) (see key) (see tile))
  (static
    (method make (self (param items LIST "(LABEL VALUE) items, LABEL a text or (TEXT STYLE) runs")
                       (param limit ANY "How many may be marked: 0 to pick one, a number, or nil for any number"))
      (doc "A menu of ITEMS, its cursor on the first and none marked. With LIMIT 0, enter answers the item under the cursor; with marking, the marked items."
        (returns VECTOR "The menu")
        (example "(Menu cursor (Menu make '((\"one\" 1)) 0))" "0"))
      (%mn-new items limit))
    (method key (self (param menu VECTOR "A menu") (param key ANY "A key: a symbol naming one, or the text typed")
                      (param rows INTEGER "Rows the menu is drawn on"))
      (doc "What KEY does to MENU: nil while it stays open, else the answer. enter answers the VALUE under the cursor, or with marking a list of the marked VALUES in the items' order; escape, interrupt and abort answer 'cancel. up and down move the cursor a row and stop at the ends, page-up and page-down ROWS rows, home and end to the first and last item; a space marks the item under the cursor, or unmarks it, where the limit allows."
        (returns ANY "nil, 'cancel, a VALUE, or a list of VALUES")
        (example "(do (def m (Menu make '((\"one\" 1) (\"two\" 2)) 0)) (Menu key m 'down 5) (Menu key m 'enter 5))" "2")
        (example "(Menu key (Menu make '((\"one\" 1)) 0) 'escape 5)" "'cancel"))
      (%mn-key! menu key rows))
    (method cursor (self (param menu VECTOR "A menu"))
      (doc "The index of the item under MENU's cursor, from 0." (returns INTEGER "Index")
        (example "(do (def m (Menu make '((\"one\" 1) (\"two\" 2)) 0)) (Menu key m 'end 5) (Menu cursor m))" "1"))
      (%mn-get menu 2))
    (method top (self (param menu VECTOR "A menu"))
      (doc "The index of the first item MENU shows, from 0." (returns INTEGER "Index")
        (example "(do (def m (Menu make '((\"one\" 1) (\"two\" 2) (\"three\" 3)) 0)) (Menu key m 'end 2) (Menu top m))" "1"))
      (%mn-get menu 3))
    (method marked (self (param menu VECTOR "A menu"))
      (doc "The marked items' VALUES, in the items' order." (returns LIST "Values")
        (example "(do (def m (Menu make '((\"one\" 1) (\"two\" 2)) ())) (Menu key m \" \" 5) (Menu marked m))" "(1)"))
      (%mn-marked menu))
    (method go! (self (param menu VECTOR "A menu") (param index INTEGER "An item's index, from 0")
                      (param rows INTEGER "Rows the menu is drawn on"))
      (doc "Put MENU's cursor on item INDEX, or the nearest there is, scrolled into view."
        (returns ANY "nil")
        (example "(do (def m (Menu make '((\"one\" 1) (\"two\" 2)) 0)) (Menu go! m 9 5) (Menu cursor m))" "1"))
      (%mn-show! menu index rows))
    (method items! (self (param menu VECTOR "A menu") (param items LIST "(LABEL VALUE) items")
                         (param rows INTEGER "Rows the menu is drawn on"))
      (doc "Give MENU new ITEMS, as when a list is read again: the cursor kept on its index, or the last item when there are fewer, and no item marked."
        (returns ANY "nil")
        (example "(do (def m (Menu make '((\"one\" 1) (\"two\" 2)) 0)) (Menu key m 'end 5) (Menu items! m '((\"one\" 1)) 5) (Menu cursor m))" "0"))
      (%mn-put! menu 0 items)
      (%mn-put! menu 4 ())
      (%mn-show! menu (%mn-get menu 2) rows))
    (method tile (self (param menu VECTOR "A menu") (param w INTEGER "Cells") (param rows INTEGER "Rows")
                       (param look LIST "A look (tui/look)"))
      (doc "MENU as a tile W cells by ROWS lines in LOOK: an item a line from the first shown, one too long cut with the look's ellipsis, the cursor's line in its selected style to the edge, a run with a style of its own keeping it; with marking, the look's mark before a marked item and as many blanks before the rest."
        (returns LIST "A tile")
        (example "(Tile height (Menu tile (Menu make '((\"one\" 1) (\"two\" 2)) ()) 6 3 (Look default)))" "3"))
      (list w (%mn-tile menu w rows look)))))

(provide tui/menu Menu)
