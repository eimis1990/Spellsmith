"""Preserve material slots and authored rotation centres that the Studio GLB importer discards."""
import json
import struct


FINISHES = {
    "Oiled walnut • longitudinal grain": "Walnut",
    "Saddle leather • vegetable tanned": "Leather",
    "Cut leather edge • burnished": "LeatherEdge",
    "Polished yellow gold": "Gold",
    "Violet lacquer • shaft": "Lacquer",
    "Black plum • patinated metal": "Plum",
    "Smoked lilac silver": "Silver",
    "Aubergine • enamel over metal": "Enamel",
    "Fancy violet diamond": "Diamond",
    "Fancy violet diamond • pale facets": "DiamondLight",
}


def write_import_data(kit):
    lines = ["-- Generated from the five exported GLBs by the staffs kit target.",
             "-- Per Blender mesh: Studio material primitives in order, and optional Studio-space spin origin.",
             "return {"]
    for tier in range(1, 6):
        path = kit / "staffs" / "build" / f"Staff-{tier:02d}.glb"
        with path.open("rb") as stream:
            header = stream.read(20)
            data = json.loads(stream.read(struct.unpack_from("<I", header, 12)[0]))
        rotating = {channel["target"]["node"] for anim in data["animations"] for channel in anim["channels"]
                    if channel["target"]["path"] == "rotation"}
        lines.append(f"\t[{tier}] = {{")
        for index, node in enumerate(data["nodes"]):
            if "mesh" not in node:
                continue
            mesh = data["meshes"][node["mesh"]]
            name = json.dumps(mesh["name"].removeprefix(f"S{tier:02d} "), ensure_ascii=False)
            slots = [FINISHES[data["materials"][p["material"]]["name"].split(" · ")[0]]
                     for p in mesh["primitives"]]
            fields = ", ".join(json.dumps(slot) for slot in slots)
            if index in rotating:
                x, y, z = node["translation"]
                # Roblox imports glTF facing -Z, turning both horizontal axes through 180 degrees.
                fields += f", pivot = Vector3.new({-x or 0:.6g}, {y:.6g}, {-z or 0:.6g})"
            lines.append(f"\t\t[{name}] = {{{fields}}},")
        lines.append("\t},")
    lines.append("}")
    output = kit.parents[1] / "src/ServerStorage/Spellsmith/StaffImportData.luau"
    output.write_text("\n".join(lines) + "\n", encoding="utf-8")
