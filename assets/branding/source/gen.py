import base64, sys

OUT = sys.argv[1]
S = 1024
R = 228  # tile corner radius (~22%)


def tile_clip(id_):
    return f'<clipPath id="{id_}"><rect width="{S}" height="{S}" rx="{R}"/></clipPath>'


# ---------------------------------------------------------------- mascot tile
b64 = base64.b64encode(open("mascot_cut.png", "rb").read()).decode()
mw, mh = 581, 499
sc = 1.24
w, h = mw * sc, mh * sc
mx, my = (S - w) / 2 - 4, (S - h) / 2 + 20
body_cx, body_cy = mx + 0.42 * w, my + 0.62 * h  # centre of the blob body


def mascot_svg(square=False, mark=False, bg_only=False, fg_scale=None):
    glow = (f'<circle cx="{body_cx:.0f}" cy="{body_cy:.0f}" r="300" fill="#7C5CFF" opacity=".16" filter="url(#blur80)"/>'
            f'<ellipse cx="{body_cx+10:.0f}" cy="{my+h-18:.0f}" rx="250" ry="40" fill="#3B2BC8" opacity=".22" filter="url(#blur28)"/>')
    img = f'<image x="{mx:.1f}" y="{my:.1f}" width="{w:.1f}" height="{h:.1f}" xlink:href="data:image/png;base64,{b64}"/>'
    if fg_scale:
        mark = True
    clip = "" if square else ' clip-path="url(#tc)"'
    rim = (
        ""
        if square
        else f'<rect x="5" y="5" width="{S-10}" height="{S-10}" rx="{R-5}" fill="none" stroke="#FFFFFF" stroke-opacity=".95" stroke-width="10"/>'
        f'<rect x="1" y="1" width="{S-2}" height="{S-2}" rx="{R-1}" fill="none" stroke="#B9A9F2" stroke-opacity=".55" stroke-width="2"/>'
    )
    bg = (
        ""
        if mark
        else f"""
  <g{clip}>
    <rect width="{S}" height="{S}" fill="url(#mBase)"/>
    <rect width="{S}" height="{S}" fill="url(#mLav)"/>
    <rect width="{S}" height="{S}" fill="url(#mHi)"/>
    {'' if bg_only else glow}
  </g>
  {rim}"""
    )
    return f"""<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{S}" height="{S}" viewBox="0 0 {S} {S}">
  <defs>
    {tile_clip("tc")}
    <linearGradient id="mBase" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="#FFFFFF"/><stop offset=".55" stop-color="#F6F1FF"/><stop offset="1" stop-color="#E4D9FD"/>
    </linearGradient>
    <radialGradient id="mLav" cx=".55" cy="1.05" r=".75">
      <stop offset="0" stop-color="#CDBDFB" stop-opacity=".95"/><stop offset="1" stop-color="#CDBDFB" stop-opacity="0"/>
    </radialGradient>
    <radialGradient id="mHi" cx=".18" cy=".1" r=".6">
      <stop offset="0" stop-color="#FFFFFF" stop-opacity=".95"/><stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/>
    </radialGradient>
    <filter id="blur80" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="80"/></filter>
    <filter id="blur28" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="28"/></filter>
  </defs>{bg}
  {'' if bg_only else (f'<g transform="translate(512,530) scale({fg_scale}) translate(-512,-530)">{glow}{img}</g>' if fg_scale else img)}
</svg>"""


# ---------------------------------------------------------------- star-b path
# Redrawn from the top-right "b with a star" of the reference sheet, in its own
# 442 x 475 box (origin = top-left of the letter).
B_PATH = (
    "M0,52 C0,18 30,-4 62,10 L150,52 C164,59 170,72 170,88 L170,178 "
    "C205,153 240,143 276,143 A166,166 0 0 1 276,475 L72,475 "
    "C32,475 0,443 0,403 Z"
)


def star(cx, cy, r, k=0.17):
    p = lambda x, y: f"{cx+x*r:.1f},{cy+y*r:.1f}"
    return (
        f"M{p(0,-1)} C{p(k,-k*1.6)} {p(k*1.6,-k)} {p(1,0)} "
        f"C{p(k*1.6,k)} {p(k,k*1.6)} {p(0,1)} "
        f"C{p(-k,k*1.6)} {p(-k*1.6,k)} {p(-1,0)} "
        f"C{p(-k*1.6,-k)} {p(-k,-k*1.6)} {p(0,-1)} Z"
    )


STAR_CUT = star(205, 311, 112, 0.16)
B_FULL = B_PATH + " " + STAR_CUT


# ---------------------------------------------------------------- sky tile
def clouds(circles):
    return "".join(f'<circle cx="{x}" cy="{y}" r="{r}"/>' for x, y, r in circles)


BACK_CLOUDS = [(60, 720, 150), (230, 660, 130), (420, 700, 120), (640, 660, 140), (860, 620, 160), (1010, 690, 150)]
FRONT_L = [(-10, 790, 130), (140, 760, 120), (280, 800, 105), (385, 772, 92), (470, 860, 90)]
FRONT_R = [(600, 960, 110), (590, 880, 105), (720, 805, 122), (870, 760, 135), (1010, 800, 125)]
BASE_L = (-60, 840, 560, 1024)
BASE_R = (600, 860, 1100, 1024)


def cloud_clip(id_, circles, base):
    x0, y0, x1, y1 = base
    return (f'<clipPath id="{id_}">' + clouds(circles)
            + f'<rect x="{x0}" y="{y0}" width="{x1-x0}" height="{y1-y0}"/></clipPath>')


def sparkle(cx, cy, r):
    return f'<path d="{star(cx, cy, r, .14)}"/>'


BX, BY = 292, 218

SKY_DEFS = f"""{tile_clip("tc")}
    <linearGradient id="sBase" x1="0" y1="1" x2="1" y2="0">
      <stop offset="0" stop-color="#8B2CF5"/><stop offset=".42" stop-color="#4C3DFF"/><stop offset="1" stop-color="#1673FF"/>
    </linearGradient>
    <radialGradient id="sGlowL" cx="0" cy=".62" r=".55">
      <stop offset="0" stop-color="#C04DFF" stop-opacity=".75"/><stop offset="1" stop-color="#C04DFF" stop-opacity="0"/>
    </radialGradient>
    <radialGradient id="sGlowT" cx=".75" cy="0" r=".7">
      <stop offset="0" stop-color="#6FB8FF" stop-opacity=".45"/><stop offset="1" stop-color="#6FB8FF" stop-opacity="0"/>
    </radialGradient>
    <radialGradient id="moon" cx=".5" cy=".5" r=".5">
      <stop offset="0" stop-color="#B9A4FF" stop-opacity=".30"/><stop offset=".92" stop-color="#9F8BFF" stop-opacity=".22"/><stop offset="1" stop-color="#9F8BFF" stop-opacity="0"/>
    </radialGradient>
    <linearGradient id="cBack" x1="0" y1="0" x2="1" y2="0">
      <stop offset="0" stop-color="#B58CFF"/><stop offset="1" stop-color="#5FA8FF"/>
    </linearGradient>
    <linearGradient id="cFrontL" gradientUnits="userSpaceOnUse" x1="0" y1="640" x2="560" y2="1024">
      <stop offset="0" stop-color="#E8D9FF"/><stop offset=".55" stop-color="#BFA2FF"/><stop offset="1" stop-color="#9C7BFF"/>
    </linearGradient>
    <linearGradient id="cFrontR" gradientUnits="userSpaceOnUse" x1="520" y1="700" x2="1024" y2="1000">
      <stop offset="0" stop-color="#C9B6FF"/><stop offset=".5" stop-color="#8FC8FF"/><stop offset="1" stop-color="#3FD2FF"/>
    </linearGradient>
    <linearGradient id="cSheenL" gradientUnits="userSpaceOnUse" x1="0" y1="630" x2="0" y2="860">
      <stop offset="0" stop-color="#FFFFFF" stop-opacity=".6"/><stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/>
    </linearGradient>
    <linearGradient id="cSheenR" gradientUnits="userSpaceOnUse" x1="0" y1="625" x2="0" y2="880">
      <stop offset="0" stop-color="#FFFFFF" stop-opacity=".5"/><stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/>
    </linearGradient>
    {cloud_clip("clL", FRONT_L, BASE_L)}
    {cloud_clip("clR", FRONT_R, BASE_R)}
    {cloud_clip("clB", BACK_CLOUDS, (-60, 700, 1100, 1024))}
    <linearGradient id="bFill" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="0" y2="475">
      <stop offset="0" stop-color="#FFFFFF"/><stop offset=".55" stop-color="#F1ECFF"/><stop offset="1" stop-color="#D3C2FF"/>
    </linearGradient>
    <linearGradient id="bTint" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="442" y2="0">
      <stop offset=".35" stop-color="#9FD8FF" stop-opacity="0"/><stop offset="1" stop-color="#9FD8FF" stop-opacity=".75"/>
    </linearGradient>
    <linearGradient id="bRim" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="442" y2="475">
      <stop offset="0" stop-color="#FFFFFF"/><stop offset=".5" stop-color="#D9CCFF"/><stop offset="1" stop-color="#7FD6FF"/>
    </linearGradient>
    <linearGradient id="mkRim" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="442" y2="475">
      <stop offset="0" stop-color="#8B2CF5"/><stop offset=".55" stop-color="#4C3DFF"/><stop offset="1" stop-color="#1FA8FF"/>
    </linearGradient>
    <filter id="bShadow" x="-30%" y="-30%" width="160%" height="160%">
      <feDropShadow dx="0" dy="18" stdDeviation="22" flood-color="#2A0F9E" flood-opacity=".45"/>
    </filter>
    <filter id="cShadow" x="-30%" y="-30%" width="160%" height="160%">
      <feDropShadow dx="0" dy="-8" stdDeviation="14" flood-color="#2B1AA8" flood-opacity=".35"/>
    </filter>
    <filter id="glow" x="-100%" y="-100%" width="300%" height="300%">
      <feGaussianBlur stdDeviation="10" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge>
    </filter>
    <filter id="soft" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="3"/></filter>"""


def letter(rim="bRim", width=5):
    return f"""<path d="{B_FULL}" fill-rule="evenodd" fill="url(#bFill)"/>
      <path d="{B_FULL}" fill-rule="evenodd" fill="url(#bTint)"/>
      <path d="{B_FULL}" fill-rule="evenodd" fill="none" stroke="url(#{rim})" stroke-width="{width}" stroke-linejoin="round"/>"""


def sky_svg(square=False, mark=False):
    if mark:
        return f"""<svg xmlns="http://www.w3.org/2000/svg" width="{S}" height="{S}" viewBox="0 0 {S} {S}">
  <defs>{SKY_DEFS}</defs>
  <g transform="translate(291,274)">{letter("mkRim", 7)}</g>
</svg>"""
    clip = "" if square else ' clip-path="url(#tc)"'
    rim = (
        ""
        if square
        else f"""<rect x="4" y="4" width="{S-8}" height="{S-8}" rx="{R-4}" fill="none" stroke="#FFFFFF" stroke-opacity=".35" stroke-width="8"/>
  <rect x="1" y="1" width="{S-2}" height="{S-2}" rx="{R-1}" fill="none" stroke="#3A22C8" stroke-opacity=".6" stroke-width="2"/>"""
    )
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="{S}" height="{S}" viewBox="0 0 {S} {S}">
  <defs>{SKY_DEFS}</defs>
  <g{clip}>
    <rect width="{S}" height="{S}" fill="url(#sBase)"/>
    <rect width="{S}" height="{S}" fill="url(#sGlowL)"/>
    <rect width="{S}" height="{S}" fill="url(#sGlowT)"/>
    <circle cx="372" cy="372" r="232" fill="url(#moon)"/>
    <g opacity=".5" filter="url(#soft)"><rect width="{S}" height="{S}" fill="url(#cBack)" clip-path="url(#clB)"/></g>
    <g transform="translate({BX},{BY})" filter="url(#bShadow)">{letter()}</g>
    <g filter="url(#cShadow)">
      <rect width="{S}" height="{S}" fill="url(#cFrontL)" clip-path="url(#clL)"/>
      <rect width="{S}" height="{S}" fill="url(#cSheenL)" clip-path="url(#clL)"/>
    </g>
    <g filter="url(#cShadow)">
      <rect width="{S}" height="{S}" fill="url(#cFrontR)" clip-path="url(#clR)"/>
      <rect width="{S}" height="{S}" fill="url(#cSheenR)" clip-path="url(#clR)"/>
    </g>
    <g fill="#FFFFFF" filter="url(#glow)">{sparkle(802,232,64)}{sparkle(880,420,24)}{sparkle(214,214,16)}</g>
  </g>
  {rim}
</svg>"""


files = {
    "blorple-mascot-tile.svg": mascot_svg(),
    "blorple-mascot-square.svg": mascot_svg(square=True),
    "blorple-mascot-mark.svg": mascot_svg(mark=True),
    "blorple-mascot-bg.svg": mascot_svg(square=True, bg_only=True),
    "blorple-mascot-fg.svg": mascot_svg(fg_scale=0.66),
    "blorple-sky-tile.svg": sky_svg(),
    "blorple-sky-square.svg": sky_svg(square=True),
    "blorple-star-b-mark.svg": sky_svg(mark=True),
}
for n, s in files.items():
    open(f"{OUT}/{n}", "w", encoding="utf-8").write(s)
print("ok", len(files))
