"""Turn one of the owner's Tripo models into a rigged Mission 3 enemy (wiki/entities/mission-3-enemies.md).

    blender -b --factory-startup --python assets/models/mission3_enemies/build.py -- <Kind> <source .glb>

Runs Mission 2's pipeline (assets/models/mission2_enemies/build.py: weld, turn, scale, decimate, glow mask, armature,
weights, export) with this folder's specs.py, and writes assets/models/mission3_enemies/build/<Kind>/ (not committed):
<Kind>.glb, color.png, emissive.png, glow_preview.png, the rest, pose and glow renders, and rig.json.
"""
import importlib.util
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent


def load(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    sys.modules[name] = module
    spec.loader.exec_module(module)
    return module


specs = load("mission3_specs", HERE / "specs.py")
pipeline = load("mission2_build", HERE.parent / "mission2_enemies" / "build.py")
pipeline.main(specs.SPECS, HERE)
