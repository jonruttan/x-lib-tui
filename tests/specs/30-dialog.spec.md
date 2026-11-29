# tui/dialog
# @weight 1

A Dialog is a box of text answered by a key.  It reads no key itself: each
case hands it one.

## keys

### with no choices any key closes it

```x
(let ((d (Dialog make "Help" (list "q  quit") ())))
  (list (Dialog key d 32) (Dialog key d 113)))
```
---
    ('closed 'closed)

### with choices, a choice's key answers its value and another key nothing

```x
(let ((d (Dialog make "" (list "Save?") (list (list 121 "y yes" 'yes) (list 110 "n no" 'no)))))
  (list (Dialog key d 121) (Dialog key d 110) (null? (Dialog key d 120))))
```
---
    ('yes 'no #t)

## the box

### lines a cell in from the border, the title in the top edge

```x
(Tile string (Dialog tile (Dialog make "Keys" (list "q  quit" "?  help") ()) 'rounded 0))
```
---
    "╭ Keys ───╮\n│ q  quit │\n│ ?  help │\n╰─────────╯"

### choices centred under a blank line

```x
(Tile string (Dialog tile (Dialog make "" (list "Save the file?") (list (list 121 "y yes" #t) (list 110 "n no" #f))) 'ascii 0))
```
---
    "+----------------+\n| Save the file? |\n|                |\n|  y yes  n no   |\n+----------------+"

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
