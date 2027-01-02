# -*- coding: utf-8 -*-
"""The Wedding Budget Ledger store set, frame by frame.

Every frame is a real capture from store/captures, rendered by the app's own
widget tests (test/store_shots_test.dart). Nothing here draws an app screen.

`offset` scrolls the capture up inside the card, in logical pixels, so the app's
own kicker line and the count pill fall outside the frame instead of repeating
the app name or hanging half-cut at the top.
"""

APP = {
    "name_en": "Wedding Budget Ledger",
    "name_ar": "دفتر ميزانية الزفاف",
    "palette": dict(primary="#6B4A63", paper="#FAF4F2", accent="#B08A3E", ink="#1C1719"),
    "motif": "envelope",
    "captures_dir": "store/captures",
    "captures_commit": "951e51a",
}

# capture, offset, caption en, caption ar
# The ten screens, in the order the store shows them. Each entry is a capture
# the harness actually took, and every one of them is a different page.
APPLE = [
    ("tab_signature", (31, 98), "The deposits, the balances, and the cost of each guest",
                   "العربون والباقي وتكلفة كل ضيف"),
    ("reports", (43, 41), "What is paid, what is still owed, and what is due next",
                   "ما تم دفعه وما بقي وموعد الدفع التالي"),
    ("guests", (38, 102), "Every household on one list, and what each head costs",
                   "كل عائلة في قائمة، وتكلفة كل ضيف"),
    ("tab_records", (46, 132), "Twelve costs, one total, nothing in a spreadsheet",
                   "12 بندا ومبلغ كلي واحد دون جداول"),
    ("tab_library", (66, 98), "The vendor questions, answered before you sign",
                   "أسئلة الموردين، بأجوبتها قبل التوقيع"),
    # Slot 06 is a chapter opened, not the calculator. The calculator page is
    # 1170x1055 of content inside a 1170x2900 capture - a landscape block that
    # fills 38% of its own screen - so it cannot fill a portrait card without
    # cutting the form's own fields, and the set does not ship a frame that
    # cannot be drawn whole. A chapter is a real, distinct page with its own
    # answers and checklist, and it fills the card. The set stays at ten.
    ("chapter", (46, 14), "What to ask, and what to check, before you sign",
                   "ماذا تسأل وماذا تتحقق قبل أن توقّع"),
    ("tab_tools", (31, 98), "Three calculators, every figure worked out on your phone",
                   "3 حاسبات وكل رقم يحسب على هاتفك"),
    ("tab_settings", (50, 50), "Your budget leaves as a file you own",
                   "ميزانيتك تخرج في ملف خاص بك"),
    ("editor", (46, 14), "A cost added in seconds, with its date and its notes",
                   "أضف بندًا بسرعة مع موعده وملاحظاته"),
    ("intro", (47, 49), "The budget is the wedding: every cost, its date, its state",
                   "الميزانية هي الزفاف: كل بند وموعده وحالته"),
]

PLAY = [
    ("tab_signature", (31, 22), "The deposits, the balances, and the cost of each guest",
                   "العربون والباقي وتكلفة كل ضيف"),
    ("reports", (43, 50), "What is paid, what is still owed, and what is due next",
                   "ما تم دفعه وما بقي وموعد الدفع التالي"),
    ("guests", (38, 42), "Every household on one list, and what each head costs",
                   "كل عائلة في قائمة، وتكلفة كل ضيف"),
    ("tab_records", (46, 74), "Twelve costs, one total, nothing in a spreadsheet",
                   "12 بندا ومبلغ كلي واحد دون جداول"),
    ("tab_library", (66, 79), "The vendor questions, answered before you sign",
                   "أسئلة الموردين، بأجوبتها قبل التوقيع"),
    # Slot 06 is the editor, not the calculator. The calculator page's content
    # is 1170x1055 px inside a 1170x2900 capture: a landscape block that fills
    # 38% of its own screen, against a portrait card (864x1420 on Play). Filling
    # that card from it means scaling 1.7x, which keeps 43% of the width and cuts
    # the form's own fields off both sides, so no crop of that screen fills a
    # frame without cutting the form. The editor screen fills 91% of its capture
    # and carries the caption the set already had for it on the App Store.
    ("editor", (46, 14), "A cost added in seconds, with its date and its notes",
                   "أضف بندًا بسرعة مع موعده وملاحظاته"),
    ("tab_tools", (31, 34), "Three calculators, every figure worked out on your phone",
                   "3 حاسبات وكل رقم يحسب على هاتفك"),
    ("tab_settings", (50, 50), "Your budget leaves as a file you own",
                   "ميزانيتك تخرج في ملف خاص بك"),
]

# Tablet offsets, in the tablet capture's own rows.
OFFSETS = {
    ("ipad", "tab_signature", "en"): 93,
    ("ipad", "tab_signature", "ar"): 101,
    ("ipad", "reports", "en"): 127,
    ("ipad", "reports", "ar"): 123,
    ("ipad", "guests", "en"): 112,
    ("ipad", "guests", "ar"): 123,
    ("ipad", "tab_records", "en"): 135,
    ("ipad", "tab_records", "ar"): 194,
    ("ipad", "tab_library", "en"): 196,
    ("ipad", "tab_library", "ar"): 210,
    ("ipad", "calculator", "en"): 127,
    ("ipad", "calculator", "ar"): 123,
    ("ipad", "tab_tools", "en"): 93,
    ("ipad", "tab_tools", "ar"): 100,
    ("ipad", "tab_settings", "en"): 147,
    ("ipad", "tab_settings", "ar"): 149,
    ("ipad", "editor", "en"): 112,
    ("ipad", "editor", "ar"): 123,
    ("ipad", "intro", "en"): 140,
    ("ipad", "intro", "ar"): 147,
}

OFFSETS = {
    ("ipad", "tab_signature", "en"): 104,
    ("ipad", "tab_signature", "ar"): 110,
    ("ipad", "tab_records", "en"): 116,
    ("ipad", "tab_records", "ar"): 115,
    ("ipad", "tab_library", "en"): 115,
    ("ipad", "tab_library", "ar"): 122,
    ("ipad", "tab_settings", "en"): 42,
    ("ipad", "tab_settings", "ar"): 42,
}

# The row the card's bottom edge stops at, in the same capture pixels as OFFSETS.
# Settings carries a purchase card and a privacy line that names it; a store frame
# does not sell, so the card ends in the blank band above that section and the page
# reads as continuing below the frame.
# Frames whose card ends where the screen's content ends, in capture rows.
#
# The calculator page is a short form: its last block is the "Left" figure and
# the page under it is empty paper. Drawn to the canvas edge the frame showed
# about 40% bare card under $27,300, in both languages and on all three surfaces.
# The card now stops in the blank band under that block, so the frame ends on the
# content instead of on emptiness.
ENDS = {
    ("apple", "calculator", "en"): 1150,
    ("apple", "calculator", "ar"): 1080,
    ("play", "calculator", "en"): 1150,
    ("play", "calculator", "ar"): 1080,
    ("ipad", "calculator", "en"): 1150,
    ("ipad", "calculator", "ar"): 1080,
}

BOTTOMS = {
    ("ipad", "tab_settings", "en"): 1650,
    ("ipad", "tab_settings", "ar"): 1650,
    # The phone sets carry the same page: the export block ends near the card's
    # bottom and the purchase card starts just under it, so the frame stops in the
    # blank band between the two.
    ("apple", "tab_settings", "en"): 1840,
    ("apple", "tab_settings", "ar"): 1710,
    ("play", "tab_settings", "en"): 1840,
    ("play", "tab_settings", "ar"): 1710,
}

# The card's top, per frame, where the auto layout leaves too much air under the
# caption. Play's slot 06 is a two-line caption over a card that started 90 px
# below it, which read as a hole in the frame.
PHONE_TOP = {
    ("play", "editor", "en"): 700,
    ("play", "editor", "ar"): 700,
}

SEARCH = {
    "capture": "home",
    "claim_en": "What the wedding costs, and what is still owed",
    "claim_ar": "كم يكلف الزفاف، وكم بقي عليه",
    "phone_top": 1080,
    "headline_size": 124,
}

FEATURE = {
    "capture": "home",
    "promise_en": "Every deposit, every balance and the cost per guest, in one ledger",
    "promise_ar": "كل عربون وكل باقٍ وتكلفة الضيف في دفتر واحد",
}

# The unit every offset above is measured in. Two apps, two units, one name:
#
#   capture_row  the frame crops the capture with PIL, so the number is a row of
#                the capture as it was written (2064 rows wide on a tablet), and
#                it is used as measured.
#   logical_px   the card shifts the screen in CSS inside a scaled layout, so the
#                number is a logical pixel of the profile's screen width and is
#                half a capture row at ratio 2.0.
#
# This is not a style question. kneerehab's offsets were written as logical px
# from the ibsdiary habit, and a tablet frame opened 45 rows above its band, so
# the crop sliced the app bar in one language and sat in the gap in the other.
# render.py applies the offset the way this says; checks/shot_units.py in
# roidnet-workflows fails an app whose declaration and mechanism disagree.
OFFSET_UNIT = {"apple": "logical_px", "ipad": "capture_row"}
