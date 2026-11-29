"""Extract adjoining counter trays and upgrade portraits from supplied art.

Requires Pillow. Run python3 tool/prepare_ingredient_art.py from any directory.
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter


ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "assets/images/shop"
NAMES = ("lettuce", "tomatoes", "cucumbers", "garlic", "hot", "herbs")


def main():
    source = Image.open(ROOT / "example art/Stainless Ingredient Tray Collection.png").convert("RGB")
    assert source.size == (1536, 1024)
    outlines = {
        "tomatoes": [(184, 65), (487, 65), (508, 78), (462, 438),
                     (419, 491), (397, 505), (90, 505), (65, 495),
                     (17, 445), (15, 429), (166, 82)],
        "lettuce": [(680, 66), (988, 66), (1007, 81), (959, 439),
                    (919, 490), (899, 503), (587, 503), (562, 492),
                    (515, 445), (513, 430), (663, 83)],
        "cucumbers": [(1184, 66), (1494, 66), (1512, 78), (1458, 439),
                      (1420, 488), (1398, 501), (1087, 501), (1064, 490),
                      (1016, 444), (1014, 429), (1166, 83)],
        "garlic": [(681, 544), (929, 544), (950, 522), (961, 519),
                   (971, 526), (969, 538), (965, 550), (987, 549),
                   (1000, 560), (958, 920), (916, 972), (894, 987),
                   (589, 987), (562, 979), (521, 930), (518, 913),
                   (665, 559)],
        "hot": [(1184, 542), (1447, 542), (1469, 519), (1483, 514),
                (1491, 522), (1487, 538), (1482, 550), (1495, 555),
                (1500, 567), (1463, 924), (1422, 975), (1400, 988),
                (1091, 988), (1067, 979), (1028, 930), (1025, 914),
                (1167, 557)],
    }
    # Separate surface and front-face warps keep the original photographic
    # perspective while making adjacent pan rims meet in a continuous counter.
    counter_edges = {
        "tomatoes": ((175, 76), (24, 438), (457, 438), (498, 76),
                     (90, 495), (398, 495)),
        "lettuce": ((674, 77), (522, 438), (951, 438), (998, 77),
                    (589, 494), (899, 494)),
        "cucumbers": ((1177, 77), (1022, 438), (1451, 438), (1502, 77),
                      (1088, 492), (1399, 492)),
        "garlic": ((676, 555), (527, 922), (950, 922), (990, 555),
                   (590, 978), (894, 978)),
        "hot": ((1178, 553), (1034, 922), (1456, 922), (1490, 553),
                (1092, 979), (1400, 979)),
    }
    for name in NAMES:
        outline = outlines["garlic" if name == "herbs" else name]
        mask = Image.new("L", (source.width * 3, source.height * 3))
        ImageDraw.Draw(mask).polygon([(x * 3, y * 3) for x, y in outline], fill=255)
        mask = mask.resize(source.size, Image.Resampling.LANCZOS)
        tray = source.convert("RGBA")
        if name == "herbs":
            # The supplied white sauce already contains herbs. A restrained
            # olive cast distinguishes the herb variant without drawn toppings.
            tint = Image.new("RGB", source.size, (155, 174, 106))
            sauce_mask = Image.new("L", source.size)
            ImageDraw.Draw(sauce_mask).polygon(
                [(665, 657), (906, 657), (915, 700), (892, 878),
                 (607, 894), (594, 865)], fill=42)
            sauce_mask = sauce_mask.filter(ImageFilter.GaussianBlur(14))
            tray = Image.composite(tint.convert("RGBA"), tray, sauce_mask)
        a, b, c, d, e, f = counter_edges["garlic" if name == "herbs" else name]
        counter = Image.new("RGB", (360, 345))
        for quad, height, y in (([a, b, c, d], 300, 0), ([b, e, f, c], 45, 300)):
            counter.paste(tray.convert("RGB").transform(
                (360, height), Image.Transform.QUAD,
                [value for point in quad for value in point],
                Image.Resampling.BICUBIC), (0, y))
        counter.save(OUTPUT / f"ingredient_{name}.png", optimize=True)
        tray.putalpha(mask)
        tray = tray.crop(mask.getbbox())

        # Portraits retain the same actual ingredient and steel rim as the tray.
        portrait = Image.new("RGB", (240, 280), (190, 177, 154))
        thumb = tray.copy()
        thumb.thumbnail((226, 252), Image.Resampling.LANCZOS)
        shadow = Image.new("RGBA", portrait.size)
        shadow.paste((35, 26, 18, 140),
                     ((240 - thumb.width) // 2 + 3, (280 - thumb.height) // 2 + 6),
                     thumb.getchannel("A"))
        portrait = portrait.convert("RGBA")
        portrait.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(5)))
        portrait.alpha_composite(thumb, ((240 - thumb.width) // 2, (280 - thumb.height) // 2))
        ImageEnhance.Color(portrait.convert("RGB")).enhance(.95).save(
            OUTPUT / f"upgrade_ingredient_{name}.png", optimize=True)
        print(f"ingredient_{name}: {tray.size}")


if __name__ == "__main__":
    main()
