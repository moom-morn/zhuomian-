from PIL import Image, ImageDraw, ImageFilter, ImageEnhance
from math import sin, cos, pi
from pathlib import Path

base = Path(".local/walk")
img = Image.open(base / "body.png").convert("RGBA")


def cut(points):
    layer = img.copy()
    mask = Image.new("L", img.size)
    ImageDraw.Draw(mask).polygon(points, 255)
    layer.putalpha(mask.filter(ImageFilter.GaussianBlur(0.85)))
    return layer


body = cut(
    [
        (32, 326),
        (22, 315),
        (16, 289),
        (16, 277),
        (22, 262),
        (28, 257),
        (40, 224),
        (47, 200),
        (52, 180),
        (59, 168),
        (75, 160),
        (83, 159),
        (93, 143),
        (97, 129),
        (93, 104),
        (96, 79),
        (105, 46),
        (116, 26),
        (130, 15),
        (145, 11),
        (165, 11),
        (181, 19),
        (196, 36),
        (206, 57),
        (217, 88),
        (220, 119),
        (226, 134),
        (237, 150),
        (236, 166),
        (253, 174),
        (261, 185),
        (265, 208),
        (265, 266),
        (273, 288),
        (282, 329),
        (290, 378),
        (289, 412),
        (286, 441),
        (293, 487),
        (288, 489),
        (284, 510),
        (271, 520),
        (263, 524),
        (256, 522),
        (257, 516),
        (215, 531),
        (181, 535),
        (136, 534),
        (84, 526),
        (52, 520),
        (25, 509),
        (42, 443),
        (54, 403),
        (65, 385),
        (57, 387),
        (26, 379),
        (22, 374),
        (27, 355),
        (24, 354),
        (33, 331),
    ]
)
alpha = body.getchannel("A")
ImageDraw.Draw(alpha).polygon(
    [
        (214, 335),
        (220, 337),
        (222, 355),
        (239, 410),
        (253, 447),
        (261, 489),
        (265, 506),
        (257, 511),
        (240, 428),
        (228, 390),
        (214, 349),
    ],
    0,
)
body.putalpha(alpha)
left = cut(
    [
        (60, 495),
        (140, 495),
        (140, 539),
        (142, 584),
        (146, 602),
        (149, 640),
        (148, 662),
        (144, 688),
        (150, 744),
        (148, 797),
        (150, 837),
        (159, 866),
        (165, 891),
        (166, 932),
        (169, 970),
        (165, 981),
        (151, 993),
        (145, 994),
        (130, 986),
        (123, 978),
        (124, 953),
        (128, 902),
        (130, 895),
        (125, 881),
        (125, 864),
        (121, 844),
        (107, 792),
        (96, 733),
        (93, 707),
        (93, 647),
        (85, 596),
        (70, 545),
    ]
)
right = cut(
    [
        (147, 502),
        (226, 502),
        (226, 529),
        (214, 570),
        (205, 610),
        (202, 651),
        (208, 673),
        (209, 692),
        (203, 731),
        (193, 772),
        (195, 798),
        (196, 854),
        (190, 869),
        (174, 897),
        (168, 897),
        (163, 876),
        (158, 860),
        (160, 835),
        (161, 794),
        (168, 776),
        (164, 740),
        (156, 695),
        (156, 676),
        (150, 651),
        (147, 624),
        (149, 583),
    ]
)


# Piecewise inverse mapping keeps the torso rigid and articulates each knee and ankle separately.
def warp(image, rows):
    mesh = []
    for (y1, a, x1, k1), (y2, b, x2, k2) in zip(rows, rows[1:]):
        mesh.append(
            (
                (0, round(y1), 400, round(y2)),
                (x1, a, x2, b, x2 + 400 * k2, b, x1 + 400 * k1, a),
            )
        )
    return image.transform(
        (400, 1060), Image.Transform.MESH, mesh, Image.Resampling.BICUBIC
    )


def frame(t):
    out = Image.new("RGBA", (400, 1060))
    hip = 7 * sin(t)
    up = 5 * cos(2 * t)
    ox = 45 + hip
    for side in sorted([-1, 1], key=lambda s: -s * cos(t)):
        front = -side * cos(t)
        swing = max(0, side * sin(t))
        lift = swing * swing
        knee = 668 + 9 * front - 26 * lift + up
        ankle = 875 + 43 * front - 37 * lift
        foot = 968 + 43 * front - 31 * lift
        leg = left if side == -1 else right
        rows = []

        def joint(y, old, center, target, scale):
            rows.append((y, old, center - target / scale, 1 / scale))

        joint(
            510 + up,
            495 if side == -1 else 502,
            99 if side == -1 else 186,
            ox + 144 + side * 43,
            1,
        )
        joint(
            knee,
            647 if side == -1 else 653,
            121 if side == -1 else 176,
            193 + hip * 0.55 + side * (29 - 4 * front),
            1 + front * 0.048,
        )
        joint(
            ankle,
            890 if side == -1 else 780,
            143 if side == -1 else 180,
            194 + side * (24 - 5 * front) - hip * 0.36,
            1 + front * 0.085,
        )
        joint(
            foot,
            998 if side == -1 else 900,
            146 if side == -1 else 171,
            194 + side * (26 - 5 * front) - hip * 0.36,
            1 + front * 0.085,
        )
        part = warp(leg, rows)
        out.alpha_composite(ImageEnhance.Brightness(part).enhance(0.96 + 0.04 * front))
    torso = warp(
        body,
        [
            (16 + up, 0, -45 - hip * 0.47, 1),
            (182 + up, 166, -45 - hip * 0.47, 1),
            (347 + up, 331, -ox, 1),
            (557 + up, 541, -ox - 4 * cos(t), 1),
        ],
    )
    # Pivot the free sleeve from the shoulder and swing the bag in counterphase.
    grid = []
    for y in range(0, 1060, 20):
        for x in range(0, 400, 20):
            quad = []
            for u, v in [(x, y), (x, y + 20), (x + 20, y + 20), (x + 20, y)]:
                weight = min(1, max(0, (v - 200) / 320))
                arm = min(1, max(0, (u - 252) / 37)) * weight
                bag = min(1, max(0, (123 - u) / 46)) * weight
                skirt = max(0, (v - 375) / 175) * min(1, max(0, (275 - u) / 35))
                quad.extend(
                    (
                        u - (arm * 9 - bag * 8) * cos(t) - skirt * 4 * sin(t),
                        v
                        + arm * 8 * cos(t)
                        - bag * 4 * cos(t)
                        + skirt * (u - 195) * 0.046 * sin(t),
                    )
                )
            grid.append(((x, y, x + 20, y + 20), quad))
    torso = torso.transform(
        torso.size, Image.Transform.MESH, grid, Image.Resampling.BICUBIC
    )
    out.alpha_composite(torso)
    return out.crop((29, 6, 371, 1032))


frames = [frame(i * 2 * pi / 32) for i in range(32)]


def save(seq, path):
    seq[0].save(
        path,
        save_all=True,
        append_images=seq[1:],
        duration=40,
        loop=0,
        quality=90,
        method=4,
    )


save(frames, "walk.webp")
small = [f.resize((144, 432), Image.Resampling.LANCZOS) for f in frames]
save(small, "public/pets/walk-idle.webp")
preview = Image.new("RGB", (864, 432), "#819199")
for i, n in enumerate([0, 5, 8, 12, 16, 24]):
    preview.paste(small[n], (144 * i, 0), small[n])
preview.save(base / "check.jpg", quality=96)

small[0].save(
    "walk.gif", save_all=True, append_images=small[1:], duration=40, loop=0, disposal=2
)
small[0].save("public/pets/walk-sleep.png")
