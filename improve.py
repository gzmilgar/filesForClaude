#!/usr/bin/env python3
"""Safe typographic polish for the Clean Core deck.
- Keeps Arial.
- Raises sub-11pt fonts toward a readable floor, but ONLY where a real
  text-fit simulation (Liberation Sans == Arial metrics) proves the text
  still fits the box (line wraps + vertical height). No overflow.
- Strengthens the cover hero title.
"""
from pptx import Presentation
from pptx.util import Emu, Pt
from PIL import ImageFont

REG = "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf"
BLD = "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf"
EMU_PER_IN = 914400
_cache = {}

def font(size_pt, bold):
    key = (round(size_pt, 1), bool(bold))
    if key not in _cache:
        # PIL size in px ~ pt at 72dpi; we work in points consistently
        _cache[key] = ImageFont.truetype(BLD if bold else REG, int(round(size_pt)))
    return _cache[key]

def text_w_pt(s, size_pt, bold):
    """Width of string in points at given pt size."""
    if not s:
        return 0.0
    f = font(size_pt, bold)
    return f.getlength(s)

def wrap_lines(text, size_pt, bold, inner_w_pt):
    """Greedy word-wrap; returns number of visual lines."""
    if text == "":
        return 1
    words = text.split(" ")
    lines = 1
    cur = ""
    for w in words:
        trial = w if cur == "" else cur + " " + w
        if text_w_pt(trial, size_pt, bold) <= inner_w_pt or cur == "":
            cur = trial
        else:
            lines += 1
            cur = w
    return lines

def frame_metrics(shape):
    tf = shape.text_frame
    ml = tf.margin_left if tf.margin_left is not None else Pt(7.2)  # 0.1in
    mr = tf.margin_right if tf.margin_right is not None else Pt(7.2)
    mt = tf.margin_top if tf.margin_top is not None else Pt(3.6)    # 0.05in
    mb = tf.margin_bottom if tf.margin_bottom is not None else Pt(3.6)
    inner_w = (shape.width - ml - mr) / EMU_PER_IN * 72.0
    inner_h = (shape.height - mt - mb) / EMU_PER_IN * 72.0
    return inner_w, inner_h

def frame_height_pt(shape, size_override=None):
    """Simulated stacked height of all paragraphs (pt). size_override: dict run->size."""
    tf = shape.text_frame
    inner_w, _ = frame_metrics(shape)
    total = 0.0
    word_wrap = tf.word_wrap
    for p in tf.paragraphs:
        if not p.runs:
            # empty paragraph -> roughly one blank line at ~12pt
            total += 12 * 1.2
            continue
        # paragraph size = max run size (lines wrap at largest)
        # measure full paragraph text with each run's size; approximate by
        # using the dominant (max) size for wrap + line height
        ptext = "".join(r.text for r in p.runs)
        szs = []
        for r in p.runs:
            s = size_override.get(id(r), r.font.size.pt if r.font.size else 12) if size_override else (r.font.size.pt if r.font.size else 12)
            szs.append(s)
        psize = max(szs) if szs else 12
        if word_wrap is False:
            nlines = 1
        else:
            nlines = wrap_lines(ptext, psize, any(r.font.bold for r in p.runs), inner_w)
        # space before/after
        sb = (p.space_before.pt if p.space_before is not None else 0)
        sa = (p.space_after.pt if p.space_after is not None else 0)
        total += nlines * psize * 1.2 + sb + sa
    return total

def try_raise_frame(shape, floor_map, slide_no, log):
    """Raise sub-11 runs toward floor; apply largest that fits height."""
    tf = shape.text_frame
    sub_runs = []
    for p in tf.paragraphs:
        for r in p.runs:
            if r.font.size and r.font.size.pt < 11:
                sub_runs.append(r)
    if not sub_runs:
        return
    inner_w, inner_h = frame_metrics(shape)
    # candidate increments to try (largest first) per run based on its size
    def target_for(sz):
        if sz <= 8: return [10.0, 9.5, 9.0, sz]
        if sz <= 9: return [10.5, 10.0, 9.5, sz]
        if sz <= 9.5: return [11.0, 10.5, 10.0, sz]
        if sz < 11: return [11.0, 10.5, sz]
        return [sz]
    # We raise uniformly: pick a single delta strategy — try to bring all
    # sub runs to the best common outcome by testing decreasing targets.
    applied = {}
    # Build per-run ordered candidate lists
    cand = {id(r): target_for(r.font.size.pt) for r in sub_runs}
    maxlen = max(len(v) for v in cand.values())
    chosen = None
    for level in range(maxlen):
        override = {}
        for r in sub_runs:
            lst = cand[id(r)]
            override[id(r)] = lst[min(level, len(lst)-1)]
        h = frame_height_pt(shape, override)
        if h <= inner_h * 0.90:
            chosen = override
            break
    if chosen is None:
        # nothing fits beyond original; skip
        log.append(f"  [S{slide_no}] '{shape.name}': skip (no safe increase)")
        return
    changed = []
    originals = {}
    for r in sub_runs:
        new = chosen[id(r)]
        old = r.font.size.pt
        if new > old:
            originals[id(r)] = r.font.size
            r.font.size = Pt(new)
            changed.append((r, old, new, r.text[:24]))
    # HARD POST-CHECK: re-measure applied state; revert frame if > 90% full
    if changed:
        h = frame_height_pt(shape)
        if h > inner_h * 0.90:
            for r, old, new, t in changed:
                r.font.size = originals[id(r)]
            log.append(f"  [S{slide_no}] '{shape.name}': REVERTED (would fill {h/inner_h*100:.0f}%)")
            return
        for r, old, new, t in changed:
            log.append(f"  [S{slide_no}] {old}->{new}pt : '{t}'")

def main():
    prs = Presentation("original.pptx")
    log = []

    # ---- Cover hero (slide 1) title 40 -> 44 (single line, ample box) ----
    s1 = prs.slides[0]
    for sh in s1.shapes:
        if sh.has_text_frame and sh.name == "TextBox 5":
            for p in sh.text_frame.paragraphs:
                for r in p.runs:
                    if r.font.size and abs(r.font.size.pt-40) < 0.1:
                        # verify width fits
                        iw,_ = frame_metrics(sh)
                        if text_w_pt(r.text, 44, True) <= iw:
                            r.font.size = Pt(44); log.append("  [S1] 40->44pt cover title")

    # ---- Tiny decision-tree labels: keep on one line, raise ----
    # handle word_wrap off for micro label boxes so they never wrap
    micro_label_texts = {"EVET", "HAYIR"}
    for i, slide in enumerate(prs.slides):
        for sh in slide.shapes:
            if sh.has_text_frame:
                txt = sh.text_frame.text.strip()
                if txt in micro_label_texts and sh.text_frame.word_wrap is not False:
                    sh.text_frame.word_wrap = False

    # ---- Global safe raise of sub-11pt fonts ----
    for i, slide in enumerate(prs.slides):
        for sh in slide.shapes:
            if sh.has_text_frame and sh.text_frame.text.strip():
                try_raise_frame(sh, None, i+1, log)

    prs.save("improved.pptx")
    print("\n".join(log))
    print(f"\nTOTAL CHANGES LOGGED: {len([l for l in log if '->' in l])}")

if __name__ == "__main__":
    main()
