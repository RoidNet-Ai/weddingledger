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
    "captures_commit": "482f69c8362525a00e9a0e79b6592998d26e385c",
}

# capture, offset, caption en, caption ar
APPLE = [
    # The offset is per language: Arabic rows are a different height, so one
    # offset that ends English in the blank band between rows ends Arabic
    # inside a row and slices its text at the card edge. Each value below was
    # derived from the capture's own ink profile - the row the card edge lands
    # on must be a blank band in that language's capture, at the top and the
    # bottom of the card - not nudged until it looked right.
    ("tab_signature", (40, 40), "The deposits, the balances, and the cost of each guest",
                          "العربون والباقي وتكلفة كل ضيف"),
    ("tab_records",   (40, 85), "Twelve costs, one total, nothing in a spreadsheet",
                          "اثنا عشر بنداً، ومجموع واحد، بلا جداول"),
    ("tab_library",   (40, 43), "The vendor questions, answered before you sign",
                          "أسئلة الموردين، بأجوبتها قبل التوقيع"),
    ("tab_settings",  (15, 0), "Your budget leaves as a file you own",
                          "ميزانيتك تخرج ملفاً تملكه"),
]

# Play is a separate list, not APPLE[:n]: the Play card is shorter, so the row
# its edge lands on is a different row and needs its own offset per language.
PLAY = [
    ("tab_signature", (40, 40), "The deposits, the balances, and the cost of each guest",
                          "العربون والباقي وتكلفة كل ضيف"),
    ("tab_records",   (42, 40), "Twelve costs, one total, nothing in a spreadsheet",
                          "اثنا عشر بنداً، ومجموع واحد، بلا جداول"),
    ("tab_library",   (40, 43), "The vendor questions, answered before you sign",
                          "أسئلة الموردين، بأجوبتها قبل التوقيع"),
    ("tab_settings",  (68, 0), "Your budget leaves as a file you own",
                          "ميزانيتك تخرج ملفاً تملكه"),
]

# Tablet offsets, in the tablet capture's own pixels: the row the card's top edge
# lands on, derived from that language's ink profile rather than nudged. A phone
# offset scaled up is not the same number - the tablet layout puts the heading and
# the caption at different rows, so the scaled value lands between them and the
# card opens on a sliced line.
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
