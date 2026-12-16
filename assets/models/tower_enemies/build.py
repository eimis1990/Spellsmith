"""Turn one of the owner's Tripo models into a rigged enemy of the endless tower (wiki/entities/tower-enemies.md).

    blender -b --factory-startup --python assets/models/tower_enemies/build.py -- <Kind> <source .glb>

Runs Mission 2's pipeline (assets/models/mission2_enemies/build.py) with this folder's specs.py, which use its cut,
surface and bake steps: the colour map's materials become roughness and metalness maps (matte lava rock, glossy ice,
bone, cloth, chains) and the full-detail model's relief is baked into a normal map before the decimation. Writes
assets/models/tower_enemies/build/<Kind>/ (not committed): <Kind>.glb, color.png, emissive.png, roughness.png,
metalness.png, normal.png, glow_preview.png, the rest, pose and glow renders, and rig.json.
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


specs = load("tower_specs", HERE / "specs.py")
pipeline = load("mission2_build", HERE.parent / "mission2_enemies" / "build.py")
pipeline.main(specs.SPECS, HERE)
