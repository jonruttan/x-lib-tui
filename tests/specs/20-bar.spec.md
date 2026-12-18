# tui/bar
# @weight 1

A Bar answers a tile one line high.  The cases read it back as a string.

## a line

### a start, a middle and an end

```x
(list (Tile string (Bar line 11 "ab" "mid" "yz" 0))
      (Tile string (Bar line 9 "ab" () () 0))
      (Tile string (Bar line 9 () () "yz" 0))
      (Tile string (Bar line 9 () "mid" () 0))
      (Tile width (Bar line 9 "" "" "" 0)))
```
---
    ("ab  mid  yz" "ab       " "       yz" "   mid   " 9)

### short of room: the middle goes, then the start is cut, the end stays

```x
(list (Tile string (Bar line 9 "abc" "mid" "xyz" 0))
      (Tile string (Bar line 8 "a long name" "mid" "3/9" 0))
      (Tile string (Bar line 3 "a long name" () "3/9" 0))
      (Tile string (Bar line 2 "name" () "3/9" 0)))
```
---
    ("abc   xyz" "a l… 3/9" "3/9" "3/")

### parts as runs keep their styles; a text part and the cells between take the bar's

```x
(let ((bold (Style make '(bold) () ())) (rev (Style make '(reverse) () ())))
  (let ((b (Bar line 6 (list (list "a" bold)) () "z" rev)))
    (let ((s (Screen make 1 6)))
      (Tile draw b s 0 0)
      (list (Screen row-text s 0) (Style has? (Screen style-at s 0 0) 'bold)
            (Style has? (Screen style-at s 0 2) 'reverse) (Style has? (Screen style-at s 0 5) 'reverse)))))
```
---
    ("a    z" #t #t #t)

## a key strip

### whole pairs that fit, two cells between

```x
(let ((pairs '(("q" "quit") ("?" "help") ("F5" "tree"))))
  (list (Tile string (Bar keys 26 pairs 0 0))
        (Tile string (Bar keys 16 pairs 0 0))
        (Tile string (Bar keys 10 pairs 0 0))
        (Tile string (Bar keys 4 pairs 0 0))))
```
---
    ("q quit  ? help  F5 tree   " "q quit  ? help  " "q quit    " "    ")

## htop's strip

### a key and its label meet, pairs meet; whole pairs that fit

```x
(let ((pairs '(("F1" "Help  ") ("F3" "Search") ("F10" "Quit  "))))
  (list (Tile string (Bar strip 25 pairs 0 0))
        (Tile string (Bar strip 20 pairs 0 0))
        (Tile string (Bar strip 7 pairs 0 0))))
```
---
    ("F1Help  F3SearchF10Quit  " "F1Help  F3Search    " "       ")

### a key in its style, the label and the cells after in theirs

```x
(let ((k (Style make () 7 ())) (l (Style make () () 6)) (s (Screen make 1 10)))
  (Tile draw (Bar strip 10 '(("F1" "Help")) k l) s 0 0)
  (list (Screen row-text s 0)
        (Style fg (Screen style-at s 0 1)) (null? (Style bg (Screen style-at s 0 1)))
        (null? (Style fg (Screen style-at s 0 2))) (Style bg (Screen style-at s 0 2))
        (Style bg (Screen style-at s 0 9))))
```
---
    ("F1Help    " 7 #t #t 6 6)
