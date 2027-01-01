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
    "captures_commit": "9c382186c8111dfa784afca46125c23da13cce44",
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
    ("calculator", (50, 8), "What is left, worked out from the budget you set",
                   "المبلغ المتبقي محسوب من ميزانيتك"),
    ("tab_tools", (31, 98), "Three calculators, every figure worked out on your phone",
                   "3 حاسبات وكل رقم يحسب على هاتفك"),
    ("tab_settings", (50, 50), "Your budget leaves as a file you own",
                   "ميزانيتك تخرج في ملف خاص بك"),
    ("editor", (46, 14), "A cost added in seconds, with its date and its notes",
                   "أضف بندا بسرعة مع موعده وملاحظاته"),
    ("intro", (47, 49), "The budget is the wedding: every cost, its date, its state",
                   "الميزانية هي الزفاف: كل بند وموعده وحالته"),
]

# The tablet set's ten screens. The phone sets use APPLE; the tablet one differs
# in a single frame: the intro is replaced by a chapter opened. The app centres
# the intro on a tall display, so that card left more paper than the other nine,
# and a set may not pad itself to reach ten - so the tenth is a real screen that
# was not in the set, the list of vendor questions with their answers open.
IPAD = APPLE[:-1] + [
    ("chapter", (46, 49), "What to ask each vendor, and what a good answer sounds like",
     "اسأل كل مورّد الأسئلة الصحيحة"),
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
    ("calculator", (50, 49), "What is left, worked out from the budget you set",
                   "المبلغ المتبقي محسوب من ميزانيتك"),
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
BOTTOMS = {
    # The tablet settings frame is not cut. At 1650 the card ended where the
    # export block ends, 1380 px tall on a 2752 canvas - half the canvas empty,
    # which reads as a broken frame however good the reason. The purchase block
    # below it prints no price, so the card runs to the frame edge instead.
    # The phone sets carry the same page: the export block ends near the card's
    # bottom and the purchase card starts just under it, so the frame stops in the
    # blank band between the two.
    ("apple", "tab_settings", "en"): 1840,
    ("apple", "tab_settings", "ar"): 1710,
    ("play", "tab_settings", "en"): 1840,
    ("play", "tab_settings", "ar"): 1710,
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


# A frame drawn at its own scale, with the reason beside it.
#
# The tablet settings page is 4128 capture rows at 3x. At the profile's scale of
# 1.5504 the card can show about 2900 of them, so the About card - rows 3333 to
# 3767 - falls past the frame's bottom edge and the frame ends on half a card.
# Cropping instead makes the card short and the canvas half empty, which the
# dead-band rule fails. The page is drawn at 1.30 for this one frame so the whole
# of it fits: every card complete, the tab bar at the foot, no paper inside the
# card. Checked at full size - the privacy paragraph and the version rows are the
# smallest text in the set and they read at the frame's final size.
SCALES = {
    ("ipad", "tab_settings", "en"): (1.30, "the whole page fits the card; 1.5504 cuts the About card"),
    ("ipad", "tab_settings", "ar"): (1.30, "the whole page fits the card; 1.5504 cuts the About card"),
}
