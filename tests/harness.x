; # x-lib-tui -- terminal widgets
;
; ## tests/harness.x -- what the spec harness adds to the dialect
;
; @author [Jon Ruttan](jonruttan@gmail.com)
; @copyright 2026 Jon Ruttan
; @license MIT No Attribution (MIT-0)
;
; The bundle kit's generator writes tests/lib/harness.gen.x: the dialect
; bundle.xon declares, the bundle's lib/ on the import path, then this file.

(import x/tui/style)
(import x/tui/screen)
(import tui/border Border)
(import tui/tile Tile)
(import tui/bar Bar)
(import tui/dialog Dialog)
(import tui/menu Menu)
(import tui/meter Meter)
(import tui/look Look)
(import tui/grid Grid)
(import tui/filter Filter)
(import tui/scrollbar Scrollbar)
(import tui/spinner Spinner)
(import tui/tree Tree)
