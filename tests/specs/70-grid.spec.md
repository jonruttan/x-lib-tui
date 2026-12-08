# tui/grid
# @weight 1

A Grid draws rows under titled columns in a look, and moves by keys.  Its
header and border are styled, so the drawing cases read the text back from
a screen, a line a row.

## drawing

### a border, the titles, a rule, the rows; a column as wide as its widest

```x
(let ((text (fn (_ t) (let ((s (Screen make (Tile height t) (Tile width t))))
                        (Tile draw t s 0 0)
                        ((fn (go r) (match ((= r (Tile height t)) ()) (#t (pair (Screen row-text s r) (go (+ r 1)))))) 0))))
      (g (Grid make '(("name" () left) ("size" () right)) '(("a" "10") ("bcd" "2")) #t)))
  (text (Grid tile g 15 6 (Look ascii (Look default)))))
```
---
    ("+------+------+" "| name | size |" "+------+------+" "| a    |   10 |" "| bcd  |    2 |" "+------+------+")

### gum's look: rounded, and the cells past the border blank

```x
(let ((text (fn (_ t) (let ((s (Screen make (Tile height t) (Tile width t))))
                        (Tile draw t s 0 0)
                        ((fn (go r) (match ((= r (Tile height t)) ()) (#t (pair (Screen row-text s r) (go (+ r 1)))))) 0))))
      (g (Grid make '(("n" 3 centre)) '(("ab")) #f)))
  (text (Grid tile g 9 5 (Look default))))
```
---
    ("╭─────╮  " "│  n  │  " "├─────┤  " "│ ab  │  " "╰─────╯  ")

### lines past the rows are empty cells

```x
(let ((text (fn (_ t) (let ((s (Screen make (Tile height t) (Tile width t))))
                        (Tile draw t s 0 0)
                        ((fn (go r) (match ((= r (Tile height t)) ()) (#t (pair (Screen row-text s r) (go (+ r 1)))))) 0))))
      (g (Grid make '(("n" () left)) '(("a")) #f)))
  (text (Grid tile g 5 6 (Look ascii (Look default)))))
```
---
    ("+---+" "| n |" "+---+" "| a |" "|   |" "+---+")

### columns that do not fit are dropped; a first too wide is cut with the ellipsis

```x
(let ((text (fn (_ t) (let ((s (Screen make (Tile height t) (Tile width t))))
                        (Tile draw t s 0 0)
                        ((fn (go r) (match ((= r (Tile height t)) ()) (#t (pair (Screen row-text s r) (go (+ r 1)))))) 0))))
      (g (Grid make '(("name" () left) ("size" () right)) '(("a" "10")) #f)))
  (list (text (Grid tile g 10 4 (Look ascii (Look default))))
        (text (Grid tile g 6 2 (Look default)))
        (text (Grid tile g 4 2 (Look default)))))
```
---
    (("+------+  " "| name |  " "+------+  " "+------+  ") ("╭────╮" "│ n… │") ("    " "    "))

### the header, the cursor's row and the border take the look's styles

```x
(let ((g (Grid make '(("n" () left)) '(("a") ("b")) #t)))
  (let ((s (Screen make 6 5)))
    (Tile draw (Grid tile g 5 6 (Look default)) s 0 0)
    (list (Style fg (Screen style-at s 1 2)) (Style has? (Screen style-at s 1 2) 'bold)
          (Style fg (Screen style-at s 3 2)) (Style has? (Screen style-at s 3 2) 'bold)
          (Screen style-at s 4 2)
          (Style fg (Screen style-at s 0 0)) (Style fg (Screen style-at s 3 0)))))
```
---
    (99 #t 212 #t 0 212 212)

## keys

### a grid that picks: the cursor moves and enter answers its row

```x
(let ((g (Grid make '(("n" () left)) '(("a") ("b") ("c") ("d")) #t)))
  (list (Grid key g 'down 6) (Grid cursor g) (Grid key g 'enter 6)
        (do (Grid key g 'end 6) (list (Grid cursor g) (Grid top g)))
        (do (Grid key g 'page-up 6) (list (Grid cursor g) (Grid top g)))
        (do (Grid key g 'home 6) (Grid key g 'up 6) (Grid cursor g))
        (Grid key g 'escape 6)))
```
---
    (() 1 ("b") (3 2) (1 1) 0 ())

### a grid that does not pick scrolls, and enter answers nil

```x
(let ((g (Grid make '(("n" () left)) '(("a") ("b") ("c")) #f)))
  (list (do (Grid key g 'down 5) (Grid top g))
        (do (Grid key g 'end 5) (Grid top g))
        (do (Grid key g 'down 5) (Grid top g))
        (Grid key g 'enter 5) (Grid cursor g)
        (do (Grid go! g 1 5) (Grid top g))))
```
---
    (1 2 2 () 0 1)

### new rows keep the cursor on the list

```x
(let ((g (Grid make '(("n" () left)) '(("a") ("b") ("c")) #t)))
  (Grid key g 'end 6)
  (Grid rows! g '(("a")) 6)
  (list (Grid cursor g) (Grid top g) (Grid key g 'enter 6)))
```
---
    (0 0 ("a"))

## border joins

### where lines meet, by kind

```x
(list (Border joins 'normal) (Border joins 'double) (Border joins 'ascii))
```
---
    (("┬" "┴" "├" "┤" "┼") ("╦" "╩" "╠" "╣" "╬") ("+" "+" "+" "+" "+"))
