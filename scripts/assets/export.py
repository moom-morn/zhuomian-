from pathlib import Path
from PIL import Image

for first in Path(".local/frames").glob("*-0.png"):
    name = first.stem[:-2]
    frames = [
        Image.open(first.with_name(f"{name}-{i}.png")).convert("RGBA")
        for i in range(40)
    ]
    if name.startswith("photo-"):
        for im in frames:
            im.thumbnail((270, 270))
    frames[0].save(
        f"public/pets/{name}.webp",
        save_all=True,
        append_images=frames[1:],
        duration=50,
        loop=0,
        quality=85,
        method=2,
    )
