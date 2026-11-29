# tui/tile
# @weight 1

A Tile is a rectangle of styled text: a width and lines of (TEXT STYLE)
runs, every line exactly the width.  The cases read a tile back as a
string, a newline between its lines.

## making one

### a text's lines, as wide as the widest

```x
(let ((b (Tile text "ab\ncde\n" 0))) (list (Tile width b) (Tile height b) (Tile string b)))
```
---
    (3 3 "ab \ncde\n   ")

### lines of runs, a wide character two cells

```x
(let ((b (Tile lines (list (list (list "a" 0) (list "中" 0)) (list (list "b" 0))))))
  (list (Tile width b) (Tile string b)))
```
---
    (3 "a中\nb  ")

## sizing

### cut or filled to a width and a height

```x
(list (Tile string (Tile size (Tile text "abcdef\ngh\nij" 0) 4 2 'left 'top))
      (Tile string (Tile size (Tile text "ab" 0) 4 3 'centre 'middle))
      (Tile string (Tile size (Tile text "ab" 0) 5 2 'right 'bottom)))
```
---
    ("abcd\ngh  " "    \n ab \n    " "     \n   ab")

### a wide character cut at the edge leaves a space

```x
(Tile string (Tile size (Tile text "a中" 0) 2 1 'left 'top))
```
---
    "a "

### another alignment is refused

```x
(list (guard (e (Err label e)) (Tile size (Tile text "a" 0) 3 1 'middle 'top))
      (guard (e (Err label e)) (Tile size (Tile text "a" 0) 3 2 'left 'centre)))
```
---
    ('value 'value)

## padding and borders

### blank cells around a tile

```x
(list (Tile string (Tile pad (Tile text "a" 0) 1 2 0 1 0))
      (Tile width (Tile margin (Tile text "a" 0) 1 2 1 2))
      (Tile height (Tile margin (Tile text "a" 0) 1 2 1 2)))
```
---
    ("    \n a  " 5 3)

### a border of each kind

```x
(%map (fn (_ k) (Tile string (Tile border (Tile text "a" 0) k 0))) (Border kinds))
```
---
    ("┌─┐\n│a│\n└─┘" "╭─╮\n│a│\n╰─╯" "┏━┓\n┃a┃\n┗━┛" "╔═╗\n║a║\n╚═╝" "   \n a \n   " "+-+\n|a|\n+-+")

### a border there is not is refused

```x
(guard (e (Err label e)) (Tile border (Tile text "a" 0) 'dotted 0))
```
---
    'value

### a title set into the top edge, cut when it is too long

```x
(let ((b (Tile border (Tile text "abcdefgh" 0) 'ascii 0)))
  (list (first (Str8 split "\n" (Tile string (Tile titled b "t" 'left))))
        (first (Str8 split "\n" (Tile string (Tile titled b "t" 'right))))
        (first (Str8 split "\n" (Tile string (Tile titled b "t" 'centre))))
        (first (Str8 split "\n" (Tile string (Tile titled b "a long title" 'left))))
        (Tile string (Tile titled (Tile border (Tile text "a" 0) 'ascii 0) "t" 'left))))
```
---
    ("+ t -----+" "+----- t +" "+-- t ---+" "+ a long…+" "+-+\n|a|\n+-+")

## joining

### side by side, the shorter given blank lines

```x
(let ((a (Tile text "a\nb\nc" 0)) (d (Tile text "d" 0)))
  (list (Tile string (Tile beside (list a d) 'top))
        (Tile string (Tile beside (list a d) 'middle))
        (Tile string (Tile beside (list a d) 'bottom))
        (Tile width (Tile beside () 'top))))
```
---
    ("ad\nb \nc " "a \nbd\nc " "a \nb \ncd" 0)

### stacked, the narrower filled

```x
(let ((a (Tile text "abc" 0)) (d (Tile text "d" 0)))
  (list (Tile string (Tile stack (list a d) 'left))
        (Tile string (Tile stack (list a d) 'right))
        (Tile string (Tile stack (list a d) 'centre))))
```
---
    ("abc\nd  " "abc\n  d" "abc\n d ")

## showing

### drawn on a screen over what is there, cut at its edges

```x
(let ((s (Screen make 3 6)))
  (Screen put s 1 0 "......" 0)
  (Tile draw (Tile border (Tile text "ab" (Style make '(bold) () ())) 'ascii 0) s 0 3)
  (list (Screen row-text s 0) (Screen row-text s 1) (Screen row-text s 2)
        (Style has? (Screen style-at s 1 4) 'bold) (Style has? (Screen style-at s 1 3) 'bold)))
```
---
    ("   +--" "...|ab" "   +--" #t #f)

### as a string, a styled run between its escape and a reset

```x
(Tile string (Tile beside (list (Tile text "a" 0) (Tile text "b" (Style make '(bold) () ()))) 'top))
```
---
    "a\x1b[0;1mb\x1b[0m"
