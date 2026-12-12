# tui/filter
# @weight 1

A Filter narrows a list by a query typed above it.  The query is an
editor/line Line.  The drawing cases read the text back from a screen, a
line a row.

## matching

### characters in order, either case; an unbroken run where there is one

```x
(list (Filter match "bn" "banana") (Filter match "AN" "banana") (Filter match "x" "banana")
      (Filter match "" "a") (Filter match "é" "café"))
```
---
    ((0 2) (1 2) #f () (3))

### unbroken runs first, then by where the match starts, then in order

```x
(let ((f (Filter make '(("xay" 1) ("ab" 2) ("a-b-x" 3) ("nope" 4) ("Bay" 5)) 0)))
  (list (do (Filter query! f "a") (Filter matches f))
        (do (Filter query! f "AB") (Filter matches f))
        (do (Filter query! f "") (Filter matches f))))
```
---
    ((1 2 0 4) (1 2) (0 1 2 3 4))

## keys

### the query is edited as a line is; backspace on an empty one does nothing

```x
(let ((f (Filter make '(("ab" 1) ("b" 2)) 0)))
  (list (Filter key f 'backspace 6)
        (do (Filter key f "b" 6) (Filter key f "x" 6) (Filter query f))
        (do (Filter key f 'backspace 6) (Filter key f 'left 6) (Filter key f "a" 6) (Filter query f))
        (Filter matches f)
        (do (Filter key f 'kill-bol 6) (Filter query f))))
```
---
    (() "bx" "ab" (0) "b")

### picking one: the cursor moves, typing puts it on the first match, enter answers

```x
(let ((f (Filter make '(("a" 1) ("b" 2) ("c" 3) ("d" 4) ("e" 5)) 0)))
  (list (do (Filter key f 'down 4) (Filter key f 'enter 4))
        (do (Filter key f 'page-down 4) (list (Filter cursor f) (Filter top f)))
        (do (Filter key f 'page-down 4) (list (Filter cursor f) (Filter top f)))
        (do (Filter key f "c" 4) (list (Filter cursor f) (Filter matches f) (Filter key f 'enter 4)))
        (do (Filter query! f "zz") (Filter key f 'enter 4))
        (Filter key f 'escape 4)))
```
---
    (2 (4 2) (4 2) (0 (2) 3) () 'cancel)

### marking: Tab marks up to the limit and moves down; marks outlast the query

```x
(let ((f (Filter make '(("a" 1) ("b" 2) ("c" 3)) 2)))
  (list (do (Filter key f 'complete 5) (Filter key f 'complete 5) (Filter key f 'complete 5)
            (list (Filter marked f) (Filter cursor f)))
        (Filter key f 'enter 5)
        (do (Filter key f 'up 5) (Filter key f 'complete 5) (Filter marked f))
        (do (Filter key f "c" 5) (Filter key f 'complete 5) (Filter key f 'enter 5))
        (Filter key (Filter make '(("a" 1) ("b" 2)) ()) 'enter 5)))
```
---
    (((1 2) 2) (1 2) (1) (1 3) (1))

### new items keep the query, the marks by value, and the cursor on the list

```x
(let ((f (Filter make '(("ab" 1) ("ac" 2) ("ad" 3)) ())))
  (Filter key f 'complete 6)
  (Filter key f "a" 6)
  (Filter key f 'down 6)
  (Filter key f 'down 6)
  (Filter items! f '(("x" 9) ("ab" 1) ("ad" 3)) 6)
  (list (Filter query f) (Filter matches f) (Filter marked f) (Filter cursor f)))
```
---
    ("a" (1 2) (1) 1)

## drawing

### the list: the cursor's mark, the marks, a label too long cut

```x
(let ((text (fn (_ t) (let ((s (Screen make (Tile height t) (Tile width t))))
                        (Tile draw t s 0 0)
                        ((fn (go r) (match ((= r (Tile height t)) ()) (#t (pair (Screen row-text s r) (go (+ r 1)))))) 0))))
      (f (Filter make '(("apple" 1) ("banana" 2) ("cherry" 3)) 0))
      (g (Filter make '(("ab" 1) ("cd" 2)) ())))
  (Filter query! f "an")
  (Filter key g 'complete 4)
  (list (text (Filter tile f 7 3 (Look default)))
        (text (Filter tile g 8 2 (Look ascii (Look default))))))
```
---
    (("> bana…" "       " "       ") ("  * ab  " "> - cd  "))

### the cursor's mark, the matched characters and the cursor's line take the look's styles

```x
(let ((f (Filter make '(("ab" 1) ("bc" 2)) 0)) (s (Screen make 2 6)))
  (Filter query! f "b")
  (Tile draw (Filter tile f 6 2 (Look default)) s 0 0)
  (list (Style fg (Screen style-at s 0 0))
        (Style fg (Screen style-at s 0 2)) (Style has? (Screen style-at s 0 2) 'bold)
        (Style has? (Screen style-at s 0 3) 'bold)
        (Screen style-at s 1 2) (Style fg (Screen style-at s 1 3))))
```
---
    (212 212 #f #t 0 212)

### draw!: the query's line over the list, the placeholder while it is empty

```x
(let ((f (Filter make '(("one" 1) ("two" 2)) 0)) (s (Screen make 3 12)))
  (list (Filter draw! f s 0 0 12 3 (Look default))
        (Screen row-text s 0) (Screen row-text s 1) (Screen row-text s 2)
        (Style has? (Screen style-at s 0 2) 'reverse) (Style fg (Screen style-at s 0 3)) (Style fg (Screen style-at s 0 0))
        (do (Filter key f "t" 3) (Filter draw! f s 0 0 12 3 (Look default)))
        (Screen row-text s 0) (Screen row-text s 1) (Screen row-text s 2)))
```
---
    (2 "> Filter... " "> one       " "  two       " #t 240 99 3 "> t         " "> two       " "            ")
