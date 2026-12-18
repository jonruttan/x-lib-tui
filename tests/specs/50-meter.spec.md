# tui/meter
# @weight 1

A Meter shows amounts of a total as a bar.  Every amount is an integer.

## a bar across

### ascii: a part's share in whole cells, the rest the track

```x
(list (Tile string (Meter bar 8 4 '((2 0)) 'ascii 0))
      (Tile string (Meter bar 8 4 '((0 0)) 'ascii 0))
      (Tile string (Meter bar 8 4 '((4 0)) 'ascii 0))
      (Tile string (Meter bar 8 4 '((9 0)) 'ascii 0))
      (Tile string (Meter bar 8 0 '((2 0)) 'ascii 0))
      (Tile string (Meter bar 8 4 () 'ascii 0))
      (Tile width (Meter bar 0 4 '((2 0)) 'ascii 0)))
```
---
    ("||||    " "        " "||||||||" "||||||||" "        " "        " 0)

### several parts follow one another, each in its own style

```x
(let ((red (Style make () 1 ())) (green (Style make () 2 ())))
  (let ((s (Screen make 1 10)))
    (Tile draw (Meter bar 10 100 (list (list 30 red) (list 25 green)) 'ascii 0) s 0 0)
    (list (Screen row-text s 0)
          (Style fg (Screen style-at s 0 2)) (Style fg (Screen style-at s 0 3)) (Style fg (Screen style-at s 0 4))
          (null? (Style fg (Screen style-at s 0 5))))))
```
---
    ("|||||     " 1 2 2 #t)

### block: one part ends in an eighth of a cell

```x
(list (Tile string (Meter bar 4 32 '((8 0)) 'block 0))
      (Tile string (Meter bar 4 32 '((9 0)) 'block 0))
      (Tile string (Meter bar 4 32 '((15 0)) 'block 0))
      (Tile string (Meter bar 4 32 '((32 0)) 'block 0))
      (Tile string (Meter bar 4 32 '((8 0) (8 0)) 'block 0)))
```
---
    ("█   " "█▏  " "█▉  " "████" "██  ")

### the eighth takes the part's foreground and the track's background

```x
(let ((s (Screen make 1 4)))
  (Tile draw (Meter bar 4 32 (list (list 9 (Style make () 2 ()))) 'block (Style make () () 8)) s 0 0)
  (list (Style fg (Screen style-at s 0 0)) (Style fg (Screen style-at s 0 1)) (Style bg (Screen style-at s 0 1))
        (Style bg (Screen style-at s 0 3))))
```
---
    (2 2 8 8)

### another kind is refused

```x
(guard (e (Err label e)) (Meter bar 4 4 '((2 0)) 'dots 0))
```
---
    'value

## a gauge

### a label, the bar in brackets, a text over its end

```x
(list (Tile string (Meter gauge 14 "CPU" 100 '((50 0)) "50%" 'ascii 0))
      (Tile string (Meter gauge 14 "Mem" 100 '((100 0)) "" 'ascii 0))
      (Tile string (Meter gauge 9 "Swp" 100 '((50 0)) "1.2G/8G" 'ascii 0))
      (Tile string (Meter gauge 4 "Tasks" 100 '((50 0)) "x" 'ascii 0)))
```
---
    ("CPU[||||  50%]" "Mem[|||||||||]" "Swp[1.2G]" "Task")

### the text takes the style of the bar under it

```x
(let ((red (Style make () 1 ())) (s (Screen make 1 14)))
  (Tile draw (Meter gauge 14 "CPU" 100 (list (list 80 red)) "50%" 'ascii 0) s 0 0)
  (list (Screen row-text s 0)
        (Style fg (Screen style-at s 0 9)) (Style fg (Screen style-at s 0 10))
        (null? (Style fg (Screen style-at s 0 11))) (null? (Style fg (Screen style-at s 0 12)))))
```
---
    ("CPU[||||||50%]" 1 1 #t #t)

### block: over the eighth, the part's foreground and the track's background

```x
(let ((red (Style make () 1 ())) (track (Style make () () 8)) (s (Screen make 1 14)))
  (Tile draw (Meter gauge 14 "CPU" 100 (list (list 80 red)) "50%" 'block track) s 0 0)
  (list (Screen row-text s 0)
        (Style fg (Screen style-at s 0 10)) (null? (Style bg (Screen style-at s 0 10)))
        (Style fg (Screen style-at s 0 11)) (Style bg (Screen style-at s 0 11))
        (null? (Style fg (Screen style-at s 0 12))) (Style bg (Screen style-at s 0 12))))
```
---
    ("CPU[██████50%]" 1 #t 1 8 #t 8)

### a label of runs keeps their styles

```x
(let ((cyan (Style make () 6 ())) (s (Screen make 1 10)))
  (Tile draw (Meter gauge 10 (list (list "C" cyan) (list "PU" 0)) 100 '((50 0)) "" 'ascii 0) s 0 0)
  (list (Screen row-text s 0)
        (Style fg (Screen style-at s 0 0)) (null? (Style fg (Screen style-at s 0 1)))
        (Tile string (Meter gauge 3 '(("C" 0) ("PU" 0)) 100 '((50 0)) "" 'ascii 0))))
```
---
    ("CPU[||   ]" 6 #t "CPU")

## a column

### filled from the bottom, one part ending in an eighth

```x
(list (Tile string (Meter column 3 24 '((0 0)) 0))
      (Tile string (Meter column 3 24 '((10 0)) 0))
      (Tile string (Meter column 3 24 '((24 0)) 0))
      (Tile string (Meter column 4 4 '((1 0) (2 0)) 0))
      (Tile width (Meter column 3 24 '((10 0)) 0)))
```
---
    (" \n \n " " \n▂\n█" "█\n█\n█" " \n█\n█\n█" 1)

## a percentage

### rounded down, kept between 0% and 100%

```x
(list (Meter percent 5 12) (Meter percent 12 12) (Meter percent 13 12) (Meter percent -1 12) (Meter percent 9 0))
```
---
    ("41%" "100%" "100%" "0%" "0%")
