# -*- coding: utf-8 -*-
"""Build the Teacher Kit store set from the app's own captures.

    python3 render.py                # everything, into ./out
    python3 render.py --langs ar     # one language
    python3 render.py --profile play # one store
    python3 render.py --out /tmp/x   # somewhere else

Reads captures from the app's captures_dir (store/captures here) and fonts from <repo>/assets/fonts,
writes the frames into --out. The repo root is found from this file's path
(store/screenshots/tools/render.py -> three levels up), or pass --repo.
"""
import argparse, os, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

ROOT = None
import set_config as cfg
import canvas2
from framelib import Pal, icon, darken, fonts_css, MOTIFS

CHROME = os.environ.get("CHROME", "google-chrome")


def repo_root(explicit=None):
    if explicit:
        return os.path.abspath(explicit)
    return os.path.abspath(os.path.join(HERE, "..", "..", ".."))


def shot(html, path, size):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    # Remove the old frame first. chrome can fail and write nothing, and the
    # existence check below then passes on last run's PNG - a render that
    # silently changes nothing while reporting success.
    if os.path.exists(path):
        os.remove(path)
    hp = os.path.abspath(path.replace(".png", ".html"))
    with open(hp, "w", encoding="utf-8") as f:
        f.write(html)
    import shutil as _shutil
    _prof = tempfile.mkdtemp(prefix="chrome-shot-")
    # The shot budget scales with the canvas. Waiting for every compositor stage
    # is the point of the flag above, but it costs time in proportion to pixels:
    # a 3840x2560 graphic timed out at 180 s after the flag went in, having
    # rendered fine before it. Four megapixels is where a phone or tablet frame
    # sits comfortably; above it the budget triples.
    shot_budget = 420 if size[0] * size[1] > 4_000_000 else 180
    _result = subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--no-sandbox",
                    "--hide-scrollbars", "--force-device-scale-factor=1", "--user-data-dir=" + _prof,
                    "--window-size=%d,%d" % size, "--allow-file-access-from-files",
                    "--virtual-time-budget=1500",
                    # Virtual time expiring is not the compositor finishing: another
                    # lane got a frame with 80,511 black pixels in a corner while the
                    # two renders before it agreed. Wait for the stages.
                    "--run-all-compositor-stages-before-draw",
                    # Virtual time expiring is not the compositor finishing: a frame
                    # came out with 80,511 black pixels in a corner while the two
                    # renders before it agreed with each other. Wait for the stages.
                    "--screenshot=" + path,
                    "file://" + hp], capture_output=True, text=True, timeout=shot_budget)
    _shutil.rmtree(_prof, ignore_errors=True)
    if not os.path.exists(path):
        raise RuntimeError("render failed: %s rc=%s stderr=%s" % (path, _result.returncode, _result.stderr[-1000:]))
    return path


def pal():
    p = cfg.APP["palette"]
    return Pal(p["primary"], p["paper"], p["accent"], ink=p["ink"])


def capture_path(name, lang, tablet=False):
    """Where the store captures live: the app's own captures dir, never test/goldens."""
    d = cfg.APP.get("captures_dir") or os.path.join("test", "goldens")
    suffix = (("_ar" if lang == "ar" else "") + "_tablet") if tablet else ("_ar" if lang == "ar" else "")
    return os.path.join(ROOT, d, name + suffix + ".png")


def frame(shot_cfg, lang, out, profile="apple"):
    capture, offset, cap_en, cap_ar = shot_cfg
    if isinstance(offset, (tuple, list)):
        offset = offset[0] if lang == "en" else offset[1]
    src = capture_path(capture, lang, tablet=(profile == "ipad"))
    if not os.path.exists(src):
        raise SystemExit("missing capture: " + src)
    shift = ""
    bot = None
    if profile == "ipad":
        # A tablet offset is a row in the capture itself, cropped with PIL before
        # the card is built, because the number comes from the capture's own ink
        # profile and has to mean the same thing in both languages.
        key = (profile, capture, "en" if lang == "en" else "ar")
        off = getattr(cfg, "OFFSETS", {}).get(key, 0)
        bot = getattr(cfg, "BOTTOMS", {}).get(key)
        if off or bot:
            from PIL import Image
            cropped = os.path.join(tempfile.gettempdir(),
                                   "crop_%s_%s_%d_%s.png" % (capture, lang, off, bot))
            im = Image.open(src)
            im.crop((0, off, im.width, bot or im.height)).save(cropped)
            src = cropped
    else:
        # The phone sets scroll the capture up inside the card in logical pixels,
        # which is the value every offset in APPLE and PLAY already carries.
        shift = "margin-top:-%dpx;" % offset if offset else ""
        # A phone frame can end before a section too, for the same reason the tablet
        # one does: the settings page carries a purchase card under its export block,
        # and a store frame does not sell. The cut is a bottom row in capture pixels
        # and the card keeps its full height, so the page reads as continuing.
        key = (profile, capture, "en" if lang == "en" else "ar")
        bot = getattr(cfg, "BOTTOMS", {}).get(key)
        if bot:
            from PIL import Image
            cropped = os.path.join(tempfile.gettempdir(),
                                   "crop_%s_%s_%s.png" % (profile, capture, lang))
            im = Image.open(src)
            im.crop((0, 0, im.width, bot)).save(cropped)
            src = cropped
    # The capture is drawn at the width the profile expects: 396 logical px for a
    # phone capture, 1032 for a tablet one. A fixed width here drew the tablet
    # capture as a postage stamp in the corner of its own card.
    screen_w = canvas2.PROFILES[profile]["screen_w"]
    inner = ("<div style='%sline-height:0'><img src='file://%s' "
             "style='display:block;width:%dpx'></div>" % (shift, src, screen_w))
    name = cfg.APP["name_en"] if lang == "en" else cfg.APP["name_ar"]
    caption = cap_en if lang == "en" else cap_ar
    card_h = None
    phone_top = "auto"
    if bot:
        # A card cut on purpose ends where its content ends. Left to the canvas
        # default it runs to the frame's bottom edge and the rest is blank paper,
        # which reads as an empty half-frame rather than a page continuing below.
        # The same rule applies to a phone frame as to a tablet one: the Arabic
        # settings page stopped at its export block and left 27.9% of the card
        # bare below it, because the card kept a height the cut page no longer
        # needed.
        from PIL import Image as _Image
        _w, _h = _Image.open(src).size
        pr = canvas2.PROFILES[profile]
        card_h = int(round(_h * pr["screen_w"] / _w * pr["phone_scale"]))
        # The cut card is anchored to the frame's bottom edge, not floated up
        # under the headline: a card that ends early with the canvas below it is
        # the other half of the same defect. cap in canvas_html is H - top + 30k,
        # so a top of H + 30k - card_h makes the card end exactly at the edge.
        bleed = int(30 * pr["W"] / 1290)
        if card_h > pr["H"] - int(pr["cap_lo"]) + bleed:
            # The cut page is taller than the frame can hold even with the card
            # starting at the highest top the layout allows. Then the card keeps
            # the frame's own height and the capture is clipped by it, which is
            # how every Play frame is drawn: on a 9:16 canvas the card shows the
            # top of a 19.5:9 page. Cutting there would refuse the render, not
            # fill the frame.
            card_h = None
        else:
            phone_top = pr["H"] + bleed - card_h
    # A frame may be drawn at its own scale, declared in set_config with its
    # reason, when the page is too long to fit the card at the profile's scale.
    scale, _why = getattr(cfg, "SCALES", {}).get(
        (profile, capture, "en" if lang == "en" else "ar"), (None, None))
    meta = {}
    html = canvas2.canvas_html(pal(), lang, name, caption, "", inner,
                               motif=cfg.APP["motif"], profile=profile,
                               phone_top=phone_top,
                               phone_h=card_h, respect_floor=not bot,
                               phone_scale=scale, meta=meta)
    size = (canvas2.PROFILES[profile]["W"], canvas2.PROFILES[profile]["H"])
    shot(html, out, size)
    # The frame carries the numbers it was drawn from. A checker that has to
    # decide whether the card fits its canvas cannot read that off the pixels -
    # a clipped card and one drawn past the edge on purpose leave the same rows -
    # so the composer writes both numbers beside the frame instead.
    try:
        import json as _json
        _json.dump({
            "frame": os.path.basename(out),
            "capture": capture,
            "lang": lang,
            "profile": profile,
            "phone_top": meta.get("phone_top"),
            "phone_h": meta.get("phone_h"),
            "canvas_h": size[1],
        }, open(os.path.splitext(out)[0] + ".json", "w"), indent=1, sort_keys=True)
    except Exception as exc:
        print("sidecar: %s could not be written (%s)" % (out, exc))
    return out


def graphics(lang, out_dir):
    # The search-ads asset is 1290x2796, a phone frame. Writing it into graphics/ put a
    # 1290x2796 image in the folder whose only uploadable file is the 1024x500 feature
    # graphic, so it goes to its own folder where no store upload looks for it.
    cap = cfg.FEATURE["capture"] + ("_ar" if lang == "ar" else "")
    src = capture_path(cap, "en")
    p = pal()
    rtl = lang == "ar"
    fam = "'Almarai', sans-serif" if rtl else "'Noto Sans', 'Almarai', sans-serif"
    name = cfg.APP["name_en"] if lang == "en" else cfg.APP["name_ar"]
    promise = cfg.FEATURE["promise_en"] if lang == "en" else cfg.FEATURE["promise_ar"]
    nsize = 27 if len(name) < 30 else 24
    size = 46 if len(promise) < 34 else (40 if len(promise) < 46 else 35)
    html = """<!doctype html><html lang="%s" dir="%s"><head><meta charset="utf-8">
<style>%s
*{margin:0;padding:0;box-sizing:border-box}
body{width:1024px;height:500px;overflow:hidden;font-family:%s}
.g{position:relative;width:1024px;height:500px;overflow:hidden;
  background:linear-gradient(135deg,%s 0%%,%s 72%%,%s 100%%);color:#fff}
.txt{position:absolute;inset-inline-start:64px;top:0;bottom:0;width:560px;
  display:flex;flex-direction:column;justify-content:center}
.kicker{display:flex;align-items:center;gap:14px;margin-bottom:20px}
.icon{width:46px;height:46px;border-radius:15px;background:rgba(255,255,255,.18);
  display:flex;align-items:center;justify-content:center;flex:0 0 auto}
.name{font-size:%dpx;font-weight:700;letter-spacing:.01em;color:rgba(255,255,255,.95)}
h1{font-size:%dpx;font-weight:800;line-height:1.14;letter-spacing:-.01em}
.dev{position:absolute;inset-inline-end:58px;top:52px;width:224px;height:448px;
  border-radius:26px;overflow:hidden;background:%s;box-shadow:0 30px 70px rgba(0,0,0,.35)}
.dev img{display:block;width:224px}
</style></head><body><div class="g">
<div class="txt"><div class="kicker"><div class="icon">%s</div>
<span class="name">%s</span></div><h1>%s</h1></div>
<div class="dev"><img src="file://%s"></div>
</div></body></html>""" % (
        lang, "rtl" if rtl else "ltr", fonts_css(rtl), fam,
        p.primary, p.deep, darken(p.deep, 0.22),
        nsize, size, p.paper,
        icon(MOTIFS.get(cfg.APP["motif"], "list"), 26, "#fff"), name, promise, src)
    shot(html, os.path.join(out_dir, lang, "feature.png"), (1024, 500))

    claim = cfg.SEARCH["claim_en"] if lang == "en" else cfg.SEARCH["claim_ar"]
    inner = "<div style='line-height:0'><img src='file://%s' style='display:block;width:396px'></div>" % src
    html = canvas2.canvas_html(p, lang, name, claim, "", inner, motif=cfg.APP["motif"],
                               phone_top=cfg.SEARCH["phone_top"],
                               headline_size=cfg.SEARCH["headline_size"])
    os.makedirs(os.path.join(os.path.dirname(out_dir), "search-ads", lang), exist_ok=True)
    shot(html, os.path.join(os.path.dirname(out_dir), "search-ads", lang, "search.png"),
         (canvas2.PROFILES["apple"]["W"], canvas2.PROFILES["apple"]["H"]))



def check_captures(root):
    """The captures must be the ones the config says they are.

    captures_commit is a claim about provenance: this set was cut from captures
    written at that head. Nothing enforced it, so a re-shot capture with an
    unbumped field made the frames look unchanged and correct while certifying
    the wrong commit. Compare every capture against what HEAD holds and refuse to
    build when one differs.

    The captures are compared against HEAD, not against captures_commit, because
    the capture workflow commits the set on top of the head it ran on: the head
    names the app code, the commit after it carries the pixels. A capture dropped
    into the tree without a commit still fails, which is the case worth failing.

    A config with no commit at all refuses to build: a frame whose provenance is
    None is a picture of an unknown tree, and the field exists to stop exactly
    that. Name the head the captures were shot at before rendering again.
    """
    commit = cfg.APP.get("captures_commit")
    if not commit:
        raise SystemExit(
            "captures_commit is unset: this set would certify a tree nobody can "
            "name. Re-shoot the captures at head, put that head in "
            "set_config.py's captures_commit, and render again.")
    capdir = cfg.APP["captures_dir"]
    names = sorted({s[0] for s in cfg.APPLE} | {s[0] for s in cfg.PLAY})
    stale = []
    for name in names:
        for suffix in ("", "_ar"):
            rel = os.path.join(capdir, name + suffix + ".png")
            path = os.path.join(root, rel)
            if not os.path.exists(path):
                stale.append("%s is missing" % rel)
                continue
            want = subprocess.run(["git", "-C", root, "rev-parse", "HEAD:%s" % rel],
                                  capture_output=True, text=True)
            if want.returncode != 0:
                stale.append("%s is not committed" % rel)
                continue
            got = subprocess.run(["git", "-C", root, "hash-object", path],
                                 capture_output=True, text=True).stdout.strip()
            if got != want.stdout.strip():
                stale.append("%s is not the file HEAD holds" % rel)
    if stale:
        raise SystemExit(
            "the captures are not the committed set (%s): %s. Re-shoot them at "
            "head and commit the set, or the frames will certify a tree they were "
            "not cut from." % (commit, "; ".join(stale)))

def check_freshness(root):
    """A set is only as current as the last commit on the branch.

    captures_commit names the head the captures were shot at. A commit after it
    that can move a pixel - a lib change, a dependency bump, a new asset, a
    change to the capture harness - means these frames may certify a tree that no longer
    exists, and nothing else here would notice: the captures still match the
    commit they came from, because that commit is in the past. Refuse to build
    and say how far behind the set is.
    """
    commit = cfg.APP.get("captures_commit")
    if not commit:
        return
    # captures_dir is deliberately absent: the capture workflow commits the set
    # on top of the head it ran on, so that commit always sits after
    # captures_commit and would make every freshly shot set look stale. The set
    # is checked against HEAD instead, by check_captures.
    paths = ["lib", "pubspec.yaml", "pubspec.lock", "assets", "test"]
    r = subprocess.run(["git", "-C", root, "rev-list", "--count", "%s..HEAD" % commit, "--"] + paths,
                       capture_output=True, text=True)
    if r.returncode != 0:
        raise SystemExit("captures_commit %s is not a commit in this clone: %s"
                         % (commit, r.stderr.strip()))
    behind = int(r.stdout.strip() or "0")
    if behind:
        log = subprocess.run(["git", "-C", root, "log", "--oneline", "%s..HEAD" % commit, "--"] + paths,
                             capture_output=True, text=True).stdout.strip()
        raise SystemExit(
            "%d commit(s) after captures_commit (%s) can move a pixel:\n%s\n"
            "Re-run the store-captures workflow at head and put that head in "
            "captures_commit. If the captures come back byte-identical the set "
            "stands, and the bump records that it was checked at that head."
            % (behind, commit, log))



def creatives(lang, out_dir):
    """Apple header 3840x1646 and search 3840x2560 from a real capture."""
    cap_name = (getattr(cfg, "SEARCH", {}) or {}).get("capture") or cfg.FEATURE["capture"]
    # capture_path signatures differ by app; try profile-aware then plain.
    try:
        src = capture_path(cap_name, lang, "apple")
    except TypeError:
        try:
            src = capture_path(cap_name, lang)
        except TypeError:
            src = capture_path(cap_name + ("_ar" if lang == "ar" else ""), lang)
    if not os.path.exists(src):
        # Some harnesses prefix language instead of suffixing it.
        d = os.path.dirname(src)
        for cand in (os.path.join(d, lang + "_" + cap_name + ".png"),
                     os.path.join(d, cap_name + ("_ar" if lang == "ar" else "") + ".png")):
            if os.path.exists(cand):
                src = cand; break
    src = os.path.abspath(src)
    p = pal(); rtl = lang == "ar"
    fam = "'Almarai', sans-serif" if rtl else "'Noto Sans', 'Almarai', sans-serif"
    name = cfg.APP["name_en"] if lang == "en" else cfg.APP["name_ar"]
    search = getattr(cfg, "SEARCH", {}) or {}
    headline = search.get("claim_en" if lang == "en" else "claim_ar") or cfg.FEATURE["promise_en" if lang == "en" else "promise_ar"]
    made = 0
    for kind, (W, H) in (("header", (3840, 1646)), ("search", (3840, 2560))):
        phone_h = int(H * (0.80 if kind == "header" else 0.62))
        phone_w = int(phone_h * 1170 / 2532.0)
        head_size = 150 if len(headline) < 46 else (128 if len(headline) < 62 else 108)
        html = """<!doctype html><html lang="%s" dir="%s"><head><meta charset="utf-8">
<style>%s
*{margin:0;padding:0;box-sizing:border-box}
body{width:%dpx;height:%dpx;overflow:hidden;font-family:%s}
.g{position:relative;width:%dpx;height:%dpx;overflow:hidden;background:linear-gradient(135deg,%s 0%%,%s 70%%,%s 100%%);color:#fff}
.brand{position:absolute;inset-inline-start:220px;top:150px;display:flex;align-items:center;gap:26px}
.dot{width:96px;height:96px;border-radius:30px;background:rgba(255,255,255,.18);display:flex;align-items:center;justify-content:center}
.bname{font-size:56px;font-weight:700;color:rgba(255,255,255,.95)}
h1{position:absolute;inset-inline-start:220px;top:330px;width:%dpx;font-size:%dpx;font-weight:800;line-height:1.18}
.dev{position:absolute;inset-inline-end:220px;top:%dpx;width:%dpx;height:%dpx;border-radius:64px;overflow:hidden;background:%s;box-shadow:0 60px 160px rgba(0,0,0,.38)}
.dev img{display:block;width:%dpx}
</style></head><body><div class="g">
<div class="brand"><div class="dot">%s</div><span class="bname">%s</span></div>
<h1>%s</h1><div class="dev"><img src="file://%s"></div>
</div></body></html>""" % (
            lang, "rtl" if rtl else "ltr", fonts_css(rtl), W, H, fam, W, H,
            p.primary, p.deep, darken(p.deep, 0.22), int(W * 0.44), head_size,
            int((H - phone_h) / 2) if kind == "header" else 900, phone_w, phone_h,
            p.paper, phone_w, icon(MOTIFS.get(cfg.APP["motif"], "list"), 52, "#fff"), name, headline, src)
        if kind == "header":
            out = os.path.join(os.path.dirname(out_dir), "header", lang, "header.png")
        else:
            out = os.path.join(os.path.dirname(out_dir), "search-ads", lang, "search.png")
        shot(html, out, (W, H)); made += 1
    return made

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo")
    ap.add_argument("--out", default=os.path.join(HERE, "out"))
    ap.add_argument("--langs", default="en,ar")
    ap.add_argument("--profile", default="both", choices=["apple", "play", "ipad", "both"])
    ap.add_argument("--skip-graphics", action="store_true")
    args = ap.parse_args()
    global ROOT
    root = repo_root(args.repo)
    ROOT = root
    check_captures(root)
    check_freshness(root)
    fonts = os.path.join(root, "assets", "fonts", "almarai")
    if os.path.isdir(fonts):
        os.environ["APP_FONT_DIR"] = fonts
    langs = [x for x in args.langs.split(",") if x]
    made = 0
    for lang in langs:
        if args.profile in ("apple", "both"):
            for i, s in enumerate(cfg.APPLE, start=1):
                frame(s, lang, os.path.join(args.out, "app-store", lang, "%02d.png" % i))
                made += 1
        if args.profile in ("play", "both"):
            for i, s in enumerate(cfg.PLAY, start=1):
                frame(s, lang, os.path.join(args.out, "google-play", lang, "%02d.png" % i),
                      profile="play")
                made += 1
        if args.profile in ("ipad", "both"):
            # The tablet set: the same frames drawn on a 3:4 canvas from captures
            # taken at tablet size, so the app lays out at tablet width rather
            # than being stretched up from a phone.
            # The tablet set has its own list: ten screens, one of which the
            # phone sets do not carry.
            for i, s in enumerate(getattr(cfg, "IPAD", cfg.APPLE), start=1):
                frame(s, lang, os.path.join(args.out, "ipad", lang, "%02d.png" % i),
                      profile="ipad")
                made += 1
        if not args.skip_graphics and args.profile in ("apple", "play", "both"):
            graphics(lang, os.path.join(args.out, "graphics"))
            made += 2
            made += creatives(lang, os.path.join(args.out, "graphics"))
    print("built %d files into %s (captures from %s)" % (made, args.out, cfg.APP["captures_commit"]))

    # A render is not done until the frames are known to be free of the
    # framework's debug banner: a flag in a harness can be dropped again, a pixel
    # check cannot. Non-zero here fails the render.
    import subprocess as _sp, sys as _sys
    _check = os.path.join(os.path.dirname(os.path.abspath(__file__)), "check_frames.py")
    if _sp.call([_sys.executable, _check, args.out]) != 0:
        raise SystemExit("render refused: a frame carries the framework's debug banner")


if __name__ == "__main__":
    main()
