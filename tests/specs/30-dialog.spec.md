# tui/dialog
# @weight 1

A Dialog is a box of text answered by a key.  It reads no key itself: each
case hands it one, a symbol naming a key or the text typed, as (Term key)
answers them.

## keys

### with no choices any key closes it

```x
(let ((d (Dialog make "Help" (list "q  quit") ())))
  (list (Dialog key d " ") (Dialog key d 'enter) (Dialog key d 'escape)))
```
---
    ('closed 'closed 'closed)

### a choice's key answers its value, and another key nothing

```x
(let ((d (Dialog make "" (list "Save?") (list (list "y" "Yes" 'save) (list "n" "No" 'drop)))))
  (list (Dialog key d "y") (Dialog key d "n") (null? (Dialog key d "x")) (null? (Dialog key d 'up))))
```
---
    ('save 'drop #t #t)

### enter answers the selected choice; left and right move it and stop at the ends

```x
(let ((d (Dialog make "" (list "Pick") (list (list "a" "A" 1) (list "b" "B" 2) (list "c" "C" 3)))))
  (list (Dialog selected d) (Dialog key d 'enter)
        (null? (Dialog key d 'left)) (Dialog selected d)
        (do (Dialog key d 'right) (Dialog key d 'right) (Dialog key d 'right) (Dialog selected d))
        (Dialog key d 'enter)))
```
---
    (0 1 #t 0 2 3)

### Tab moves the selection on and around

```x
(let ((d (Dialog make "" (list "Pick") (list (list "a" "A" 1) (list "b" "B" 2)))))
  (list (do (Dialog key d 'complete) (Dialog selected d))
        (do (Dialog key d 'complete) (Dialog selected d))))
```
---
    (1 0)

### escape, interrupt and abort cancel

```x
(let ((d (Dialog confirm "" "Quit?")))
  (list (Dialog key d 'escape) (Dialog key d 'interrupt) (Dialog key d 'abort)))
```
---
    ('cancel 'cancel 'cancel)

### confirm answers #t or #f, Yes selected

```x
(list (Dialog key (Dialog confirm "" "Quit?") 'enter)
      (Dialog key (Dialog confirm "" "Quit?") "y")
      (Dialog key (Dialog confirm "" "Quit?") "n")
      (let ((d (Dialog confirm "" "Quit?"))) (Dialog key d 'right) (Dialog key d 'enter)))
```
---
    (#t #t #f #f)

## the box

### lines a cell in from the border, the title in the top edge

```x
(Tile string (Dialog tile (Dialog make "Keys" (list "q  quit" "?  help") ()) 'rounded 0))
```
---
    "╭ Keys ───╮\n│ q  quit │\n│ ?  help │\n╰─────────╯"

### choices centred under a blank line, the selected one reversed

```x
(let ((d (Dialog confirm "" "Save the file?")))
  (let ((s (Screen make 5 18)))
    (Dialog draw d s 'ascii 0)
    (list (Screen row-text s 1) (Screen row-text s 2) (Screen row-text s 3)
          (Style has? (Screen style-at s 3 6) 'reverse) (Style has? (Screen style-at s 3 11) 'reverse)
          (do (Dialog key d 'right) (Dialog draw d s 'ascii 0)
              (list (Style has? (Screen style-at s 3 6) 'reverse) (Style has? (Screen style-at s 3 11) 'reverse))))))
```
---
    ("| Save the file? |" "|                |" "|    Yes  No     |" #t #f (#f #t))

### drawn in the middle of a screen, over what is there

```x
(let ((s (Screen make 5 12)))
  (Screen put s 2 0 "............" 0)
  (Dialog draw (Dialog make "" (list "hi") ()) s 'ascii 0)
  (list (Screen row-text s 0) (Screen row-text s 1) (Screen row-text s 2) (Screen row-text s 3)))
```
---
    ("            " "   +----+   " "...| hi |..." "   +----+   ")

### one larger than the screen is drawn from its top left

```x
(let ((s (Screen make 2 4)))
  (Dialog draw (Dialog make "" (list "hello") ()) s 'ascii 0)
  (list (Screen row-text s 0) (Screen row-text s 1)))
```
---
    ("+---" "| he")
