# Draws Target Arrow's arrow textures (white with a dark outline, pointing down, 128x128 TGA).
# Usage: python3 tools/make_arrows.py TargetArrow/Arrows   (also writes a red preview sheet to /tmp)
import sys, os, math
from PIL import Image, ImageDraw, ImageFilter
out = sys.argv[1]
S = 512          # draw size, scaled down to 128
OUT = 128
STROKE = 37      # outline thickness at 512 (odd for MaxFilter)

def shapes():
    d = {}
    # block arrow: shaft + head, tip at the bottom
    d["arrow"] = [[(196,40),(316,40),(316,250),(420,250),(256,470),(92,250),(196,250)]]
    # thin arrow: long narrow shaft, small head
    d["thin"] = [[(232,30),(280,30),(280,300),(360,300),(256,476),(152,300),(232,300)]]
    # solid triangle
    d["triangle"] = [[(70,110),(442,110),(256,450)]]
    # chevron (a V)
    d["chevron"] = [[(70,150),(150,150),(256,300),(362,150),(442,150),(256,420)]]
    # double chevron
    d["double"] = [[(90,y),(165,y),(256,y+115),(347,y),(422,y),(256,y+195)] for y in (45, 262)]
    # diamond
    d["diamond"] = [[(256,40),(420,256),(256,472),(92,256)]]
    return d

def pin(draw, fill):
    # map pin: a circle with a point underneath
    r = 140; cx, cy = 256, 190
    draw.ellipse((cx-r, cy-r, cx+r, cy+r), fill=fill)
    draw.polygon([(cx-118, cy+76), (cx+118, cy+76), (cx, 478)], fill=fill)

def render(name, polys):
    shape = Image.new("L", (S, S), 0)
    dr = ImageDraw.Draw(shape)
    if name == "pin":
        pin(dr, 255)
    else:
        for p in polys: dr.polygon(p, fill=255)
    if name == "pin":
        # a hole in the pin's head, like a map marker
        dr.ellipse((256-55, 190-55, 256+55, 190+55), fill=0)
    outline = shape.filter(ImageFilter.MaxFilter(STROKE))
    # outline drawn black, the shape white (tinted by the addon's colour)
    rgb = Image.new("L", (S, S), 0)
    rgb.paste(255, mask=shape)
    img = Image.merge("RGBA", (rgb, rgb, rgb, outline))
    img = img.resize((OUT, OUT), Image.LANCZOS)
    img.save(os.path.join(out, name + ".tga"))
    # a preview on grey, tinted red, for checking
    prev = Image.new("RGBA", (OUT, OUT), (90, 90, 90, 255))
    r, g, b, a = img.split()
    tint = Image.merge("RGBA", (r, g.point(lambda v: v * 0.15), b.point(lambda v: v * 0.15), a))
    prev.alpha_composite(tint)
    return prev

d = shapes(); d["pin"] = None
order = ["arrow", "thin", "triangle", "chevron", "double", "diamond", "pin"]
sheet = Image.new("RGBA", (OUT * len(order), OUT), (90, 90, 90, 255))
for i, n in enumerate(order):
    sheet.paste(render(n, d[n]), (i * OUT, 0))
sheet.save(os.path.join(os.environ.get("TMPDIR", "/tmp"), "arrows_preview.png"))
