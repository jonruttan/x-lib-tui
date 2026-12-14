; # x-lib-tui -- terminal widgets
;
; ## tui/tree.x -- nodes under nodes, each under its branch
;
; @author [Jon Ruttan](jonruttan@gmail.com)
; @copyright 2026 Jon Ruttan
; @license MIT No Attribution (MIT-0)
;
; A node is (LABEL CHILD ...), a leaf (LABEL); a label is a text or a list
; of (TEXT STYLE) runs, one line.  A tree is drawn as Lip Gloss's tree
; package draws one (tree/renderer.go): the root's label on the first line,
; or no line for an empty one; then each child after its ancestors'
; indents and its own branch, the last child's branch a corner.  Its
; glyphs and style come from a look (tui/look).
;
; (Tree rows) is the same lines as data, (PREFIX LABEL PATH), for a widget
; with a cursor to show: PATH is the child indexes from the root to the
; node, so an application knows which node a row is.  A subtree is hidden
; by leaving it out of the nodes.

(module tui/tree)
(import x/type/class)
(import x/tui/style)
(import tui/tile Tile)
(import tui/look Look)

(import x/core/doors int+ int< str-byte-len)

(def %tr-append (fn (self a b) (match ((eq? a ()) b) (#t (pair (first a) (self (rest a) b))))))
(def %tr-map (fn (self f l) (match ((eq? l ()) ()) (#t (pair (f (first l)) (self f (rest l)))))))
(def %tr-empty? (fn (_ label) (match ((eq? label ()) #t) ((str? label) (int< (str-byte-len label) 1)) (#t #f))))
(def %tr-runs (fn (_ label) (match ((%tr-empty? label) ()) ((str? label) (list (list label 0))) (#t label))))

; The rows of CHILDREN under PREFIX, the first child's index I, its
; parent's PATH.
(def %tr-children
  (fn (self children prefix i path look)
    (match ((eq? children ()) ())
           (#t ((fn (_ node last here)
                  (pair (list (%str-concat (list prefix (Look get look (match (last (lit tree-last)) (#t (lit tree-branch))))))
                              (first node) here)
                        (%tr-append
                          (self (rest node)
                                (%str-concat (list prefix (Look get look (match (last (lit tree-space)) (#t (lit tree-indent))))))
                                0 here look)
                          (self (rest children) prefix (int+ i 1) path look))))
                (first children) (eq? (rest children) ()) (%tr-append path (list i)))))))
(def %tr-rows
  (fn (_ node look)
    ((fn (_ below)
       (match ((%tr-empty? (first node)) below)
              (#t (pair (list "" (first node) ()) below))))
     (%tr-children (rest node) "" 0 () look))))
(def %tr-line
  (fn (_ row style)
    (%tr-append (match ((%tr-empty? (first row)) ()) (#t (list (list (first row) style))))
                (%tr-runs (first (rest row))))))
(def %tr-tile
  (fn (_ node look)
    ((fn (_ style) (Tile lines (%tr-map (fn (_ row) (%tr-line row style)) (%tr-rows node look))))
     (Look get look (lit tree-style)))))

(def-class Tree ()
  (doc "Nodes under nodes, drawn as Lip Gloss draws a tree. A node is (LABEL CHILD ...), a leaf (LABEL), a label a text or (TEXT STYLE) runs."
    (example "(Tile string (Tree tile '(\"a\" (\"b\") (\"c\")) (Look ascii (Look default))))" "\"a    \\n|-- b\\n`-- c\"")
    (see tile) (see rows))
  (static
    (method tile (self (param node LIST "A node: (LABEL CHILD ...)") (param look LIST "A look (tui/look)"))
      (doc "NODE as a tile: its label on the first line, none for an empty label; each child after its ancestors' tree-indent or tree-space and its own tree-branch, tree-last for the last, these in LOOK's tree-style."
        (returns LIST "A tile")
        (example "(Tile height (Tree tile '(\"\" (\"a\") (\"b\" (\"c\"))) (Look default)))" "3"))
      (%tr-tile node look))
    (method rows (self (param node LIST "A node") (param look LIST "A look (tui/look)"))
      (doc "The lines (Tree tile) draws, as (PREFIX LABEL PATH): PREFIX the indents and branch as a text, LABEL the node's, PATH the child indexes from NODE to it, () for NODE's own."
        (returns LIST "Rows")
        (example "(Tree rows '(\"a\" (\"b\" (\"c\"))) (Look ascii (Look default)))" "((\"\" \"a\" ()) (\"`-- \" \"b\" (0)) (\"    `-- \" \"c\" (0 0)))"))
      (%tr-rows node look))))

(provide tui/tree Tree)
