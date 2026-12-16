"""Upload a built tower enemy (build.py) to Roblox through the Studio MCP, and keep the ids.

    python assets/models/tower_enemies/upload.py <studio id> <creator user id> <Kind> [<Kind> ...]

Mission 2's upload (assets/models/mission2_enemies/upload.py) with this folder's build/: the rigged GLB as a Model
through Open Cloud; the glow mask and the normal, roughness and metalness maps through the MCP's upload_image. Ids go
to build/ids.json, which src/ServerStorage/Spellsmith/TowerEnemyData.luau copies (write_data.py); an entry already
there is not uploaded again. Uploads are permanent assets on the creator's account.
"""
import importlib.util
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("mission2_upload", HERE.parent / "mission2_enemies" / "upload.py")
upload = importlib.util.module_from_spec(spec)
spec.loader.exec_module(upload)
upload.BUILD = HERE / "build"
upload.LABEL = "endless tower"

if __name__ == "__main__":
    upload.main(sys.argv[1], sys.argv[2], sys.argv[3:])
