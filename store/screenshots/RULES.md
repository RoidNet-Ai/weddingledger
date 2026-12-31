# Store art rules

What this app's store set taught, written down so the next app does not pay for
it again. Every number here was measured on this repo's own frames.

## Where the art comes from

Nothing is drawn by hand. `store/captures/*.png` are real renders of the app's
screens, taken by the widget tests in `test/store_shots_test.dart` and
`test/store_tablet_shots_test.dart`; `store/screenshots/tools/render.py` frames
them with the app's name, a caption and a device card.

- Captures come from CI, not a laptop: workflow run **53044109675** on commit
  **83346af** produced the set committed as **3a2aefb**, which is the
  `captures_commit` in `set_config.py`.
- Earlier runs, kept so the history is readable: **53039322029** (10ba9f4),
  **53042882826** (1f2d920, committed as 07cca61).
- `render.py` refuses to build if a commit after `captures_commit` can move a
  pixel, so the art can never drift from the code that drew it. Bumping
  `captures_commit` is a claim that the captures were checked at that head.

## Fill: measure the paper, not the box

Card-box fill is the wrong number. On the same tablet frame, a version that
stopped the card at the purchase block scored **84.6%** by card box and left
**37.4% of the card as blank paper**; the version that runs to the frame edge
scored **84.4%** by box and **3.0%** blank. Two tenths of a point apart on the
box, thirty-four points apart on what the eye sees.

The measure that matters is the paper: the distance from the last row carrying
ink inside the card to the card's bottom edge, as a share of the card's height.
A card whose content stops two thirds of the way down reads as broken however
well its box fills the canvas.

## The tablet card composes from the bottom

A tablet frame's card is placed by its bottom edge and its height comes from
the capture's aspect, never the other way round:

1. Wrap the caption and take its bottom row as the card's top limit.
2. `card_w` is the profile's `phone_w` (1600 on the 13-inch canvas).
3. `card_h` comes from the capture's own aspect at that width.
4. `phone_top = canvas_h - card_h - 50`, so the card hangs from the bottom.
5. Crop the capture from that row down; if the crop would need more height than
   the canvas has, refuse the frame rather than clamping it.

Proven on emergencybinder, where it took card fill from 79.7% to 98.2% and the
`card_fill` check from 6/8 failing to 0. On this app it is a determinism gain,
not a fix: the ten tablet frames already sit at 83.0-84.8% by box with a correct
1600 width, and 3.0-4.6% blank paper.

## A cut lands in a gap between cards

The only legal place for a frame's edge to fall is a page-level gap between one
card's bottom border and the next card's top border. A cut that lands in uniform
paper but inside a white card still slices the card. This is what put a
half-clipped count pill at the top of the Arabic guest list, and the fix was to
move the offset from 102 to 60 so the frame starts at the page heading.

## Offsets are one unit, named

`OFFSET_UNIT` in `set_config.py` says what a number means: `logical_px` for the
phone sets, where the card shifts the screen in CSS, and `capture_row` for the
tablet, where the crop is taken with PIL. Two apps, two units, one name is how
kneerehab's tablet frames opened 45 rows above their band.

## Calibrate a language's offset by correlating the picture

When a pipeline number does not behave the arithmetic says, render the same
frame twice with one variable changed and measure the difference in the
pictures. Cross-correlating the same Arabic frame at offset 0 and offset 60 gave
the factor directly: **one offset unit = 2.98 frame px = 3.01 capture rows** in
this app. That turned three bad Arabic offsets into one wrong constant.

## A frame may not show one screen twice, and a set may not be padded

Ten frames means ten different pages. The profile screen was removed from the
set for this reason: the spec has no profile groups and the page draws an empty
body. If a set cannot reach the store's maximum honestly, it ships short with a
reason rather than long with a duplicate.

## Two frames start at their page top

The Arabic calculator and record editor frames start at the page top. Their
first field's label rides the field's border, so there is no paper gap above it
and any offset would slice the label. The other eight start at a gap. If one
screen must give way for the tablet set, the intro is the one: the app centres
it on a tall screen, so it leaves the card weaker than the rest.

## The gate

Nothing reaches a store before Mohammed installs the APK and approves it. The
frames live in this branch until then, and Musa's visual review comes before any
merge to main.
