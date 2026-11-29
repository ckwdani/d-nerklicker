"""Split example art/gerat.png into independently animated photographic layers.

Run with Pillow: python3 tool/prepare_robot_art.py. Coordinates refer to the
1536x1024 source; the blade axle is (1042, 603), rail centre is x=452.
"""

import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw


ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "assets/images/shop"


def main():
    source = Image.open(ROOT / "example art/gerat.png").convert("RGB")
    assert source.size == (1536, 1024)
    # The white studio backdrop is brighter than the steel highlights. A soft
    # matte retains antialiased edges without a white fringe on the dark grill.
    alpha = Image.new("L", source.size)
    alpha.putdata([max(0, min(255, (250 - min(rgb)) * 32))
                   for rgb in source.getdata()])
    photo = source.convert("RGBA")
    photo.putalpha(alpha)
    rail = photo.crop((316, 19, 527, 991))
    # Rebuild the fixed extrusion hidden by the carriage and its cable.
    rail.paste(photo.crop((410, 140, 495, 438)), (94, 413))
    ImageDraw.Draw(rail).rectangle((179, 100, 210, 890), fill=(0, 0, 0, 0))
    rail.save(OUTPUT / "robot_rail.png", optimize=True)

    mask = Image.new("L", source.size)
    draw = ImageDraw.Draw(mask)
    # Carriage, motor, cable loop, extrusion, and the stationary safety guard.
    draw.polygon([(408, 435), (494, 432), (527, 470), (548, 526),
                  (576, 552), (636, 552), (680, 528), (704, 431),
                  (750, 379), (804, 363), (850, 371), (881, 402),
                  (911, 400), (947, 399), (951, 384), (1022, 372),
                  (1100, 394), (1170, 446), (1218, 510), (1242, 575),
                  (1170, 577), (1152, 522), (1117, 481), (1067, 456),
                  (1019, 451), (971, 465), (969, 681), (868, 683),
                  (864, 653), (527, 653), (527, 694), (491, 720),
                  (412, 708)], fill=255)
    arm = photo.copy()
    arm.putalpha(ImageChops.multiply(alpha, mask))
    arm.crop((408, 363, 1242, 723)).save(OUTPUT / "robot_arm.png", optimize=True)

    # Recover the occluded part of the disc from its visible lower-right sector.
    # Radial sampling preserves the source's real concentric machining marks;
    # no motor/guard pixels can leak into the rotating disc.
    blade = Image.new("RGBA", (326, 326))
    pixels = source.load()
    result = blade.load()
    for y in range(326):
        for x in range(326):
            dx, dy = x - 163, y - 163
            radius = math.hypot(dx, dy)
            if radius > 162:
                continue
            angle = math.atan2(dy, dx)
            sample_angle = .7 + .45 * math.sin(angle * 2 + .5)
            sample_radius = min(radius, 159)
            sx = round(1042 + sample_radius * math.cos(sample_angle))
            sy = round(603 + sample_radius * math.sin(sample_angle))
            rgb = pixels[sx, sy]
            coverage = round(255 * min(1, 162 - radius))
            result[x, y] = (*rgb, coverage)
    # Keep the original axle and its photographic specular detail.
    hub = photo.crop((1007, 568, 1077, 638))
    hub_mask = Image.new("L", hub.size)
    ImageDraw.Draw(hub_mask).ellipse((1, 1, 69, 69), fill=255)
    blade.paste(hub, (128, 128), hub_mask)
    blade.save(OUTPUT / "robot_blade.png", optimize=True)
    for name in ("robot_rail", "robot_arm", "robot_blade"):
        with Image.open(OUTPUT / f"{name}.png") as image:
            print(f"{name}: {image.size}, alpha bounds={image.getbbox()}")


if __name__ == "__main__":
    main()
