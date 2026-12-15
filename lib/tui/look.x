; # x-lib-tui -- terminal widgets
;
; ## tui/look.x -- the styles and glyphs widgets are drawn with, by name
;
; @author [Jon Ruttan](jonruttan@gmail.com)
; @copyright 2026 Jon Ruttan
; @license MIT No Attribution (MIT-0)
;
; A look is a list of (NAME VALUE): styles (x/tui/style), a border kind
; (tui/border) and the glyphs a widget draws with.  A widget does not read
; a look by itself; an application takes a value from one and hands it on.
;
; The default is gum's, read from its options.go files: 212 for the cursor,
; a selection, a match and the pager's border, 99 for headers, 230 on 212
; and 254 on 235 for confirm's buttons, 240 for faint text, 241 for help,
; 237 for line numbers, a rounded border, choose's "> ", "✓ " and "• ", and
; filter's prompt "> " and placeholder "Filter...".  gum draws no
; scrollbar: its thumb is the cursor's 212 and its track line numbers' 237.
; spin's spinner is dot in 212 (spin/options.go).  gum draws no tree
; either: its branches are Lip Gloss's (tree/enumerator.go), each with the
; cell after it that the renderer pads, unstyled; the ascii ones are
; tree(1)'s --charset=ascii.
; The selection is bold, as bubbles' table draws it.  confirm's prompt is
; #7571F9; a style holds 0-255, and that colour's nearest in the 6x6x6 cube
; (levels 0 95 135 175 215 255: 117 -> 135, 113 -> 95, 249 -> 255) is
; 16 + 36x2 + 6x1 + 5 = 99.

(module tui/look)
(import x/type/class)
(import x/tui/style)

(def %lk-default
  (list (list (lit cursor)       (Style make () 212 ()))
        (list (lit selected)     (Style make (lit (bold)) 212 ()))
        (list (lit header)       (Style make () 99 ()))
        (list (lit prompt)       (Style make (lit (bold)) 99 ()))
        (list (lit button)       (Style make () 230 212))
        (list (lit button-off)   (Style make () 254 235))
        (list (lit faint)        (Style make () 240 ()))
        (list (lit match)        (Style make () 212 ()))
        (list (lit help)         (Style make () 241 ()))
        (list (lit line-number)  (Style make () 237 ()))
        (list (lit border)       (lit rounded))
        (list (lit border-style) (Style make () 212 ()))
        (list (lit cursor-mark)  "> ")
        (list (lit mark)         "✓ ")
        (list (lit unmark)       "• ")
        (list (lit ellipsis)     "…")
        (list (lit prompt-mark)  "> ")
        (list (lit placeholder)  "Filter...")
        (list (lit scroll-thumb)       "┃")
        (list (lit scroll-track)       "│")
        (list (lit scroll-thumb-row)   "━")
        (list (lit scroll-track-row)   "─")
        (list (lit scroll-thumb-style) (Style make () 212 ()))
        (list (lit scroll-track-style) (Style make () 237 ()))
        (list (lit spinner)            (lit dot))
        (list (lit spinner-style)      (Style make () 212 ()))
        (list (lit tree-branch)        "├── ")
        (list (lit tree-last)          "└── ")
        (list (lit tree-indent)        "│   ")
        (list (lit tree-space)         "    ")
        (list (lit tree-style)         0)
        (list (lit header-mark)        (Style make (lit (bold)) 212 ()))))
; What (Look ascii) puts in place: every glyph is ASCII.
(def %lk-ascii
  (list (list (lit border)   (lit ascii))
        (list (lit mark)     "* ")
        (list (lit unmark)   "- ")
        (list (lit ellipsis) "...")
        (list (lit scroll-thumb)     "#")
        (list (lit scroll-track)     "|")
        (list (lit scroll-thumb-row) "#")
        (list (lit scroll-track-row) "-")
        (list (lit spinner)          (lit line))
        (list (lit tree-branch)      "|-- ")
        (list (lit tree-last)        "`-- ")
        (list (lit tree-indent)      "|   ")))

(def %lk-get
  (fn (self l name)
    (match ((eq? l ()) (Err raise (lit value) "Look: no such name" name))
           ((eq? (first (first l)) name) (first (rest (first l))))
           (#t (self (rest l) name)))))
(def %lk-has? (fn (self l name) (match ((eq? l ()) #f) ((eq? (first (first l)) name) #t) (#t (self (rest l) name)))))
(def %lk-set
  (fn (self l name value)
    (match ((eq? (first (first l)) name) (pair (list name value) (rest l)))
           (#t (pair (first l) (self (rest l) name value))))))
(def %lk-append (fn (self a b) (match ((eq? a ()) b) (#t (pair (first a) (self (rest a) b))))))
(def %lk-with
  (fn (_ l name value)
    (match ((%lk-has? l name) (%lk-set l name value))
           (#t (%lk-append l (list (list name value)))))))
(def %lk-names (fn (self l) (match ((eq? l ()) ()) (#t (pair (first (first l)) (self (rest l)))))))
(def %lk-over
  (fn (self l changes)
    (match ((eq? changes ()) l)
           (#t (self (%lk-with l (first (first changes)) (first (rest (first changes)))) (rest changes))))))

(def-class Look ()
  (doc "The styles and glyphs widgets are drawn with, by name: gum's by default, or with every glyph ASCII."
    (example "(Look get (Look default) 'border)" "'rounded")
    (see default) (see ascii) (see get) (see with) (see names))
  (static
    (method default (self)
      (doc "gum's look: cursor, selected, header, prompt, button, button-off, faint, match, help, line-number, border-style, scroll-thumb-style, scroll-track-style, spinner-style, tree-style and header-mark are styles; border is a border kind; spinner is a kind (tui/spinner); cursor-mark, mark, unmark, ellipsis, prompt-mark, scroll-thumb, scroll-track, scroll-thumb-row, scroll-track-row, tree-branch, tree-last, tree-indent and tree-space are glyphs; placeholder is a text."
        (returns LIST "A look")
        (example "(Look get (Look default) 'mark)" "\"✓ \"")
        (example "(Style fg (Look get (Look default) 'cursor))" "212"))
      %lk-default)
    (method ascii (self (param look LIST "A look"))
      (doc "LOOK with every glyph ASCII: an ascii border, \"* \" and \"- \" for the marks, \"...\" for the ellipsis, \"#\" for a scrollbar's thumb, \"|\" and \"-\" for its track, the line spinner, \"|-- \", \"`-- \" and \"|   \" for a tree. Its styles are LOOK's."
        (returns LIST "A look")
        (example "(Look get (Look ascii (Look default)) 'ellipsis)" "\"...\"")
        (example "(Look get (Look ascii (Look default)) 'border)" "'ascii"))
      (%lk-over look %lk-ascii))
    (method get (self (param look LIST "A look") (param name SYMBOL "A name in it"))
      (doc "NAME's value in LOOK. Raises a label 'value for a name LOOK does not have."
        (returns ANY "A style, a border kind or a glyph")
        (example "(Look get (Look default) 'cursor-mark)" "\"> \""))
      (%lk-get look name))
    (method with (self (param look LIST "A look") (param name SYMBOL "A name")
                       (param value ANY "Its value"))
      (doc "A copy of LOOK with NAME's value VALUE, the name added at the end if LOOK does not have it. LOOK itself is not changed."
        (returns LIST "A look")
        (example "(Look get (Look with (Look default) 'border 'double) 'border)" "'double")
        (example "(Look get (Look with (Look default) 'board 230) 'board)" "230"))
      (%lk-with look name value))
    (method names (self (param look LIST "A look"))
      (doc "The names in LOOK, in order."
        (returns LIST "Symbols")
        (example "(first (Look names (Look default)))" "'cursor"))
      (%lk-names look))))

(provide tui/look Look)
