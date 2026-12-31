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
    "captures_commit": "3a2aefb",
}

# capture, offset, caption en, caption ar
# The ten screens, in the order the store shows them. Each entry is a capture
# the harness actually took, and every one of them is a different page.
APPLE = [
    ("tab_signature", (31, 98), "The deposits, the balances, and the cost of each guest",
                   "العربون والباقي وتكلفة كل ضيف"),
    ("reports", (43, 41), "What is paid, what is still owed, and what is due next",
                   "ما دُفع وما بقي وما يحين موعده"),
    ("guests", (38, 60), "Every household on one list, and what each head costs",
                   "كل عائلة في قائمة، وتكلفة كل ضيف"),
    ("tab_records", (46, 132), "Twelve costs, one total, nothing in a spreadsheet",
                   "اثنا عشر بنداً، ومجموع واحد، بلا جداول"),
    ("tab_library", (66, 98), "The vendor questions, answered before you sign",
                   "أسئلة الموردين، بأجوبتها قبل التوقيع"),
    ("calculator", (50, 8), "What is left, worked out from the budget you set",
                   "ما تبقى، محسوباً من ميزانيتك"),
    ("tab_tools", (31, 98), "Three calculators, every figure worked out on your phone",
                   "ثلاث حاسبات، وكل رقم محسوب على هاتفك"),
    ("tab_settings", (50, 50), "Your budget leaves as a file you own",
                   "ميزانيتك تخرج ملفاً تملكه"),
    ("editor", (46, 14), "A cost added in seconds, with its date and its notes",
                   "أضف بنداً في ثوانٍ، بموعده وملاحظاته"),
    ("intro", (47, 49), "The budget is the wedding: every cost, its date, its state",
                   "الميزانية هي الزفاف: كل بند وموعده وحالته"),
]

PLAY = [
    ("tab_signature", (31, 22), "The deposits, the balances, and the cost of each guest",
                   "العربون والباقي وتكلفة كل ضيف"),
    ("reports", (43, 50), "What is paid, what is still owed, and what is due next",
                   "ما دُفع وما بقي وما يحين موعده"),
    ("guests", (38, 42), "Every household on one list, and what each head costs",
                   "كل عائلة في قائمة، وتكلفة كل ضيف"),
    ("tab_records", (46, 74), "Twelve costs, one total, nothing in a spreadsheet",
                   "اثنا عشر بنداً، ومجموع واحد، بلا جداول"),
    ("tab_library", (66, 110), "The vendor questions, answered before you sign",
                   "أسئلة الموردين، بأجوبتها قبل التوقيع"),
    ("calculator", (50, 8), "What is left, worked out from the budget you set",
                   "ما تبقى، محسوباً من ميزانيتك"),
    ("tab_tools", (31, 34), "Three calculators, every figure worked out on your phone",
                   "ثلاث حاسبات، وكل رقم محسوب على هاتفك"),
    ("tab_settings", (50, 50), "Your budget leaves as a file you own",
                   "ميزانيتك تخرج ملفاً تملكه"),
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
    # The tablet settings card runs from the page top like every other frame.
    # It was cut at the purchase block once, to keep a store frame from selling;
    # the block carries no price, and the page below it is 1773 capture rows
    # against a card that needs about 7000, so the cut left the card 60% blank
    # paper - a worse read than the block itself.
    ("ipad", "tab_settings", "en"): 42,
    ("ipad", "tab_settings", "ar"): 42,
}

# The row the card's bottom edge stops at, in the same capture pixels as OFFSETS.
# Settings carries a purchase card and a privacy line that names it; a store frame
# does not sell, so the card ends in the blank band above that section and the page
# reads as continuing below the frame.
BOTTOMS = {
    # Nothing is cut short any more. The phone sets used to stop the settings card
    # in the blank band above the purchase block, so a store frame would not sell;
    # the block carries no price, and the cut left the lower third of the card as
    # blank paper, which reads worse than the block does. The card runs to the
    # frame edge in every set, the same as the tablet one.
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


# The copy behind every frame, in the shape the price gate reads (CONFIG with
# frames / brand / search). It is built from the tables above rather than typed
# out again: a caption that changes in APPLE or PLAY changes here with it, so the
# gate can never be checking copy the frames no longer carry.
CONFIG = {
    "frames": {
        lang: [
            {"capture": cap, "lines": [[(c_en if lang == "en" else c_ar, False)]], "sub": ""}
            for cap, _off, c_en, c_ar in APPLE
        ]
        for lang in ("en", "ar")
    },
    "brand": {
        "en": (APP["name_en"], "", []),
        "ar": (APP["name_ar"], "", []),
    },
    "search": {
        "en": SEARCH["claim_en"],
        "ar": SEARCH["claim_ar"],
    },
}
