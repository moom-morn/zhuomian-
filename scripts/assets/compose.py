from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageOps, ImageEnhance

base = Path(".local/portrait-edit")
im = Image.open(base / "outfit.jpg").convert("RGB")
body = im.crop((270, 370, 620, 1565))
orig = body.copy()


def layer(src, points, blur=1):
    m = Image.new("L", body.size)
    ImageDraw.Draw(m).polygon(points, 255)
    body.paste(src, (0, 0), m.filter(ImageFilter.GaussianBlur(blur)))


def patch(rect, dest, size, poly, blur=1, mirror=False):
    a = orig.crop(rect).resize(size)
    a = ImageOps.mirror(a) if mirror else a
    b = body.copy()
    b.paste(a, dest)
    layer(b, poly, blur)


# white fabric from the sleeve
patch(
    (49, 249, 76, 293),
    (93, 143),
    (132, 268),
    [
        (114, 172),
        (151, 145),
        (201, 151),
        (219, 186),
        (203, 315),
        (164, 402),
        (108, 403),
        (111, 346),
        (90, 279),
    ],
    4,
)
patch(
    (282, 222, 293, 236),
    (116, 103),
    (91, 139),
    [
        (138, 127),
        (190, 123),
        (192, 164),
        (204, 180),
        (162, 237),
        (120, 186),
        (136, 166),
    ],
    3,
)
neck = Image.new("RGB", (120, 120))
nd = ImageDraw.Draw(neck)
for row in range(120):
    t = min(1, max(0, (row - 23) / 44))
    nd.line(
        (0, row, 120, row), (int(159 + 85 * t), int(103 + 95 * t), int(77 + 95 * t))
    )
b = body.copy()
b.paste(neck, (100, 130))
layer(b, [(127, 143), (195, 140), (202, 181), (161, 237), (120, 181)], 3)
d = ImageDraw.Draw(body, "RGBA")
d.line([(160, 224), (155, 399)], (94, 91, 97, 90), 2)
d.line([(164, 225), (159, 398)], (255, 255, 255, 145), 2)
for y in range(245, 399, 36):
    x = 164 - y // 36
    d.ellipse((x - 3, y - 2, x + 3, y + 4), (82, 74, 78, 105))
    d.ellipse((x - 3, y - 3, x + 2, y + 2), (247, 244, 238, 245))
for poly in [
    [(129, 157), (161, 233), (127, 210), (112, 179)],
    [(192, 160), (162, 233), (201, 210), (214, 178)],
]:
    d.polygon(poly, (222, 220, 222, 235))
    d.line(poly, (100, 94, 92, 105), 1)
patch(
    (107, 130, 168, 401),
    (64, 89),
    (72, 322),
    [
        (89, 102),
        (127, 107),
        (122, 175),
        (132, 259),
        (110, 354),
        (72, 387),
        (93, 331),
        (83, 246),
        (94, 175),
    ],
    2,
)
patch(
    (103, 110, 170, 398),
    (183, 95),
    (55, 283),
    [
        (197, 103),
        (222, 96),
        (230, 158),
        (211, 234),
        (202, 290),
        (186, 347),
        (191, 267),
        (182, 215),
    ],
    2,
    True,
)
# forehead and jaw fitted to the hairline
face = (
    Image.open(base / "face.jpg")
    .convert("RGB")
    .rotate(-16, center=(193, 161), resample=Image.Resampling.BICUBIC)
)
left = face.crop((104, 63, 196, 286)).resize((49, 127))
right = ImageOps.mirror(left)
f = Image.new("RGB", (98, 127))
f.paste(left)
f.paste(right, (49, 0))
other = face.crop((196, 63, 251, 286)).resize((46, 127))
m = Image.new("L", other.size)
ImageDraw.Draw(m).polygon(
    [(0, 9), (42, 39), (42, 62), (19, 79), (22, 113), (0, 124)], 208
)
f.paste(other, (49, 0), m.filter(ImageFilter.GaussianBlur(4)))
eyeMask = Image.new("L", (44, 40))
ImageDraw.Draw(eyeMask).ellipse((1, 1, 42, 38), 255)
f.paste(
    right.crop((0, 32, 44, 72)), (49, 32), eyeMask.filter(ImageFilter.GaussianBlur(2))
)
f = ImageEnhance.Contrast(f).enhance(1.14)
b = body.copy()
b.paste(f, (113, 37))
layer(
    b,
    [
        (115, 92),
        (125, 76),
        (146, 56),
        (167, 36),
        (190, 54),
        (205, 80),
        (207, 108),
        (200, 136),
        (179, 156),
        (166, 164),
        (154, 164),
        (135, 151),
        (118, 132),
    ],
    1.6,
)
# shorts front
D = ImageDraw.Draw(body, "RGBA")
D.line([(163, 413), (164, 480), (179, 525), (182, 607)], (72, 64, 60, 58), 2)
D.line([(105, 421), (176, 418)], (93, 87, 79, 110), 2)
D.ellipse((157, 403, 166, 412), (197, 163, 113, 220))
D.line([(112, 435), (81, 479)], (80, 70, 67, 135), 2)
# round shoe fronts
for x, y in [(159, 1120), (199, 1134)]:
    D.rounded_rectangle(
        (x - 16, y - 21, x + 16, y + 32), radius=15, fill=(222, 173, 134, 255)
    )
    D.ellipse((x - 20, y + 2, x + 20, y + 68), fill=(19, 16, 18, 255))
    D.ellipse((x - 13, y - 12, x + 13, y + 22), fill=(222, 173, 134, 255))
    D.ellipse((x + 5, y + 23, x + 12, y + 42), fill=(255, 245, 235, 54))
body = body.filter(ImageFilter.GaussianBlur(0.55))
im.paste(body, (270, 370))
im.save("front-composite.jpg", quality=96)
body.crop((0, 0, 350, 650)).save(base / "check.png")
mask = Image.new("L", body.size)
draw = ImageDraw.Draw(mask)
draw.polygon(
    [
        (59, 207),
        (72, 191),
        (89, 147),
        (110, 62),
        (124, 30),
        (140, 17),
        (161, 10),
        (181, 10),
        (199, 19),
        (215, 40),
        (225, 77),
        (235, 130),
        (243, 178),
        (253, 177),
        (270, 201),
        (278, 205),
        (318, 241),
        (323, 239),
        (342, 263),
        (339, 296),
        (331, 311),
        (338, 327),
        (330, 363),
        (307, 386),
        (310, 441),
        (271, 445),
        (292, 511),
        (295, 566),
        (286, 589),
        (256, 769),
        (248, 902),
        (224, 1062),
        (222, 1103),
        (240, 1194),
        (143, 1194),
        (139, 1137),
        (146, 1097),
        (132, 937),
        (125, 827),
        (92, 627),
        (84, 596),
        (72, 588),
        (56, 620),
        (78, 633),
        (67, 654),
        (43, 638),
        (36, 592),
        (22, 503),
        (10, 474),
        (6, 437),
        (24, 376),
        (42, 318),
        (45, 256),
        (43, 238),
    ],
    255,
)
draw.polygon([(178, 913), (185, 1095), (192, 1104)], 0)
mask = mask.filter(ImageFilter.GaussianBlur(1))
body.putalpha(mask)
cut = Image.new("RGBA", (374, 1219))
cut.paste(body, (12, 12))
cut.save("front-transparent.png")
cut.thumbnail((240, 580))
cut.save(base / "small.png")
