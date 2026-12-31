# This app's measurements

The rules live in `RULES.md`, which is a byte-identical copy of the kit's canonical file and is not edited here. This file holds the numbers this app was measured at, so the next person does not have to re-derive them.

## Where the art comes from

`store/captures/*.png` are renders of the app's own screens, taken by the widget tests in `test/store_shots_test.dart` and `test/store_tablet_shots_test.dart`. `store/screenshots/tools/render.py` frames them.

- Captures: workflow run **53044109675** on commit **83346af**, committed as **3a2aefb**, which is `captures_commit` in `set_config.py`.
- Earlier capture runs: **53039322029** (10ba9f4), **53042882826** (1f2d920, committed as 07cca61).
- Green test run on the branch before the art: **53042624619** on 1f2d920, 120 tests.

## Fill

Measured as blank paper inside the card, not as card box - the two disagree by a factor of ten on the same frame. The settings frame before the fix: **84.6% card box, 37.4% blank paper**. After: **84.4% card box, 3.0% blank paper**.

The ten tablet frames: card width **1600** on the 2064-wide canvas, card box fill **83.0-84.8%**, blank paper **3.0-4.6%**.

The Play Arabic calculator leaves **31.1%** paper below its last card; the English one leaves **33.0%**. The two languages agreeing on the proportion is the check.

## Offsets

**One offset unit = 2.98 frame px = 3.01 capture rows** in this app, measured by cross-correlating the same Arabic frame rendered at offset 0 and offset 60. `OFFSET_UNIT` in `set_config.py` names the unit per profile: `logical_px` for the phone sets, `capture_row` for the tablet.

The Arabic guest list starts at the page heading (offset 60); at 102 it sliced the count pill.

## The frames that are not at a gap

The Arabic calculator and the record editor start at their page top: their first field's label rides the field's border, so there is no paper gap above it and any offset slices the label.

## The tablet set

Ten frames from tablet captures at 1032 logical px wide, drawn on the 2064x2752 canvas. The intro is the weakest of the ten: the app centres that screen on a tall display, so it leaves the card emptier than the other nine.
