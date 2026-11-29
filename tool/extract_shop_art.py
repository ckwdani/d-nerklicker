"""Extract reusable photographic layers from the user-supplied shop mockup.

Requires Pillow (tested with 12.1.1). Run from any directory with python3.
The source artwork remains the user's supplied artwork, not newly licensed art.
No baked names, balances, upgrade copy or level labels enter these assets.
"""

from pathlib import Path
import sys

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageOps


ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "example art" / "Babo’s Dönerpoint Game Interface.png"
OUTPUT = ROOT / "assets" / "images" / "shop"


def polygon_mask(size, points):
    scale = 4
    mask = Image.new("L", (size[0] * scale, size[1] * scale))
    ImageDraw.Draw(mask).polygon(
        [(round(x * scale), round(y * scale)) for x, y in points], fill=255
    )
    return mask.resize(size, Image.Resampling.LANCZOS)


def main():
    source = Image.open(SOURCE).convert("RGB")
    if source.size != (1448, 1086):
        raise ValueError("Expected the original 1448 x 1086 mockup")
    OUTPUT.mkdir(parents=True, exist_ok=True)

    def save(name, image):
        image.save(OUTPUT / f"{name}.png", optimize=True)

    # Only photographic kitchen and counter, never the surrounding UI panels.
    clean = source.copy()
    # Keep the real brushed/polished highlights, but render the spindle as its
    # own layer so the meat occludes it rather than a frontmost grey disc.
    save("skewer_shaft", source.crop((693, 257, 705, 324)))
    clean.paste(source.crop((710, 253, 729, 326)), (691, 253))
    # Reconstruct a rectangular backplate, not a cone-shaped patch that would
    # leave a ghost silhouette when the live spit is empty. Stainless grain and
    # the heater come entirely from the exposed neighbouring grill surfaces.
    strip = source.crop((858, 407, 925, 784)).resize(
        (94, 462), Image.Resampling.LANCZOS
    )
    strip = ImageEnhance.Brightness(strip).enhance(0.72)
    plate = Image.new("RGB", (304, 462))
    for index in range(4):
        plate.paste(strip if index % 2 == 0 else ImageOps.mirror(strip),
                    (index * strip.width, 0))
    erase_mask = Image.new("L", plate.size)
    ImageDraw.Draw(erase_mask).rectangle((2, 2, 301, 459), fill=255)
    erase_mask = erase_mask.filter(ImageFilter.GaussianBlur(1.5))
    clean.paste(plate, (548, 326), erase_mask)
    # Extend the exposed high-resolution heater mesh sideways. Mirrored repeats
    # preserve real wire detail and aligned row dividers without enlarging the
    # much smaller upgrade thumbnail into a blurry rectangular overlay.
    mesh = source.crop((831, 407, 845, 720)).resize(
        (14, 382), Image.Resampling.LANCZOS)
    heater = Image.new("RGB", (252, 382))
    for index in range(18):
        heater.paste(mesh if index % 2 == 0 else ImageOps.mirror(mesh),
                     (index * mesh.width, 0))
    clean.paste(heater, (588, 374))
    rail = source.crop((849, 401, 861, 729)).resize(
        (12, 406), Image.Resampling.LANCZOS)
    clean.paste(ImageOps.mirror(rail), (576, 362))
    clean.paste(rail, (840, 362))
    cap = source.crop((831, 718, 858, 733)).resize(
        (252, 12), Image.Resampling.LANCZOS)
    clean.paste(cap, (588, 756))
    clean.paste(ImageOps.flip(cap), (588, 362))
    save("scene", clean.crop((278, 210, 972, 951)))
    if "--scene-only" in sys.argv:
        return

    meat_box = (554, 332, 825, 781)
    meat = source.crop(meat_box).convert("RGBA")
    meat.putalpha(polygon_mask(meat.size, [
        (7, 56), (17, 39), (42, 25), (78, 16), (115, 12), (150, 5),
        (180, 13), (222, 25), (246, 39), (264, 61), (256, 100),
        (244, 147), (235, 195), (225, 246), (217, 295), (203, 348),
        (194, 397), (186, 440), (75, 440), (62, 403), (51, 360),
        (39, 307), (29, 252), (19, 199), (12, 140), (5, 91),
    ]))
    save("meat", meat)
    # Unwrap the cone's photographic interior into rectangular material UVs.
    # Sampling a taper avoids including any steel/heater pixels in this layer.
    grain = Image.new("RGB", (256, 384))
    for row in range(grain.height):
        fraction = row / (grain.height - 1)
        radius = 118 + (52 - 118) * fraction
        center = 689 - 2 * fraction
        y = 381 + row
        scanline = source.crop((round(center - radius), y,
                                round(center + radius), y + 1))
        grain.paste(scanline.resize((grain.width, 1), Image.Resampling.LANCZOS),
                    (0, row))
    seamless = Image.new("RGB", (grain.width * 2, grain.height))
    seamless.paste(grain, (0, 0))
    seamless.paste(ImageOps.mirror(grain), (grain.width, 0))
    save("meat_texture", seamless)

    save("menu", source.crop((6, 211, 260, 891)))
    save("upgrade_rotation", source.crop((1000, 359, 1090, 466)))
    save("upgrade_heater", source.crop((1002, 500, 1094, 610)))
    save("upgrade_knife", source.crop((1002, 645, 1096, 764)))
    save("metal", source.crop((272, 197, 1190, 245)))
    save("yellow", source.crop((15, 961, 310, 1006)))
    save("paper", source.crop((1012, 831, 1395, 845)))
    save("fascia", source.crop((5, 954, 308, 1086)))
    save("counter", source.crop((0, 892, 1448, 950)))

    chef = source.crop((302, 22, 447, 187)).convert("RGBA")
    # Silhouette follows the supplied cartoon; no rectangular yellow card.
    chef.putalpha(polygon_mask(chef.size, [
        (18, 15), (65, 0), (79, 13), (82, 39), (92, 38), (96, 26),
        (114, 26), (116, 40), (141, 42), (143, 52), (125, 58),
        (103, 61), (106, 80), (92, 101), (96, 132), (90, 151),
        (74, 163), (42, 164), (17, 151), (15, 135), (20, 115),
        (11, 107), (14, 94), (21, 87), (4, 84), (0, 73), (5, 62),
        (16, 59), (23, 44), (28, 36),
    ]))
    save("chef", chef)
    print(f"Extracted 13 photographic layers to {OUTPUT}")


if __name__ == "__main__":
    main()
