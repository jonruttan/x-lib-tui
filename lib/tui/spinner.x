; # x-lib-tui -- terminal widgets
;
; ## tui/spinner.x -- a frame that turns while something runs
;
; @author [Jon Ruttan](jonruttan@gmail.com)
; @copyright 2026 Jon Ruttan
; @license MIT No Attribution (MIT-0)
;
; The kinds, their frames and their rates are bubbles' (spinner/spinner.go):
; gum's eleven and ellipsis, which gum leaves out.  A spinner keeps no
; clock: the frame shown is the one MS milliseconds after it started, so
; it turns at its own rate however often it is drawn.  (Spinner line)
; pads each frame to its kind's widest, and the title after it does not
; move as the frames change.

(module tui/spinner)
(import x/type/class)
(import x/tui/width text-width text-pad)
(import tui/tile tile-line-width)
(import tui/look Look)

(import x/core/doors int* int+ int/ int% int< str-byte-len)

; (KIND RATE FRAMES), RATE in frames a second.
(def %sp-kinds
  (list (list (lit line)      10 (list "|" "/" "-" "\\"))
        (list (lit dot)       10 (list "⣾ " "⣽ " "⣻ " "⢿ " "⡿ " "⣟ " "⣯ " "⣷ "))
        (list (lit minidot)   12 (list "⠋" "⠙" "⠹" "⠸" "⠼" "⠴" "⠦" "⠧" "⠇" "⠏"))
        (list (lit jump)      10 (list "⢄" "⢂" "⢁" "⡁" "⡈" "⡐" "⡠"))
        (list (lit pulse)      8 (list "█" "▓" "▒" "░"))
        (list (lit points)     7 (list "∙∙∙" "●∙∙" "∙●∙" "∙∙●"))
        (list (lit globe)      4 (list "🌍" "🌎" "🌏"))
        (list (lit moon)       8 (list "🌑" "🌒" "🌓" "🌔" "🌕" "🌖" "🌗" "🌘"))
        (list (lit monkey)     3 (list "🙈" "🙉" "🙊"))
        (list (lit meter)      7 (list "▱▱▱" "▰▱▱" "▰▰▱" "▰▰▰" "▰▰▱" "▰▱▱" "▱▱▱"))
        (list (lit hamburger)  3 (list "☱" "☲" "☴" "☲"))
        (list (lit ellipsis)   3 (list "" "." ".." "..."))))

(def %sp-map (fn (self f l) (match ((eq? l ()) ()) (#t (pair (f (first l)) (self f (rest l)))))))
(def %sp-nth (fn (self l k) (match ((int< k 1) (first l)) (#t (self (rest l) (int+ k -1))))))
(def %sp-widest (fn (self l m) (match ((eq? l ()) m) (#t (self (rest l) ((fn (_ w) (match ((int< m w) w) (#t m))) (text-width (first l))))))))
(def %sp-kind
  (fn (self l kind)
    (match ((eq? l ()) (Err raise (lit value) "Spinner: no such kind" kind))
           ((eq? (first (first l)) kind) (first l))
           (#t (self (rest l) kind)))))
(def %sp-rate (fn (_ kind) (first (rest (%sp-kind %sp-kinds kind)))))
(def %sp-frames (fn (_ kind) (first (rest (rest (%sp-kind %sp-kinds kind))))))
(def %sp-frame
  (fn (_ kind ms)
    ((fn (_ frames)
       (%sp-nth frames (int% (int/ (int* (match ((int< ms 0) 0) (#t ms)) (%sp-rate kind)) 1000) (%length frames))))
     (%sp-frames kind))))
; A title as runs: nil or "" none, a text one plain run, runs as they are.
(def %sp-title
  (fn (_ title)
    (match ((eq? title ()) ())
           ((str? title) (match ((int< 0 (str-byte-len title)) (list (list title 0))) (#t ())))
           (#t title))))
(def %sp-line
  (fn (_ kind ms title look)
    ((fn (_ runs)
       ((fn (_ line) (list (tile-line-width line) (list line)))
        (pair (list (text-pad (%sp-frame kind ms) (%sp-widest (%sp-frames kind) 0) (lit left))
                    (Look get look (lit spinner-style)))
              (match ((eq? runs ()) ()) (#t (pair (list " " 0) runs))))))
     (%sp-title title))))

(def-class Spinner ()
  (doc "A frame that turns while something runs, chosen by the time since it started; bubbles' kinds and rates. (Spinner line) is a tile (tui/tile) one line high."
    (example "(Spinner frame 'line 250)" "\"-\"")
    (see kinds) (see frames) (see rate) (see frame) (see line))
  (static
    (method kinds (self)
      (doc "The kinds, in bubbles' order: line, dot, minidot, jump, pulse, points, globe, moon, monkey, meter, hamburger and ellipsis."
        (returns LIST "Symbols")
        (example "(first (Spinner kinds))" "'line"))
      (%sp-map (fn (_ k) (first k)) %sp-kinds))
    (method frames (self (param kind SYMBOL "A kind from (Spinner kinds)"))
      (doc "KIND's frames, in order. Raises a label 'value for a kind not in (Spinner kinds)."
        (returns LIST "Texts")
        (example "(Spinner frames 'pulse)" "(\"█\" \"▓\" \"▒\" \"░\")"))
      (%sp-frames kind))
    (method rate (self (param kind SYMBOL "A kind"))
      (doc "KIND's frames a second."
        (returns INTEGER "Frames a second")
        (example "(Spinner rate 'minidot)" "12"))
      (%sp-rate kind))
    (method frame (self (param kind SYMBOL "A kind") (param ms INTEGER "Milliseconds since the spinner started"))
      (doc "The frame KIND shows MS milliseconds in: frame MS x rate / 1000, round the frames again and again. A time before 0 is 0."
        (returns STRING "A frame")
        (example "(Spinner frame 'line 0)" "\"|\"")
        (example "(Spinner frame 'line 400)" "\"|\""))
      (%sp-frame kind ms))
    (method line (self (param kind SYMBOL "A kind") (param ms INTEGER "Milliseconds since the spinner started")
                       (param title ANY "Text, (TEXT STYLE) runs, or nil for none")
                       (param look LIST "A look (tui/look)"))
      (doc "A tile one line high: KIND's frame at MS in LOOK's spinner-style, padded to the kind's widest frame, then a cell and TITLE. A text title is plain; with no title the tile is the frame alone."
        (returns LIST "A tile one line high")
        (example "(Tile width (Spinner line 'points 0 \"Loading...\" (Look default)))" "14"))
      (%sp-line kind ms title look))))

(provide tui/spinner Spinner)
