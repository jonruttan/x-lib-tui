# x-lib-tui

Terminal widgets for [x-lang](https://github.com/jonruttan/x-lang), written
in x: styled rectangles of text that are sized, bordered and joined, and the
widgets drawn with them.

x-lib-tui holds the bundle `tui`. It is a library: it has modules and no
entry. It draws on x-lang's own `x/tui`: `Screen`, `Style` and `Width`, and
on [x-lib-editor](https://github.com/jonruttan/x-lib-editor)'s
`editor/line` for a query typed.

- `tui/tile`, class `Tile`: a rectangle of styled text, after Lip Gloss. A
  tile is made from text or from lines of runs, sized to a width and height,
  padded, given a border, a title and a margin, joined beside others or
  stacked, then drawn on a `Screen` or written as a string.
- `tui/border`, class `Border`: the glyphs of each kind of border: `normal`,
  `rounded`, `thick`, `double`, `hidden` and `ascii`, and where lines
  inside one meet it or each other.
- `tui/bar`, class `Bar`: one row across. `Bar line` has a start, a middle
  and an end; short of room, the end is kept, the start cut with an ellipsis
  and the middle dropped. `Bar keys` is a strip of keys and what they do;
  `Bar strip` is htop's, a key and its label with nothing between.
- `tui/dialog`, class `Dialog`: a box of text over the screen, answered by a
  key the application hands it. With no choices any key closes it; with
  them, a choice's own key or Enter on the selected one answers, the arrows
  and Tab move the selection, and Escape cancels. `Dialog confirm` asks a
  yes or no. A key is a symbol naming one or the text typed, as
  `(Term key)` answers and `editor/line` takes.
- `tui/menu`, class `Menu`: a list of items, one under the cursor. Enter
  answers the item, or with marking the items a space has marked, up to a
  limit; the arrows, Page Up, Page Down, Home and End move the cursor, and
  the list scrolls only when the cursor leaves its rows. `Menu tile` draws
  it in a look: the cursor's line in its selected style, its mark and its
  ellipsis.
- `tui/meter`, class `Meter`: amounts of a total, all integers. `Meter bar`
  is one row, solid cells or htop's `|`, a single part ending in an eighth
  of a cell; `Meter column` is one cell wide, filled from the bottom;
  `Meter gauge` is htop's labelled row in brackets, its text over the bar in
  the bar's styles and its label text or styled runs; `Meter percent` is a
  whole percentage.
- `tui/look`, class `Look`: the styles and glyphs widgets are drawn with, by
  name. `Look default` is gum's; `Look ascii` puts ASCII in place of every
  glyph; `Look with` changes or adds one. An application takes a value with
  `Look get` and hands it to a widget.
- `tui/grid`, class `Grid`: rows of text under titled columns, drawn as gum
  draws a table, in a look. One that picks moves a cursor as Menu does and
  answers the row under it to Enter; one that does not scrolls. A column
  that does not fit is dropped, and those after it. A cell is a text or
  styled runs. `Grid plain` is drawn as htop draws its table: no border,
  the titles and the cursor filled edge to edge, the last column to the
  edge, and `Grid mark!` names the column whose title stands out.
- `tui/filter`, class `Filter`: a list narrowed by a query typed above it,
  as gum's filter. The query is x-lib-editor's `editor/line` Line, so it is
  edited as x-lang's own lines are. Its characters match a label in order,
  either case; unbroken runs come first. The arrows and pages move the
  cursor, Tab marks, Enter answers, and `Filter draw!` puts the query and
  the list on a `Screen`.
- `tui/scrollbar`, class `Scrollbar`: where the view is in what it scrolls.
  `Scrollbar column` is one cell wide, `Scrollbar row` one line high; the
  thumb is the share in view, in whole cells, at an end only when the view
  is. With nothing to scroll the bar is blank. Its glyphs and styles come
  from a look.
- `tui/spinner`, class `Spinner`: a frame that turns while something runs,
  bubbles' twelve kinds at their own rates. It keeps no clock: `Spinner
  frame` is the frame a given number of milliseconds in, and `Spinner line`
  is that frame, padded to the kind's widest, before a title.
- `tui/tree`, class `Tree`: nodes under nodes, drawn as Lip Gloss draws a
  tree. A node is `(LABEL CHILD ...)`. `Tree tile` draws it; `Tree rows`
  gives the same lines as prefix, label and path, for a widget with a
  cursor to show.

```x
(import x/tui/screen)
(import tui/tile Tile)
(let ((help (Tile titled (Tile border (Tile pad (Tile text "q  quit\n?  help" 0) 0 1 0 1 0) 'rounded 0)
                         "Keys" 'left)))
  (display (Tile string help)))
```

```
╭ Keys ───╮
│ q  quit │
│ ?  help │
╰─────────╯
```

A tile is plain lists, `(WIDTH LINES)` with each line a list of
`(TEXT STYLE)` runs, so a spec compares one directly.

## Using it

Installed under x's `bundles/` directory, an import of a `tui/` module finds
it with nothing declared:

```sh
make install
```

## Tests

```sh
make check      # the spec suite, what CI gates on
make doctest    # the examples the modules' documentation carries
```

## Licence

MIT No Attribution (MIT-0). See [LICENSE](LICENSE).
