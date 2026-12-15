# tui/look
# @weight 1

A Look holds the styles and glyphs widgets are drawn with, by name.

## the default

### gum's colours, a rounded border, choose's marks

```x
(let ((l (Look default)))
  (list (Style fg (Look get l 'cursor))
        (Style has? (Look get l 'selected) 'bold) (Style fg (Look get l 'selected))
        (Style fg (Look get l 'header))
        (Style has? (Look get l 'prompt) 'bold) (Style fg (Look get l 'prompt))
        (Style fg (Look get l 'button)) (Style bg (Look get l 'button))
        (Style fg (Look get l 'button-off)) (Style bg (Look get l 'button-off))
        (Style fg (Look get l 'faint)) (Style fg (Look get l 'help)) (Style fg (Look get l 'line-number))
        (Look get l 'border) (Style fg (Look get l 'border-style))))
```
---
    (212 #t 212 99 #t 99 230 212 254 235 240 241 237 'rounded 212)

### every name, in order

```x
(Look names (Look default))
```
---
    ('cursor 'selected 'header 'prompt 'button 'button-off 'faint 'match 'help 'line-number 'border 'border-style 'cursor-mark 'mark 'unmark 'ellipsis 'prompt-mark 'placeholder 'scroll-thumb 'scroll-track 'scroll-thumb-row 'scroll-track-row 'scroll-thumb-style 'scroll-track-style 'spinner 'spinner-style 'tree-branch 'tree-last 'tree-indent 'tree-space 'tree-style 'header-mark)

## ascii

### the glyphs change, the styles stay

```x
(let ((l (Look ascii (Look default))))
  (list (Look get l 'border) (Look get l 'mark) (Look get l 'unmark) (Look get l 'ellipsis)
        (Look get l 'cursor-mark) (= (Look get l 'cursor) (Look get (Look default) 'cursor))
        (= (%length (Look names l)) (%length (Look names (Look default))))))
```
---
    ('ascii "* " "- " "..." "> " #t #t)

## with

### a copy with one name changed or added; the look itself unchanged

```x
(let ((l (Look default)))
  (let ((m (Look with (Look with l 'cursor-mark "→ ") 'board 230)))
    (list (Look get m 'cursor-mark) (Look get m 'board) (Look get l 'cursor-mark)
          (%length (Look names m)))))
```
---
    ("→ " 230 "> " 33)

### a name not there raises

```x
(guard (e (Err label e)) (Look get (Look default) 'nope))
```
---
    'value
