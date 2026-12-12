# tui/scrollbar
# @weight 1

A Scrollbar shows where the view is in what it scrolls, as a column or a row.

## the thumb

### at the start, at the end, at least one cell

```x
(let ((a (Look with (Look with (Look ascii (Look default)) 'scroll-thumb-style 0) 'scroll-track-style 0)))
  (list (Tile string (Scrollbar column 4 8 0 4 a))
        (Tile string (Scrollbar column 4 8 4 4 a))
        (Tile string (Scrollbar column 4 100 0 10 a))
        (Tile string (Scrollbar column 4 100 90 10 a))))
```
---
    ("#\n#\n|\n|" "|\n|\n#\n#" "#\n|\n|\n|" "|\n|\n|\n#")

### its length is the track's share of what is in view

```x
(let ((a (Look with (Look with (Look ascii (Look default)) 'scroll-thumb-style 0) 'scroll-track-style 0)))
  (list (Tile string (Scrollbar row 10 30 0 10 a))
        (Tile string (Scrollbar row 10 20 0 15 a))))
```
---
    ("###-------" "#######---")

### between the ends: rounded to the nearest, kept off the ends

```x
(let ((a (Look with (Look with (Look ascii (Look default)) 'scroll-thumb-style 0) 'scroll-track-style 0)))
  (%map (fn (_ at) (Tile string (Scrollbar row 6 100 at 10 a))) '(0 1 27 45 89 90)))
```
---
    ("#-----" "-#----" "--#---" "---#--" "----#-" "-----#")

### a start before the first or past the last is kept in range

```x
(let ((a (Look with (Look with (Look ascii (Look default)) 'scroll-thumb-style 0) 'scroll-track-style 0)))
  (list (Tile string (Scrollbar row 4 8 -3 4 a))
        (Tile string (Scrollbar row 4 8 99 4 a))))
```
---
    ("##--" "--##")

## nothing to scroll

### blank, the same size

```x
(let ((a (Look with (Look with (Look ascii (Look default)) 'scroll-thumb-style 0) 'scroll-track-style 0)))
  (list (Tile string (Scrollbar row 4 3 0 4 a))
        (Tile string (Scrollbar row 4 4 0 4 a))
        (Tile string (Scrollbar row 4 0 0 0 a))
        (Tile string (Scrollbar column 2 1 0 5 a))))
```
---
    ("    " "    " "    " " \n ")

## sizes

### a column one cell wide, a row one line high

```x
(let ((a (Look with (Look with (Look ascii (Look default)) 'scroll-thumb-style 0) 'scroll-track-style 0)))
  (list (Tile width (Scrollbar column 3 9 0 3 a)) (Tile height (Scrollbar column 3 9 0 3 a))
        (Tile width (Scrollbar row 5 9 0 3 a)) (Tile height (Scrollbar row 5 9 0 3 a))
        (Tile height (Scrollbar column 0 9 0 3 a)) (Tile width (Scrollbar row 0 9 0 3 a))))
```
---
    (1 3 5 1 0 0)

## the default look

### heavy thumb, light track, in 212 and 237

```x
(let ((s (Screen make 2 5)))
  (Tile draw (Scrollbar row 4 8 0 4 (Look default)) s 0 0)
  (Tile draw (Scrollbar column 2 4 2 2 (Look default)) s 0 4)
  (list (Screen row-text s 0) (Screen row-text s 1)
        (Style fg (Screen style-at s 0 0)) (Style fg (Screen style-at s 0 3))
        (Style fg (Screen style-at s 0 4)) (Style fg (Screen style-at s 1 4))))
```
---
    ("━━──│" "    ┃" 212 237 237 212)
