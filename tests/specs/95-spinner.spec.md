# tui/spinner
# @weight 1

A Spinner is a frame that turns while something runs, chosen by the time since it started.

## kinds

### bubbles' kinds, in its order

```x
(Spinner kinds)
```
---
    ('line 'dot 'minidot 'jump 'pulse 'points 'globe 'moon 'monkey 'meter 'hamburger 'ellipsis)

### each kind's rate and how many frames it has

```x
(list (%map (fn (_ k) (Spinner rate k)) (Spinner kinds))
      (%map (fn (_ k) (%length (Spinner frames k))) (Spinner kinds)))
```
---
    ((10 10 12 10 8 7 4 8 3 7 3 3) (4 8 10 7 4 4 3 8 3 7 4 4))

### a kind not there raises

```x
(guard (e (Err label e)) (Spinner frames 'nope))
```
---
    'value

## the frame

### chosen by the time, round the frames again; a time before 0 is 0

```x
(list (%map (fn (_ ms) (Spinner frame 'line ms)) '(0 99 100 299 300 399 400 1250 -50))
      (Spinner frame 'minidot 1000) (Spinner frame 'moon 1000) (Spinner frame 'globe 500))
```
---
    (("|" "|" "/" "-" "\\" "\\" "|" "|" "|") "⠹" "🌑" "🌏")

## the line

### the frame padded to the widest, a cell, the title

```x
(let ((p (Look with (Look default) 'spinner-style 0)))
  (list (Tile string (Spinner line 'line 0 "Loading..." p))
        (Tile string (Spinner line 'ellipsis 0 "Wait" p))
        (Tile string (Spinner line 'ellipsis 1000 "Wait" p))
        (Tile string (Spinner line 'dot 0 () p))
        (Tile string (Spinner line 'line 0 "" p))
        (Tile width (Spinner line 'moon 0 "Hi" p))))
```
---
    ("| Loading..." "    Wait" "... Wait" "⣾ " "|" 5)

### the frame in the look's spinner-style, a title's runs in their own

```x
(let ((s (Screen make 1 8)))
  (Tile draw (Spinner line 'line 0 (list (list "ok" (Style make () 99 ()))) (Look default)) s 0 0)
  (list (Screen row-text s 0) (Style fg (Screen style-at s 0 0))
        (null? (Style fg (Screen style-at s 0 1))) (Style fg (Screen style-at s 0 2))))
```
---
    ("| ok    " 212 #t 99)

### the look's kind: dot, line when ascii

```x
(list (Look get (Look default) 'spinner) (Look get (Look ascii (Look default)) 'spinner))
```
---
    ('dot 'line)
