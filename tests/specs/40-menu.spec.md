# tui/menu
# @weight 1

A Menu is a list of items answered by keys.  It reads no key itself: each
case hands it one, with the rows it is drawn on.  `shown` draws a menu on a
screen in a look whose selected style is reversed, and answers each row's
text and whether its last cell is reversed.

## picking one

### enter answers the item under the cursor; escape, interrupt and abort cancel

```x
(let ((m (Menu make '(("one" 1) ("two" 2) ("three" 3)) 0)))
  (list (Menu key m 'enter 5)
        (do (Menu key m 'down 5) (Menu key m 'enter 5))
        (Menu key m 'escape 5) (Menu key m 'interrupt 5) (Menu key m 'abort 5)
        (null? (Menu key m "x" 5))))
```
---
    (1 2 'cancel 'cancel 'cancel #t)

### the cursor stops at the ends

```x
(let ((m (Menu make '(("one" 1) ("two" 2) ("three" 3)) 0)))
  (list (do (Menu key m 'up 5) (Menu cursor m))
        (do (Menu key m 'down 5) (Menu key m 'down 5) (Menu key m 'down 5) (Menu cursor m))
        (do (Menu key m 'home 5) (Menu cursor m))
        (do (Menu key m 'end 5) (Menu cursor m))))
```
---
    (0 2 0 2)

### an empty menu answers nothing to enter

```x
(let ((m (Menu make () 0)))
  (list (null? (Menu key m 'enter 5)) (do (Menu key m 'down 5) (Menu cursor m)) (Menu key m 'escape 5)))
```
---
    (#t 0 'cancel)

## scrolling

### the first row shown moves only when the cursor leaves the rows

```x
(let ((m (Menu make '(("a" 1) ("b" 2) ("c" 3) ("d" 4) ("e" 5) ("f" 6)) 0)))
  (list (do (Menu key m 'down 3) (Menu key m 'down 3) (list (Menu cursor m) (Menu top m)))
        (do (Menu key m 'down 3) (list (Menu cursor m) (Menu top m)))
        (do (Menu key m 'up 3) (list (Menu cursor m) (Menu top m)))
        (do (Menu key m 'up 3) (Menu key m 'up 3) (list (Menu cursor m) (Menu top m)))))
```
---
    ((2 0) (3 1) (2 1) (0 0))

### page keys move a screen of rows; go! puts the cursor on an item

```x
(let ((m (Menu make '(("a" 1) ("b" 2) ("c" 3) ("d" 4) ("e" 5) ("f" 6)) 0)))
  (list (do (Menu key m 'page-down 3) (list (Menu cursor m) (Menu top m)))
        (do (Menu key m 'page-down 3) (list (Menu cursor m) (Menu top m)))
        (do (Menu key m 'page-up 3) (list (Menu cursor m) (Menu top m)))
        (do (Menu go! m 4 3) (list (Menu cursor m) (Menu top m)))
        (do (Menu go! m 99 3) (list (Menu cursor m) (Menu top m)))))
```
---
    ((3 1) (5 3) (2 2) (4 2) (5 3))

## marking

### a space marks and unmarks; enter answers the marked values in the items' order

```x
(let ((m (Menu make '(("one" 1) ("two" 2) ("three" 3)) ())))
  (Menu key m 'end 5) (Menu key m " " 5)
  (Menu key m 'home 5) (Menu key m " " 5)
  (list (Menu marked m) (Menu key m 'enter 5)
        (do (Menu key m " " 5) (Menu marked m))))
```
---
    ((1 3) (1 3) (3))

### no more than the limit are marked, and a menu that picks one marks none

```x
(let ((two (Menu make '(("one" 1) ("two" 2) ("three" 3)) 2)) (one (Menu make '(("one" 1) ("two" 2)) 0)))
  (Menu key two " " 5) (Menu key two 'down 5) (Menu key two " " 5) (Menu key two 'down 5) (Menu key two " " 5)
  (Menu key one " " 5)
  (list (Menu marked two) (Menu marked one) (null? (Menu key (Menu make '(("one" 1)) ()) 'enter 5))))
```
---
    ((1 2) () #t)

## new items

### the cursor keeps its place, or takes the last item; marks are dropped

```x
(let ((m (Menu make '(("a" 1) ("b" 2) ("c" 3) ("d" 4)) ())))
  (Menu key m 'end 2) (Menu key m " " 2)
  (list (list (Menu cursor m) (Menu top m))
        (do (Menu items! m '(("a" 1) ("b" 2) ("c" 3) ("d" 4) ("e" 5)) 2) (list (Menu cursor m) (Menu top m) (Menu marked m)))
        (do (Menu items! m '(("a" 1) ("b" 2)) 2) (list (Menu cursor m) (Menu top m)))
        (do (Menu items! m () 2) (list (Menu cursor m) (Menu top m)))))
```
---
    ((3 2) (3 2 ()) (1 0) (0 0))

## the tile

### an item a line from the first shown, the cursor's line in the selected style to the edge

```x
(def shown
  (fn (_ m w rows)
    (let ((s (Screen make rows w)))
      (Tile draw (Menu tile m w rows (Look with (Look default) 'selected (Style make '(reverse) () ()))) s 0 0)
      (%map (fn (_ r) (list (Screen row-text s r) (Style has? (Screen style-at s r (- w 1)) 'reverse)))
            (List range 0 rows)))))
(let ((m (Menu make '(("one" 1) ("two" 2) ("three" 3) ("four" 4)) 0)))
  (list (shown m 6 3)
        (do (Menu key m 'end 3) (shown m 6 3))))
```
---
    ((("one   " #t) ("two   " #f) ("three " #f)) (("two   " #f) ("three " #f) ("four  " #t)))

### rows past the last item are blank; a label too long is cut with an ellipsis

```x
(def shown
  (fn (_ m w rows)
    (let ((s (Screen make rows w)))
      (Tile draw (Menu tile m w rows (Look with (Look default) 'selected (Style make '(reverse) () ()))) s 0 0)
      (%map (fn (_ r) (Screen row-text s r)) (List range 0 rows)))))
(shown (Menu make '(("a long label" 1) ("b" 2)) 0) 6 3)
```
---
    ("a lon…" "b     " "      ")

### with marking, the mark before a marked item and as many blanks before the rest; a styled run keeps its style

```x
(let ((m (Menu make (list (list "one" 1) (list (list (list "two" (Style make '(bold) () ()))) 2)) ())))
  (Menu key m 'down 5) (Menu key m " " 5)
  (let ((s (Screen make 2 7)))
    (Tile draw (Menu tile m 7 2 (Look with (Look default) 'selected (Style make '(reverse) () ()))) s 0 0)
    (list (Screen row-text s 0) (Screen row-text s 1)
          (Style has? (Screen style-at s 1 2) 'bold) (Style has? (Screen style-at s 1 2) 'reverse)
          (Style has? (Screen style-at s 1 0) 'reverse) (Style has? (Screen style-at s 0 0) 'reverse))))
```
---
    ("  one  " "✓ two  " #t #f #t #f)

### the look's mark, ellipsis and selected style

```x
(let ((m (Menu make '(("one" 1) ("a long label" 2)) ()))
      (look (Look ascii (Look default))))
  (Menu key m 'down 5) (Menu key m " " 5)
  (let ((s (Screen make 2 8)))
    (Tile draw (Menu tile m 8 2 look) s 0 0)
    (list (Screen row-text s 0) (Screen row-text s 1)
          (Style fg (Screen style-at s 1 7)) (null? (Style fg (Screen style-at s 0 7))))))
```
---
    ("  one   " "* a l..." 212 #t)
