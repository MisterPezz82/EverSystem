# SPDX-License-Identifier: GPL-3.0-or-later
"""Check Double Dragon (World), CRC A55D89F3, in MAME 0.264 with Pillow.
After tools/cosim.sh build, run both the normal and -DREAL_DMA launchers:
  bash tools/cosim.sh TAG dd 1710 10 50 '40+6:S,452+10:B,592+10:B,742+10:B,852+10:B'
Use different TAGs and pass their build/co/TAG folders to this script.
The hashes cover sprite regions only. No game files are distributed.
"""
from hashlib import sha256
from pathlib import Path
import sys

from PIL import Image

checks = [
    (610, (120, 96, 224, 208), "fa17b3ca284e3834bae2da7af86a7ed986dba63500cfa2dca6d87fb33b930917"),
    (1050, (40, 144, 56, 192), "aa0fabd981d4b4182c181178491783f1fda1c9608e5123a26a7b9bbef60077c3"),
]

if len(sys.argv) < 2:
    sys.exit("Supply one or more co-simulation snapshot folders")
failed = False
for folder in map(Path, sys.argv[1:]):
    for frame, region, expected in checks:
        path = folder / f"s{frame:05d}.png"
        with Image.open(path) as img:
            pixels = img.convert("RGB").crop(region).tobytes()
        ok = sha256(pixels).hexdigest() == expected
        print("PASS" if ok else "FAIL", path)
        failed |= not ok
sys.exit(int(failed))
