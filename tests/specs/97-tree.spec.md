# tui/tree
# @weight 1

A Tree draws nodes under nodes, each under its branch, as Lip Gloss draws a tree.

## the tile

### the root, then each child after its ancestors' indents and its branch

```x
(Tile string (Tree tile '("src" ("lib" ("tile.x") ("tree.x")) ("README.md")) (Look default)))
```
---
    "src           \n├── lib       \n│   ├── tile.x\n│   └── tree.x\n└── README.md "

### an empty root has no line; a leaf alone is its label

```x
(let ((a (Look ascii (Look default))))
  (list (Tile string (Tree tile '("" ("a") ("b" ("c"))) a))
        (Tile string (Tree tile '("x") a))
        (Tree rows '("") a)))
```
---
    ("|-- a    \n`-- b    \n    `-- c" "x" ())

## the rows

### prefix, label and path for each line

```x
(Tree rows '("src" ("lib" ("tile.x") ("tree.x")) ("README.md")) (Look default))
```
---
    (("" "src" ()) ("├── " "lib" (0)) ("│   ├── " "tile.x" (0 0)) ("│   └── " "tree.x" (0 1)) ("└── " "README.md" (1)))

### under a last child the indent is blank

```x
(let ((rows (Tree rows '("r" ("a" ("b" ("c"))) ("d")) (Look ascii (Look default)))))
  (list (%map (fn (_ r) (first r)) rows)
        (%map (fn (_ r) (first (rest (rest r)))) rows)))
```
---
    (("" "|-- " "|   `-- " "|       `-- " "`-- ") (() (0) (0 0) (0 0 0) (1)))

## styles

### the branches in the look's tree-style, a label's runs in their own

```x
(let ((l (Look with (Look default) 'tree-style (Style make () 240 ())))
      (s (Screen make 1 8)))
  (Tile draw (Tree tile (list "" (list (list (list "ok" (Style make () 99 ()))))) l) s 0 0)
  (list (Screen row-text s 0) (Style fg (Screen style-at s 0 0)) (Style fg (Screen style-at s 0 4))))
```
---
    ("└── ok  " 240 99)
