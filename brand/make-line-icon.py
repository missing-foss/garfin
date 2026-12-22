#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 missing-foss
#
# SPDX-License-Identifier: GPL-3.0-or-later
"""Draws the fish mark as line art and writes it out three ways.

Run from anywhere:  python3 brand/make-line-icon.py

Writes:
  brand/svg/garfin-mark-line.svg
      the line mark on the mark's own 64-unit grid, stroke in currentColor;
  android/app/src/main/res/drawable/ic_launcher_monochrome.xml
      the <monochrome> layer of the adaptive icon, which Android 13+ tints for
      themed icons and launchers fall back to when an icon pack has no entry;
  docs/icon-pack/arcticons.svg
      the same drawing to Arcticons' rules: 48 px canvas, inside their 43 px
      circle, 1 px #ffffff strokes, round caps and joins, no fills but dots.

All three are output: change the geometry here and re-run, never edit them.

Why line art: Android builds a themed icon from the alpha of the monochrome
layer alone, so the filled mark (garfin-mark-mono.svg) turns into a solid
silhouette with the eye as its only detail. Outlines keep the fish readable
and match the thin line style icon packs use.

The geometry is garfin-mark.svg's own. The body is its ellipse; the tail and
fins are its paths, cut where they meet the body so no line runs across it;
the eye and mouth are its eye circle and mouth curve. Nothing needs a renderer
or a third-party package.
"""

import math
import os

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

# --- The mark, in garfin-mark.svg's 64-unit coordinates -----------------------

BODY = (36.0, 32.0, 24.0, 17.5)  # cx, cy, rx, ry
EYE = (46.5, 26.5, 6.2)          # cx, cy, r
PUPIL = (48.8, 24.2)             # where the full-colour mark puts its highlight
MOUTH = ((43.0, 38.5), (47.5, 42.0), (52.0, 38.5))  # quadratic: start, control, end


def inside_body(p):
    cx, cy, rx, ry = BODY
    return ((p[0] - cx) / rx) ** 2 + ((p[1] - cy) / ry) ** 2 < 1.0


def lerp(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


def cubic_at(c, t):
    p01, p12, p23 = lerp(c[0], c[1], t), lerp(c[1], c[2], t), lerp(c[2], c[3], t)
    return lerp(lerp(p01, p12, t), lerp(p12, p23, t), t)


def split(c, t):
    """De Casteljau: the cubic c cut at t, as (before, after)."""
    p01, p12, p23 = lerp(c[0], c[1], t), lerp(c[1], c[2], t), lerp(c[2], c[3], t)
    a, b = lerp(p01, p12, t), lerp(p12, p23, t)
    m = lerp(a, b, t)
    return (c[0], p01, a, m), (m, b, p23, c[3])


def crossing(c):
    """Parameter where cubic c crosses the body outline (it must cross once)."""
    lo, hi = 0.0, 1.0
    side = inside_body(c[0])
    assert side != inside_body(c[3]), "curve does not cross the body"
    for _ in range(60):
        mid = (lo + hi) / 2
        if inside_body(cubic_at(c, mid)) == side:
            lo = mid
        else:
            hi = mid
    return (lo + hi) / 2


def body_y(x, sign):
    cx, cy, rx, ry = BODY
    return cy + sign * ry * math.sqrt(1 - ((x - cx) / rx) ** 2)


def tail():
    # garfin-mark.svg: M5 32c0-7 4-13 8.5-15.5v31C9 45 5 39 5 32Z. Its straight
    # edge at x=13.5 sits 1.5 inside the body, so only the parts above and
    # below the body are drawn.
    x = 13.5
    top, bottom = body_y(x, -1), body_y(x, 1)
    upper = ((5.0, 32.0), (5.0, 25.0), (9.0, 19.0), (x, 16.5))
    lower = ((5.0, 32.0), (5.0, 39.0), (9.0, 45.0), (x, 47.5))
    return [
        [("M", (x, top)), ("L", (x, 16.5)),
         ("C", (upper[2], upper[1], upper[0])),
         ("C", (lower[1], lower[2], lower[3])),
         ("L", (x, bottom))],
    ]


def dorsal():
    # M33 15c-2.5-7 1.5-12 8.5-12-1.5 5 .5 8.5 4 10.5Z. It starts inside the
    # body and ends just above it, so cut the start at the outline and drop
    # the end straight down onto the body. (Its own tangent runs almost
    # parallel to the body there and would meet it far to the right.)
    a = ((33.0, 15.0), (30.5, 8.0), (34.5, 3.0), (41.5, 3.0))
    b = ((41.5, 3.0), (40.0, 8.0), (42.0, 11.5), (45.5, 13.5))
    _, a = split(a, crossing(a))
    meet = (b[3][0], body_y(b[3][0], -1))
    return [[("M", a[0]), ("C", a[1:]), ("C", b[1:]), ("L", meet)]]


def pelvic():
    # M30 47c-2 5 1 8 6 8-1-3.5 0-5.5 2-7Z. Both ends sit inside the body.
    a = ((30.0, 47.0), (28.0, 52.0), (31.0, 55.0), (36.0, 55.0))
    b = ((36.0, 55.0), (35.0, 51.5), (36.0, 49.5), (38.0, 48.0))
    _, a = split(a, crossing(a))
    b, _ = split(b, crossing(b))
    return [[("M", a[0]), ("C", a[1:]), ("C", b[1:])]]


# --- Output -------------------------------------------------------------------

def fmt(v):
    s = f"{v:.2f}".rstrip("0").rstrip(".")
    return "0" if s == "-0" else s


def pt(p, tf):
    s, ox, oy = tf
    return f"{fmt(p[0] * s + ox)},{fmt(p[1] * s + oy)}"


def path_data(subpaths, tf):
    out = []
    for sub in subpaths:
        for op, args in sub:
            if op in ("M", "L"):
                out.append(f"{op}{pt(args, tf)}")
            else:
                out.append("C" + " ".join(pt(p, tf) for p in args))
    return " ".join(out)


def ellipse_data(cx, cy, rx, ry, tf):
    s, ox, oy = tf
    cx, cy, rx, ry = cx * s + ox, cy * s + oy, rx * s, ry * s
    return (f"M{fmt(cx - rx)},{fmt(cy)} A{fmt(rx)},{fmt(ry)} 0 1,0 {fmt(cx + rx)},{fmt(cy)} "
            f"A{fmt(rx)},{fmt(ry)} 0 1,0 {fmt(cx - rx)},{fmt(cy)} Z")


def mouth_data(tf):
    p0, p1, p2 = MOUTH
    return f"M{pt(p0, tf)} Q{pt(p1, tf)} {pt(p2, tf)}"


def strokes(tf):
    """Every stroked line, as path data."""
    return [
        ellipse_data(*BODY, tf),
        path_data(tail(), tf),
        path_data(dorsal(), tf),
        path_data(pelvic(), tf),
        ellipse_data(EYE[0], EYE[1], EYE[2], EYE[2], tf),
        mouth_data(tf),
    ]


def dot_data(center, size, tf):
    """A filled circle of diameter `size` in output units."""
    s, ox, oy = tf
    x, y, r = center[0] * s + ox, center[1] * s + oy, size / 2
    return (f"M{fmt(x - r)},{fmt(y)} A{fmt(r)},{fmt(r)} 0 1,0 {fmt(x + r)},{fmt(y)} "
            f"A{fmt(r)},{fmt(r)} 0 1,0 {fmt(x - r)},{fmt(y)} Z")


def extent():
    """Bounding box of the drawing in mark units, from sampled outlines."""
    pts = []
    cx, cy, rx, ry = BODY
    pts += [(cx + rx * math.cos(a / 90 * math.pi), cy + ry * math.sin(a / 90 * math.pi)) for a in range(180)]
    for sub in tail() + dorsal() + pelvic():
        cur = None
        for op, args in sub:
            if op in ("M", "L"):
                cur = args
                pts.append(cur)
            else:
                c = (cur,) + tuple(args)
                pts += [cubic_at(c, i / 40) for i in range(41)]
                cur = args[-1]
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    return min(xs), min(ys), max(xs), max(ys), pts


def centred(size, fit):
    """Transform placing the drawing's box centre at the canvas centre,
    scaled so every point lies within a circle of diameter `fit`."""
    x0, y0, x1, y1, pts = extent()
    mx, my = (x0 + x1) / 2, (y0 + y1) / 2
    reach = max(math.hypot(p[0] - mx, p[1] - my) for p in pts)
    s = (fit / 2) / reach
    return s, size / 2 - mx * s, size / 2 - my * s


def write(rel, text):
    path = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        f.write(text)
    print("wrote", rel)


def line_svg():
    tf = (1.0, 0.0, 0.0)
    paths = "\n".join(f'    <path d="{d}"/>' for d in strokes(tf))
    pupil = dot_data(PUPIL, 3.0, tf)
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="512" height="512" role="img" aria-label="Garfin">
  <title>Garfin — line mark (generated by brand/make-line-icon.py)</title>
  <g fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round">
{paths}
  </g>
  <path d="{pupil}" fill="currentColor"/>
</svg>
"""


def arcticons_svg():
    # Fit the 43 px template circle, less half a stroke so the line stays in.
    tf = centred(48, 43 - 1)
    paths = "\n".join(f'  <path d="{d}"/>' for d in strokes(tf))
    pupil = dot_data(PUPIL, 1.5, tf)
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48">
 <g fill="none" stroke="#fff" stroke-width="1" stroke-linecap="round" stroke-linejoin="round">
{paths}
 </g>
 <path d="{pupil}" fill="#fff"/>
</svg>
"""


# The monochrome layer shares the foreground's 108 dp canvas. Android shows
# the middle 72 and keeps the 66 dp circle safe. Filling that circle made the
# fish crowd the edge of the themed icon on the emulator, larger than the
# system's own glyphs beside it; a 48 dp circle sits with them.
MONO_FIT = 48.0
MONO_STROKE = 3.0


def monochrome_xml():
    tf = centred(108, MONO_FIT - MONO_STROKE)
    paths = "\n".join(
        f"""    <path
        android:pathData="{d}"
        android:strokeColor="#FFFFFFFF"
        android:strokeWidth="{fmt(MONO_STROKE)}"
        android:strokeLineCap="round"
        android:strokeLineJoin="round" />"""
        for d in strokes(tf))
    pupil = dot_data(PUPIL, MONO_STROKE * 1.5, tf)
    return f"""<?xml version="1.0" encoding="utf-8"?>
<!--
SPDX-FileCopyrightText: 2026 missing-foss

SPDX-License-Identifier: CC-BY-SA-4.0
-->
<!-- Generated by brand/make-line-icon.py; edit that and re-run, not this.
     The <monochrome> layer of the adaptive icon: Android tints its alpha for
     themed icons. Line art, so the fish keeps its outline and eye. -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
{paths}
    <path
        android:pathData="{pupil}"
        android:fillColor="#FFFFFFFF" />
</vector>
"""


if __name__ == "__main__":
    write("brand/svg/garfin-mark-line.svg", line_svg())
    write("android/app/src/main/res/drawable/ic_launcher_monochrome.xml", monochrome_xml())
    write("docs/icon-pack/arcticons.svg", arcticons_svg())
