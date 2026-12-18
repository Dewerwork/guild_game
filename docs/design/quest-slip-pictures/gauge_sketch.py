"""The sketch the gauge mockups were drawn with (quest slip build brief, QS5).

Not part of the game: the gauge is painted in GDScript in ui/art/gauge_art.gd.
This is here so its sizes, colours, angles and marks can be read exactly.
Run with Pillow: python3 gauge_sketch.py OUT_DIR
"""
import math, sys
from PIL import Image, ImageDraw

OUT = sys.argv[1]
BRASS, BRASS_LT, BRASS_DK, BRASS_OL = '#c99a3a', '#e8c66e', '#9c7426', '#4f3810'
FACE, FACE_SH = '#f3ead3', '#e2d5b7'
INK = '#281f17'
WOOD, WOOD_LT, WOOD_OL = '#5a3a22', '#7a5230', '#2b1a10'
PLATE = {'met': ('#4e8a3e', '#24461b', FACE), 'short': ('#efc94a', '#8a6614', INK), 'nobody': ('#a8261f', '#4f0f0a', FACE)}

GLYPHS = {
 'heavy_combat': ['.......##', '......###', '.....###.', '#...###..', '##.###...', '.####....', '..##.....', '.#.##....', '#...#....'],
 'wilderness':   ['....#....', '...###...', '..#####..', '...###...', '..#####..', '.#######.', '#########', '....#....', '...###...'],
 'negotiation':  ['.#######.', '#########', '##.#.#.##', '#########', '.#######.', '..##.....', '..#......', '.........', '.........'],
 'arcane':       ['....#....', '....#....', '...###...', '..#####..', '#########', '..#####..', '...###...', '....#....', '....#....'],
 'undead':       ['..#####..', '.#######.', '#########', '#..#.#..#', '#..#.#..#', '####.####', '.#######.', '..#.#.#..', '..#####..'],
 'beasts':       ['..##.##..', '..##.##..', '##.....##', '##.###.##', '..#####..', '.#######.', '.#######.', '..##.##..', '.........'],
 'traps':        ['..#####..', '.##...##.', '.#.....#.', '.#.....#.', '#########', '###...###', '####.####', '####.####', '#########'],
 'flying':       ['..#......', '..##.....', '...##....', '...###.##', '#########', '.#######.', '...###...', '..#......', '.........'],
}

def glyph(d, tag, x, y, col):
    for j, row in enumerate(GLYPHS[tag]):
        for i, c in enumerate(row):
            if c == '#':
                d.point([(x+i, y+j)], fill=col)

def lerp(a, b, t):
    return tuple(round(a[k] + (b[k]-a[k])*t) for k in range(3))

STOPS = [(168, 38, 31), (204, 100, 31), (217, 180, 58), (150, 168, 58), (78, 138, 62)]
def ramp(t):
    t = min(max(t, 0), 1) * (len(STOPS)-1)
    i = min(int(t), len(STOPS)-2)
    return '#%02x%02x%02x' % lerp(STOPS[i], STOPS[i+1], t-i)

def P(cx, cy, r, a):
    return (cx + r*math.cos(math.radians(a)), cy - r*math.sin(math.radians(a)))

def ang(f):            # nothing covered at 165 degrees (left), every line met at 15 (right)
    return 165 - 150*min(max(f, 0), 1)

def window(d, x, y, w, h, win):
    d.rectangle([x, y, x+w-1, y+h-1], fill=BRASS)
    if win is None:                              # no line: a closed shutter
        d.rectangle([x+1, y+1, x+w-2, y+h-2], fill=BRASS_DK)
        for yy in range(y+3, y+h-2, 3):
            d.line([(x+2, yy), (x+w-3, yy)], fill=BRASS)
        return
    tag, state, pips = win
    fill, ol, gcol = PLATE[state]
    d.rectangle([x+1, y+1, x+w-2, y+h-2], fill=fill)
    d.line([(x+1, y+1), (x+w-2, y+1)], fill=ol)
    gy = y+3 if state == 'short' else y + (h-9)//2
    glyph(d, tag, x + (w-9)//2, gy, gcol)
    if state == 'short':
        total = pips*2 + (pips-1)*2
        px0 = x + (w-total)//2
        for k in range(pips):
            d.rectangle([px0 + 4*k, y+h-6, px0 + 4*k + 1, y+h-5], fill=INK)

def gauge(f, wins):
    W, H = 158, 100
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx, cy = 79, 60
    d.rectangle([5, 97, 153, 99], fill=(0, 0, 0, 90))
    d.rectangle([3, 90, 155, 97], fill=WOOD, outline=WOOD_OL)
    d.line([(4, 91), (154, 91)], fill=WOOD_LT)
    # housing and face
    d.pieslice([cx-58, cy-58, cx+58, cy+58], 180, 360, fill=BRASS_OL)
    d.pieslice([cx-57, cy-57, cx+57, cy+57], 180, 360, fill=BRASS)
    for r in (54, 55):
        d.arc([cx-r, cy-r, cx+r, cy+r], 200, 265, fill=BRASS_LT)
        d.arc([cx-r, cy-r, cx+r, cy+r], 300, 345, fill=BRASS_DK)
    d.pieslice([cx-51, cy-51, cx+51, cy+51], 180, 360, fill=BRASS_OL)
    d.pieslice([cx-50, cy-50, cx+50, cy+50], 180, 360, fill=FACE)
    # the band in 15 steps, red at the left, yellow in the middle, green at the right
    N = 15
    for i in range(N):
        a0, a1 = ang(i/N), ang((i+1)/N)
        d.pieslice([cx-47, cy-47, cx+47, cy+47], -a0, -a1, fill=ramp((i+0.5)/N))
    d.pieslice([cx-35, cy-35, cx+35, cy+35], -ang(0)-1, -ang(1)+1, fill=FACE)
    # ticks at the quarters
    for q in range(5):
        a = ang(q/4)
        d.line([P(cx, cy, 31, a), P(cx, cy, 47, a)], fill=INK)
    # the cross at the left end, the tick at the right, engraved in the face under the band's ends
    d.line([(32, 52), (37, 57)], fill='#a8261f', width=2)
    d.line([(37, 52), (32, 57)], fill='#a8261f', width=2)
    d.line([(119, 54), (122, 57)], fill='#2f5f25', width=2)
    d.line([(122, 57), (127, 51)], fill='#2f5f25', width=2)
    # rest pin at the left
    px, py = P(cx, cy, 49, 170)
    d.rectangle([px-1, py-1, px+1, py+1], fill=BRASS_DK, outline=BRASS_OL)
    # glass glint
    d.arc([cx-48, cy-48, cx+48, cy+48], 222, 236, fill='#fffaf0')
    # needle, drawn before the panel so the panel hides its tail
    a = ang(f)
    tip = P(cx, cy, 46, a)
    tail = P(cx, cy, -6, a)
    nx, ny = math.cos(math.radians(a+90))*1.5, -math.sin(math.radians(a+90))*1.5
    d.polygon([tip, (tail[0]+nx, tail[1]+ny), (tail[0]-nx, tail[1]-ny)], fill=INK)
    # the front panel with four windows, one for each line of the job
    d.rectangle([6, cy, 152, 90], fill='#3b2a1e', outline='#1e140d')
    d.line([(7, cy+1), (151, cy+1)], fill=BRASS)
    d.line([(7, cy+2), (151, cy+2)], fill=BRASS_DK)
    for k in range(4):
        window(d, 12 + 35*k, cy+6, 29, 22, wins[k] if k < len(wins) else None)
    d.ellipse([cx-5, cy-5, cx+5, cy+5], fill=BRASS, outline=BRASS_OL)
    d.point([(cx-2, cy-2), (cx-1, cy-2)], fill=BRASS_LT)
    return im

def save(name, im, scale=3, bg='#6b4529'):
    im.save(f'{OUT}/{name}.png')
    big = Image.new('RGBA', im.size, bg)
    big.alpha_composite(im)
    big.resize((im.width*scale, im.height*scale), Image.NEAREST).save(f'{OUT}/{name}_x3.png')

A, N = 'arcane', 'negotiation'
states = {
 'g2_none':   (0,     [(A, 'nobody', 0), (N, 'nobody', 0)]),
 'g2_bi':     (3/6,   [(A, 'met', 0), (N, 'nobody', 0)]),
 'g2_bc':     (3/6,   [(A, 'short', 2), (N, 'short', 1)]),
 'g2_bci':    (5/6,   [(A, 'met', 0), (N, 'short', 1)]),
 'g2_all':    (1,     [(A, 'met', 0), (N, 'met', 0)]),
}
for name, (f, wins) in states.items():
    save(name, gauge(f, wins))
# the tag marks in ink, for the slip and the key
for tag in GLYPHS:
    im = Image.new('RGBA', (9, 9), (0, 0, 0, 0))
    glyph(ImageDraw.Draw(im), tag, 0, 0, INK)
    im.save(f'{OUT}/mark_{tag}.png')
# one window in each of its four states
for name, win in [('win_met', (N, 'met', 0)), ('win_short', (N, 'short', 2)), ('win_nobody', (N, 'nobody', 0)), ('win_closed', None)]:
    im = Image.new('RGBA', (31, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 30, 23], fill='#3b2a1e')
    window(d, 1, 1, 29, 22, win)
    im.save(f'{OUT}/{name}.png')

for tag in GLYPHS:
    im = Image.new('RGBA', (35, 11), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for k, state in enumerate(('met', 'short', 'nobody')):
        fill, ol, gcol = PLATE[state]
        d.rectangle([k*12, 0, k*12 + 10, 10], fill=fill)
        glyph(d, tag, k*12 + 1, 1, gcol)
    im.save(f'{OUT}/strip_{tag}.png')
