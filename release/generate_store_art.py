"""Generate Prisma Pour icon/feature graphic from original vector-like shapes."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'release' / 'store'
OUT.mkdir(parents=True, exist_ok=True)
FONT = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
ACCENT = '#c5f186'


def background(size):
    w, h = size
    image = Image.new('RGB', size)
    pixels = image.load()
    assert pixels is not None
    for y in range(h):
        for x in range(w):
            glow = max(0, 1 - ((x / w - .2) ** 2 + (y / h - .1) ** 2) / .36)
            pixels[x, y] = (int(15 + 22 * glow), int(27 + 35 * glow), int(36 + 30 * glow))
    return image.convert('RGBA')


def bottle(draw, x, y, scale, liquid, cap=False):
    s = scale
    body = (x + 12*s, y + 34*s, x + 95*s, y + 172*s)
    draw.rounded_rectangle(body, radius=21*s, fill='#1c333c', outline='#a4c1bf', width=3*s)
    bottom = y + 163*s
    for layer, color in enumerate(liquid):
        top = bottom - 30*s
        draw.rounded_rectangle((x+19*s, top, x+88*s, bottom+3*s), radius=9*s,
                               fill=color)
        draw.ellipse((x+20*s, top-5*s, x+87*s, top+8*s), fill=color)
        bottom = top
    draw.line((x+26*s, y+47*s, x+26*s, y+139*s), fill='#ffffff5c', width=4*s)
    draw.rounded_rectangle((x+2*s, y+24*s, x+104*s, y+40*s), radius=8*s,
                           fill='#e0f0eb', outline='#ffffff', width=2*s)
    if cap:
        draw.rounded_rectangle((x+20*s, y+5*s, x+88*s, y+29*s), radius=7*s,
                               fill='#c58c5e', outline='#f2c79b', width=2*s)
        draw.ellipse((x+20*s, y, x+88*s, y+13*s), fill='#e6b78b')


def icon():
    scale = 3
    size = 512*scale
    image = background((size, size))
    draw = ImageDraw.Draw(image)
    draw.ellipse((90, 90, 1460, 1460), outline='#395a60', width=8)
    colors = [('#f47ec6','#a487f4','#39cddd'),
              ('#39cddd','#65d4a2','#f7d462'),
              ('#ffae59','#ff786b','#a487f4')]
    for x, y, s, liquid in [(140, 650, 3, colors[0]), (610, 430, 4, colors[1]),
                              (1100, 660, 3, colors[2])]:
        bottle(draw, x, y, s, liquid, cap=x == 610)
    image.resize((512, 512), Image.Resampling.LANCZOS).save(OUT / 'icon.png', optimize=True)


def feature():
    image = background((1024, 500))
    draw = ImageDraw.Draw(image)
    draw.text((65, 105), 'PRISMA', font=ImageFont.truetype(FONT, 76), fill='#f4f5ed')
    draw.text((65, 199), 'POUR', font=ImageFont.truetype(FONT, 101), fill=ACCENT)
    draw.text((68, 342), 'UM GOLE DE LÓGICA', font=ImageFont.truetype(FONT, 25), fill='#c8dad4')
    bottle(draw, 618, 165, 1, ['#ff786b', '#a487f4', '#f47ec6'])
    bottle(draw, 749, 96, 2, ['#39cddd', '#65d4a2', '#f7d462'], cap=True)
    image.convert('RGB').save(OUT / 'feature-graphic.png', optimize=True)


def install_platform_icons():
    source = Image.open(OUT / 'icon.png')
    android = ROOT / 'flutter_app/android/app/src/main/res'
    for density, size in [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96),
                          ('xxhdpi', 144), ('xxxhdpi', 192)]:
        dest = android / f'mipmap-{density}/ic_launcher.png'
        if dest.parent.is_dir():
            source.resize((size, size), Image.Resampling.LANCZOS).save(dest, optimize=True)
    web = ROOT / 'flutter_app/web'
    if web.is_dir():
        source.resize((32, 32), Image.Resampling.LANCZOS).save(web / 'favicon.png', optimize=True)
        for size in (192, 512):
            resized = source.resize((size, size), Image.Resampling.LANCZOS)
            resized.save(web / f'icons/Icon-{size}.png', optimize=True)
            resized.save(web / f'icons/Icon-maskable-{size}.png', optimize=True)


if __name__ == '__main__':
    icon()
    feature()
    install_platform_icons()
    print('Generated', OUT / 'icon.png', OUT / 'feature-graphic.png')
