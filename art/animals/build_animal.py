"""Builds the rigged, animated and painted animals in Blender, with the tools of art/beasts.

    python art/animals/build_animal.py [cow | sheep | wolf ...]
"""

import os
import sys
from pathlib import Path

os.environ.setdefault("PAINT_SIZE", "1024")

from farm import FARM
from fowls import FOWLS
from raptors import RAPTORS
from wild import WILD

import build_beast

if __name__ == "__main__":
    build_beast.OUT = Path(__file__).resolve().parents[2] / "game" / "models" / "animals"
    build_beast.BEASTS = {**FARM, **FOWLS, **RAPTORS, **WILD}
    build_beast.OUT.mkdir(parents=True, exist_ok=True)
    for wanted in [a for a in sys.argv[1:] if a in build_beast.BEASTS] or build_beast.BEASTS:
        build_beast.build(wanted)
