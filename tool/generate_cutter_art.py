"""Render original procedural electric doner cutter illustrations with Pillow 12.1.1.

Run `python3 tool/generate_cutter_art.py` from any directory. No downloads,
fonts, numpy, image-generation services, or source photographs are required.
The shop thumbnail reuses the project's existing paper texture when available.
This is an illustrated, physically shaded object, not an actual photograph.

Cursor: 512x512 RGBA, contact HOTSPOT=(48, 112) on the exposed upper-left
blade edge. At Flutter width/height 128 the local contact is (12, 28).
Keep this contact fixed if changing the geometry, or update the integration.
"""

import hashlib
import math
from pathlib import Path
import random

from PIL import Image, ImageDraw, ImageFilter, ImageOps


ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "assets" / "images" / "shop"
SIZE = 512
SCALE = 3
HOTSPOT = (48, 112)
SEED = 20261128
RESAMPLE = Image.Resampling.LANCZOS


def box(coords):
    return tuple(round(v * SCALE) for v in coords)


def points(coords):
    return [(round(x * SCALE), round(y * SCALE)) for x, y in coords]


def curve(start, segments):
    """Sample cubic contours, retaining subpixel geometry at render resolution."""
    result = [start]
    for a, b, end in segments:
        x, y = result[-1]
        for step in range(1, 25):
            t = step / 24
            u = 1 - t
            result.append((u**3*x + 3*u*u*t*a[0] + 3*u*t*t*b[0] + t**3*end[0],
                           u**3*y + 3*u*u*t*a[1] + 3*u*t*t*b[1] + t**3*end[1]))
    return result


def material(kind):
    rng = random.Random(SEED + {"steel": 1, "blade": 2, "rubber": 3}[kind])
    image = Image.new("RGB", (SIZE, SIZE))
    pixels = []
    row_grain = [rng.gauss(0, 2.1) for _ in range(SIZE)]
    for y in range(SIZE):
        for x in range(SIZE):
            noise = rng.gauss(0, 2.8)
            mottling = 3 * math.sin(x*.17 + math.sin(y*.095)*3)
            mottling += 2.6 * math.sin(y*.21 + x*.04)
            if kind == "blade":
                dx, dy = x-145, y-170
                radius = math.hypot(dx, dy)
                angle = math.atan2(dy, dx)
                light = 167 + 35*math.cos(angle*2+.6) + 20*math.sin(angle*5-.8)
                light += 14*math.sin(radius*2.8) + noise + mottling
                light += 20*math.exp(-((angle+2.1)/.32)**2)
                warm = 9 + 15 * max(0, math.sin(angle+.5))
                rgb = (light+warm, light+warm*.35, light-warm*.65)
            elif kind == "steel":
                band = y + .19*x
                light = 126 + 53*math.sin(band*.033) + 24*math.sin(band*.085)
                light += 28*math.exp(-((band-157)/9)**2)
                light += noise + row_grain[y] + mottling
                warm = 14*math.sin(band*.017)
                rgb = (light+warm+6, light+2, light-warm)
            else:
                light = 38 + 8*math.sin(x*.028) + noise*.7 + mottling*.45
                rgb = (light+3, light+2, light)
            pixels.append(tuple(max(0, min(255, round(v))) for v in rgb))
    image.putdata(pixels)
    return image.resize((SIZE*SCALE, SIZE*SCALE), Image.Resampling.BICUBIC)


def render():
    rng = random.Random(SEED)
    image = Image.new("RGBA", (SIZE*SCALE, SIZE*SCALE))
    draw = ImageDraw.Draw(image)
    steel, blade, rubber = (material(kind) for kind in ("steel", "blade", "rubber"))

    def line(vertices, color, width=1):
        draw.line(points(vertices), fill=color, width=max(1, round(width*SCALE)), joint="curve")

    def ellipse(bounds, fill, outline=None, width=1):
        draw.ellipse(box(bounds), fill=fill, outline=outline, width=round(width*SCALE))

    def surface(vertices, texture, outline=(31, 25, 22), width=5):
        mask = Image.new("L", image.size)
        ImageDraw.Draw(mask).polygon(points(vertices), fill=255)
        image.paste(texture, (0, 0), mask)
        line(vertices + [vertices[0]], outline, width)
        return mask

    def scuffs(mask, count, dark=False):
        layer = Image.new("RGBA", image.size)
        ld = ImageDraw.Draw(layer)
        for _ in range(count):
            x, y = rng.uniform(20, 470), rng.uniform(35, 475)
            length = rng.uniform(.7, 5)
            color = rng.choice([(244, 224, 187, 72), (39, 28, 19, 95),
                                (143, 76, 32, 95), (255, 247, 220, 95)])
            if dark:
                color = (179, 158, 119, rng.randrange(12, 47))
            ld.line(points([(x, y), (x+length, y-.4*length)]), fill=color,
                    width=rng.choice([1, 2, 3]))
        layer.putalpha(Image.composite(layer.getchannel("A"), Image.new("L", image.size), mask))
        image.alpha_composite(layer)

    def screw(x, y, radius=5):
        ellipse((x-radius-1, y-radius, x+radius+1, y+radius+2), (34, 29, 26))
        ellipse((x-radius, y-radius, x+radius, y+radius), (161, 146, 121), (230, 215, 183), .7)
        line([(x-radius*.56, y+radius*.35), (x+radius*.56, y-radius*.35)], (37, 34, 30), 1.5)
        line([(x-radius*.5, y+radius*.7), (x+radius*.58, y-radius*.1)], (209, 204, 184), .6)

    def patina(mask, count, blade_edge=False):
        layer = Image.new("RGBA", image.size)
        ld = ImageDraw.Draw(layer)
        for _ in range(count):
            if blade_edge:
                angle = rng.uniform(math.radians(105), math.radians(246))
                radius = rng.uniform(100, 110)
                x, y = 145+math.cos(angle)*radius, 170+math.sin(angle)*radius
            else:
                x, y = rng.uniform(170, 463), rng.uniform(77, 227)
            radius = rng.uniform(.2, 1.4)
            color = rng.choice([(117, 66, 30, 92), (161, 88, 35, 108),
                                (52, 43, 31, 105), (245, 226, 189, 110)])
            ld.ellipse(box((x-radius, y-radius*.55, x+radius, y+radius*.55)), fill=color)
        layer.putalpha(Image.composite(layer.getchannel("A"), Image.new("L", image.size), mask))
        image.alpha_composite(layer)

    # Cable exits the motor grip, never near the cutting contact.
    cable = curve((373, 454), [((381, 486), (431, 491), (446, 471)),
                                ((456, 457), (458, 449), (478, 453))])
    line(cable, (27, 23, 21), 12)
    line([(x-1, y-2) for x, y in cable], (82, 72, 60), 2)

    grip = curve((273, 200), [((290, 193), (328, 196), (345, 216)),
        ((353, 231), (351, 255), (362, 282)),
        ((377, 331), (403, 387), (413, 430)),
        ((419, 450), (393, 469), (362, 475)),
        ((343, 481), (325, 465), (320, 446)),
        ((308, 405), (299, 355), (281, 317)),
        ((267, 292), (244, 257), (251, 233)),
        ((254, 218), (265, 207), (273, 200))])
    grip_mask = surface(grip, rubber, width=7)
    line(curve((279, 224), [((288, 288), (331, 382), (343, 444)),
                           ((346, 458), (367, 460), (394, 446))]), (104, 94, 77), 3)
    line(curve((335, 246), [((338, 295), (380, 387), (398, 432))]), (17, 17, 16), 5)
    # Raised rubber ribs follow the inclined handle rather than floating stripes.
    for i in range(12):
        y = 302+i*11
        x = 293+(y-302)*.31
        line([(x, y), (x+49, y-16), (x+56, y-14)], (17, 18, 17), 4)
        line([(x+1, y+2), (x+49, y-14)], (72, 69, 59), 1.2)
    scuffs(grip_mask, 1800, True)
    # Cast aluminum spine reinforces the pistol grip to the motor chassis.
    spine = curve((246, 194), [((267, 181), (292, 193), (305, 213)),
        ((307, 236), (301, 257), (310, 282)),
        ((313, 294), (309, 301), (301, 300)),
        ((282, 290), (260, 257), (250, 230)),
        ((247, 218), (242, 204), (246, 194))])
    spine_mask = surface(spine, steel, width=4)
    scuffs(spine_mask, 900)
    line([(252, 205), (268, 234), (281, 268), (300, 291)], (236, 218, 182), 2)

    motor = curve((184, 91), [((224, 65), (276, 65), (322, 77)),
        ((358, 81), (399, 83), (423, 99)),
        ((444, 111), (464, 134), (467, 157)),
        ((472, 184), (452, 207), (426, 219)),
        ((389, 236), (334, 231), (293, 218)),
        ((256, 212), (221, 226), (191, 208)),
        ((165, 189), (158, 118), (184, 91))])
    motor_mask = surface(motor, steel, width=7)
    scuffs(motor_mask, 5000)
    patina(motor_mask, 1800)
    line(curve((199, 93), [((264, 62), (356, 94), (407, 98)),
                         ((427, 104), (445, 124), (449, 139))]), (246, 229, 194), 3)
    line(curve((273, 205), [((333, 209), (399, 240), (447, 196))]), (69, 49, 30), 6)
    line(curve((276, 202), [((337, 207), (396, 232), (445, 193))]), (205, 157, 99), 2)
    # Rear cap and deep slotted ventilation establish a real powered motor.
    line(curve((414, 102), [((401, 134), (414, 182), (434, 207))]), (39, 34, 29), 4)
    line(curve((419, 106), [((407, 136), (419, 183), (438, 202))]), (220, 207, 178), 1.5)
    for i in range(6):
        x = 336 + i*11
        y = 107 + i*.7
        vent = curve((x, y), [((x-4, y+8), (x-2, y+19), (x+2, y+25))])
        line(vent, (231, 211, 173), 5)
        line([(vx, vy-1) for vx, vy in vent], (33, 31, 28), 3.4)
    label = [(325, 150), (399, 161), (402, 186), (329, 176)]
    surface(label, Image.new("RGB", image.size, (34, 31, 28)), width=1.5)
    draw.polygon(points([(330, 154), (342, 156), (345, 175), (333, 173)]), fill=(151, 35, 24))
    # Small etched label strokes, deliberately no unlicensed brand or fake text.
    for i, length in enumerate((43, 34, 40)):
        line([(349, 158+i*5), (349+length, 164+i*5)], (184-i*18, 178-i*20, 157-i*20), 1.1)
    screw(310, 103, 4)
    screw(441, 162, 4)
    screw(396, 205, 4)

    # The circular cutter has a dark thickness bevel and polished exposed edge.
    ellipse((32, 57, 266, 291), (32, 26, 21), (21, 19, 17), 3)
    ellipse((31, 56, 259, 284), (152, 100, 55))
    ellipse((32, 57, 258, 283), (246, 225, 183))
    blade_mask = Image.new("L", image.size)
    ImageDraw.Draw(blade_mask).ellipse(box((36, 61, 254, 279)), fill=255)
    image.paste(blade, (0, 0), blade_mask)
    # Lathe grooves and local scratches are circular, not flat linear noise.
    for radius in (102, 100, 96, 91, 84, 72, 57, 39):
        draw.arc(box((145-radius, 170-radius, 145+radius, 170+radius)),
                 105, 327, fill=(197, 193, 175), width=SCALE//2+1)
        draw.arc(box((146-radius, 171-radius, 146+radius, 171+radius)),
                 115, 320, fill=(140, 135, 120), width=1)
    scuffs(blade_mask, 1500)
    patina(blade_mask, 1000, blade_edge=True)
    draw.arc(box((33, 58, 257, 282)), 151, 250, fill=(255, 248, 222), width=2*SCALE)
    draw.arc(box((35, 60, 255, 280)), 91, 152, fill=(153, 95, 47), width=SCALE)
    draw.arc(box((38, 63, 252, 277)), 159, 242, fill=(255, 249, 233), width=SCALE)

    # Partial safety guard wraps the top and right; left cutting edge stays bare.
    guard = Image.new("L", image.size)
    gd = ImageDraw.Draw(guard)
    gd.arc(box((21, 46, 269, 294)), 226, 450, fill=255, width=17*SCALE)
    image.paste(steel, (0, 0), guard)
    draw.arc(box((21, 46, 269, 294)), 226, 450, fill=(38, 29, 23), width=4*SCALE)
    draw.arc(box((26, 51, 264, 289)), 227, 450, fill=(236, 219, 188), width=2*SCALE)
    draw.arc(box((35, 60, 255, 280)), 229, 448, fill=(68, 52, 37), width=3*SCALE)
    scuffs(guard, 1600)
    # Substantial gearbox/axle in front of the blade joins it to the motor.
    gearbox = curve((180, 102), [((205, 99), (245, 128), (260, 150)),
        ((275, 175), (260, 201), (233, 210)),
        ((215, 213), (194, 198), (174, 190)),
        ((160, 182), (155, 165), (159, 147)),
        ((162, 128), (164, 111), (180, 102))])
    gear_mask = surface(gearbox, steel, width=4.5)
    scuffs(gear_mask, 1000)
    line(curve((184, 108), [((206, 110), (235, 131), (248, 150))]), (250, 237, 210), 2.5)
    ellipse((157, 145, 199, 187), (53, 44, 33), (218, 192, 147), 2)
    ellipse((162, 148, 196, 181), (183, 181, 165), (242, 235, 204), 1.5)
    ellipse((170, 155, 189, 174), (92, 90, 79), (35, 33, 28), 2)
    screw(179, 164, 7)
    screw(232, 175, 4)
    # Thickness adjustment shoe and threaded knob sit outside the blade plane.
    line([(219, 240), (234, 264), (206, 293)], (35, 28, 23), 13)
    line([(219, 238), (232, 262), (204, 291)], (211, 196, 166), 7)
    line([(220, 238), (232, 260), (204, 288)], (250, 235, 204), 1.7)
    ellipse((231, 229, 265, 257), (32, 28, 24), (167, 144, 104), 1)
    for i in range(7):
        line([(235+i*4, 235), (235+i*4, 250)], (86, 77, 61), 1)
    ellipse((238, 230, 259, 241), (160, 146, 121), (227, 211, 178), 1)

    # A recessed red thumb switch and protected trigger on the grip shoulder.
    switch = [(308, 224), (332, 229), (339, 252), (319, 249)]
    surface(switch, Image.new("RGB", image.size, (28, 24, 22)), width=3)
    draw.polygon(points([(313, 228), (328, 231), (333, 244), (320, 242)]), fill=(155, 37, 25))
    line([(315, 229), (327, 232), (330, 239)], (235, 105, 67), 1.3)
    trigger = curve((267, 260), [((253, 268), (258, 285), (277, 300)),
                                  ((283, 290), (278, 273), (267, 260))])
    surface(trigger, Image.new("RGB", image.size, (133, 37, 25)), width=3)
    line([(266, 269), (269, 281), (276, 290)], (224, 96, 55), 1.5)
    screw(348, 449, 4)
    # Strain relief rings at the cable attachment.
    for i in range(4):
        line([(363+i*2, 465+i*3), (378+i*2, 461+i*3)], (23, 22, 20), 3)

    return image.resize((SIZE, SIZE), RESAMPLE)


def thumbnail(sprite):
    rng = random.Random(SEED)
    background = Image.new("RGB", (240, 240))
    data = []
    for y in range(240):
        for x in range(240):
            shade = 1 - .16*((x-112)**2 + (y-105)**2)/30000
            grain = rng.gauss(0, 2.2) + math.sin(y*.09)*1.6
            data.append(tuple(round(c*shade+grain) for c in (210, 195, 166)))
    background.putdata(data)
    paper_path = OUTPUT / "paper.png"
    if paper_path.exists():
        with Image.open(paper_path) as paper:
            texture = ImageOps.colorize(ImageOps.grayscale(paper).resize((240, 240)),
                                       (102, 80, 52), (237, 224, 196))
            background = Image.blend(background, texture, .16)
    background = background.convert("RGBA")
    cutter = sprite.resize((230, 230), RESAMPLE)
    shadow = Image.new("RGBA", background.size)
    shadow.paste((41, 28, 16, 130), (7, 12), cutter.getchannel("A"))
    background.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(5)))
    background.alpha_composite(cutter, (3, 0))
    return background.convert("RGB")


def main():
    if not OUTPUT.is_dir():
        raise FileNotFoundError(f"Expected existing asset directory: {OUTPUT}")
    sprite = render()
    assert sprite.size == (512, 512) and sprite.mode == "RGBA"
    assert sprite.getpixel(HOTSPOT)[3] >= 240, "Hotspot must hit exposed blade"
    assert sprite.getpixel((0, 0))[3] == 0
    for name, image in (("electric_cutter.png", sprite),
                        ("upgrade_cutter.png", thumbnail(sprite))):
        path = OUTPUT / name
        image.save(path, optimize=True)
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        print(f"{path.relative_to(ROOT)}: {image.size}, {image.mode}, sha256={digest}")
    print(f"blade hotspot={HOTSPOT}; at128x128=(12, 28); alpha bounds={sprite.getbbox()}")


if __name__ == "__main__":
    main()
