"""Phase 5: Generate stylized PBR textures (wood grain, woven cloth, antique gold, satin royal
purple enamel) and assign glTF-2.0-compliant Principled BSDF materials to all LOW meshes of
AR_WandsStaffsStall.

Run:
  blender -b --factory-startup --python build/05_materials.py -- --master AR_WandsStaffsStall_master.blend
"""
import os
import sys
import math
import argparse
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import _template as T

PREFIX = "AR_WandsStaffsStall_"


def save_png(path, arr_u8, non_color=False):
    """Save (H, W, 3) or (H, W) uint8 array as PNG using Blender's native Image API (no PIL)."""
    h, w = arr_u8.shape[:2]
    if arr_u8.ndim == 2:
        rgb_f = np.repeat(arr_u8[..., None].astype(np.float32) / 255.0, 3, axis=2)
    else:
        rgb_f = arr_u8.astype(np.float32) / 255.0
    # Blender Image pixels are bottom-to-top RGBA float; for sRGB images, Blender expects linear
    # buffer when saving PNG unless colorspace is Non-Color, OR we write linear values converted from sRGB.
    if not non_color:
        rgb_f = np.where(rgb_f <= 0.04045, rgb_f / 12.92, ((rgb_f + 0.055) / 1.055) ** 2.4)
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[..., :3] = rgb_f[::-1]  # flip Y for Blender image buffer
    img = bpy.data.images.new("_tmp_save", width=w, height=h, alpha=False)
    img.colorspace_settings.name = "Non-Color" if non_color else "sRGB"
    img.pixels.foreach_set(np.ascontiguousarray(rgba).ravel())
    img.filepath_raw = os.path.abspath(path)
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def srgb_to_linear(c):
    if c <= 0.04045:
        return c / 12.92
    return ((c + 0.055) / 1.055) ** 2.4


def rgb(r, g, b):
    return (srgb_to_linear(r / 255.0), srgb_to_linear(g / 255.0), srgb_to_linear(b / 255.0), 1.0)


def tileable_fbm(w, h, seed, octaves=4, freq_x=4, freq_y=4):
    """Fast tileable periodic 2D fBM noise in [0, 1] using FFT-free trigonometric/grid interpolation."""
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u = xx / float(w)
    v = yy / float(h)
    acc = np.zeros((h, w), dtype=np.float32)
    amp = 1.0
    norm = 0.0
    for oct_i in range(octaves):
        gx = max(2, int(freq_x * (2 ** oct_i)))
        gy = max(2, int(freq_y * (2 ** oct_i)))
        grid = rng.random((gy, gx), dtype=np.float32)
        fx = u * gx
        fy = v * gy
        x0 = np.floor(fx).astype(np.int32) % gx
        y0 = np.floor(fy).astype(np.int32) % gy
        x1 = (x0 + 1) % gx
        y1 = (y0 + 1) % gy
        tx = fx - np.floor(fx)
        ty = fy - np.floor(fy)
        # Quintic smoothstep
        sx = tx * tx * tx * (tx * (tx * 6 - 15) + 10)
        sy = ty * ty * ty * (ty * (ty * 6 - 15) + 10)
        c00 = grid[y0, x0]
        c10 = grid[y0, x1]
        c01 = grid[y1, x0]
        c11 = grid[y1, x1]
        val = (c00 * (1 - sx) + c10 * sx) * (1 - sy) + (c01 * (1 - sx) + c11 * sx) * sy
        acc += val * amp
        norm += amp
        amp *= 0.5
    return acc / max(norm, 1e-6)


def height_to_normal(height, strength=2.5):
    """Convert tileable float height map [0, 1] to OpenGL tangent-space normal map uint8 RGB."""
    dx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * 0.5 * strength
    dy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * 0.5 * strength
    # OpenGL +Y up (flip row derivative since image row increases downward)
    nx = -dx
    ny = dy
    nz = np.ones_like(height)
    length = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-8
    nx /= length
    ny /= length
    nz /= length
    out = np.stack([(nx * 0.5 + 0.5), (ny * 0.5 + 0.5), (nz * 0.5 + 0.5)], axis=-1)
    return np.clip(out * 255.0, 0, 255).astype(np.uint8)


def generate_textures(tex_dir):
    os.makedirs(tex_dir, exist_ok=True)
    paths = {}

    # 1. Warm carved stylized oak/walnut wood (vertical grain along V)
    S = 1024
    # Elongated vertical wood fibers + gentle wavy growth rings
    base_warp = tileable_fbm(S, S, seed=11, octaves=3, freq_x=4, freq_y=2)
    fine_grain = tileable_fbm(S, S, seed=23, octaves=4, freq_x=28, freq_y=4)
    pores = tileable_fbm(S, S, seed=37, octaves=3, freq_x=64, freq_y=12)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) / float(S)
    rings = 0.5 + 0.5 * np.sin((xx * 18.0 + base_warp * 3.2) * 2.0 * math.pi)
    wood_h = 0.45 * rings + 0.35 * fine_grain + 0.20 * pores
    # Stylized warm honey-oak/walnut color ramp matching turnaround timber warmth
    dark = np.array([94.0, 58.0, 32.0], dtype=np.float32)
    mid = np.array([154.0, 102.0, 62.0], dtype=np.float32)
    lit = np.array([192.0, 136.0, 86.0], dtype=np.float32)
    t = np.clip(wood_h, 0.0, 1.0)[..., None]
    wood_rgb = np.where(t < 0.5, dark + (mid - dark) * (t * 2.0), mid + (lit - mid) * ((t - 0.5) * 2.0))
    # Subtle warm dark crevice tone variation
    mottle = tileable_fbm(S, S, seed=51, octaves=2, freq_x=3, freq_y=3)[..., None]
    wood_rgb *= (0.92 + 0.16 * mottle)
    wood_rgb = np.clip(wood_rgb, 0, 255).astype(np.uint8)
    wood_nrm = height_to_normal(wood_h, strength=2.2)
    wood_rgh = np.clip((0.76 - 0.16 * wood_h) * 255.0, 0, 255).astype(np.uint8)

    paths["wood_col"] = os.path.join(tex_dir, "wood_basecolor.png")
    paths["wood_nrm"] = os.path.join(tex_dir, "wood_normal.png")
    paths["wood_rgh"] = os.path.join(tex_dir, "wood_roughness.png")
    save_png(paths["wood_col"], wood_rgb, non_color=False)
    save_png(paths["wood_nrm"], wood_nrm, non_color=True)
    save_png(paths["wood_rgh"], wood_rgh, non_color=True)

    # 2. Woven canvas fabric (cream & royal purple awning/curtain stripes)
    F = 512
    yy, xx = np.mgrid[0:F, 0:F].astype(np.float32)
    weave = 0.5 + 0.25 * np.sin(xx * math.pi * 0.5) + 0.25 * np.sin(yy * math.pi * 0.5)
    cloth_var = tileable_fbm(F, F, seed=71, octaves=4, freq_x=4, freq_y=4)
    cloth_h = 0.55 * weave + 0.45 * cloth_var
    cloth_nrm = height_to_normal(cloth_h, strength=1.4)

    # Cream canvas: warm parchment ivory matching turnaround
    cream_a = np.array([218.0, 206.0, 192.0], dtype=np.float32)
    cream_b = np.array([238.0, 230.0, 220.0], dtype=np.float32)
    ct = np.clip(0.3 * weave + 0.7 * cloth_var, 0.0, 1.0)[..., None]
    cream_rgb = np.clip(cream_a + (cream_b - cream_a) * ct, 0, 255).astype(np.uint8)

    # Royal purple canvas: soft plum-violet matching turnaround
    purp_a = np.array([124.0, 78.0, 152.0], dtype=np.float32)
    purp_b = np.array([162.0, 114.0, 186.0], dtype=np.float32)
    purp_rgb = np.clip(purp_a + (purp_b - purp_a) * ct, 0, 255).astype(np.uint8)

    paths["fabric_cream"] = os.path.join(tex_dir, "fabric_cream_basecolor.png")
    paths["fabric_purple"] = os.path.join(tex_dir, "fabric_purple_basecolor.png")
    paths["fabric_nrm"] = os.path.join(tex_dir, "fabric_normal.png")
    save_png(paths["fabric_cream"], cream_rgb, non_color=False)
    save_png(paths["fabric_purple"], purp_rgb, non_color=False)
    save_png(paths["fabric_nrm"], cloth_nrm, non_color=True)

    # 3. Antique burnished brass-gold (matches turnaround gold without orange copper shift)
    G = 512
    gold_var = tileable_fbm(G, G, seed=91, octaves=4, freq_x=8, freq_y=8)
    gold_a = np.array([186.0, 148.0, 82.0], dtype=np.float32)
    gold_b = np.array([234.0, 198.0, 122.0], dtype=np.float32)
    gold_rgb = np.clip(gold_a + (gold_b - gold_a) * gold_var[..., None], 0, 255).astype(np.uint8)
    gold_rgh = np.clip((0.30 + 0.14 * (1.0 - gold_var)) * 255.0, 0, 255).astype(np.uint8)
    gold_nrm = height_to_normal(gold_var, strength=0.9)

    paths["gold_col"] = os.path.join(tex_dir, "gold_basecolor.png")
    paths["gold_rgh"] = os.path.join(tex_dir, "gold_roughness.png")
    paths["gold_nrm"] = os.path.join(tex_dir, "gold_normal.png")
    save_png(paths["gold_col"], gold_rgb, non_color=False)
    save_png(paths["gold_rgh"], gold_rgh, non_color=True)
    save_png(paths["gold_nrm"], gold_nrm, non_color=True)

    # 4. Satin royal purple enamel (for sign board & center counter panel)
    E = 512
    en_var = tileable_fbm(E, E, seed=107, octaves=3, freq_x=4, freq_y=4)
    en_a = np.array([104.0, 52.0, 134.0], dtype=np.float32)
    en_b = np.array([144.0, 82.0, 174.0], dtype=np.float32)
    en_rgb = np.clip(en_a + (en_b - en_a) * en_var[..., None], 0, 255).astype(np.uint8)
    paths["enamel_col"] = os.path.join(tex_dir, "purple_enamel_basecolor.png")
    save_png(paths["enamel_col"], en_rgb, non_color=False)

    return paths


def load_img(path, non_color=False):
    abs_p = os.path.abspath(path)
    name = os.path.basename(abs_p)
    img = bpy.data.images.get(name)
    if img is not None:
        bpy.data.images.remove(img)
    img = bpy.data.images.load(abs_p)
    img.name = name
    img.colorspace_settings.name = "Non-Color" if non_color else "sRGB"
    img.pack()
    return img


def make_mat(name, base_col=None, metallic=0.0, roughness=0.5,
             col_img=None, rgh_img=None, nrm_img=None, nrm_str=0.8,
             emit_col=None, emit_str=0.0, coat=0.0):
    old = bpy.data.materials.get(name)
    if old is not None:
        bpy.data.materials.remove(old)
    mat = bpy.data.materials.new(name)
    if bpy.app.version < (5, 0, 0):
        mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    if col_img is not None:
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = col_img
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    elif base_col is not None:
        bsdf.inputs["Base Color"].default_value = base_col

    bsdf.inputs["Metallic"].default_value = metallic

    if rgh_img is not None:
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = rgh_img
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Roughness"])
    else:
        bsdf.inputs["Roughness"].default_value = roughness

    if nrm_img is not None:
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = nrm_img
        nrm = nt.nodes.new("ShaderNodeNormalMap")
        nrm.inputs["Strength"].default_value = nrm_str
        nt.links.new(tex.outputs["Color"], nrm.inputs["Color"])
        nt.links.new(nrm.outputs["Normal"], bsdf.inputs["Normal"])

    if emit_col is not None and emit_str > 0.0:
        bsdf.inputs["Emission Color"].default_value = emit_col
        bsdf.inputs["Emission Strength"].default_value = emit_str

    if coat > 0.0 and "Coat Weight" in bsdf.inputs:
        bsdf.inputs["Coat Weight"].default_value = coat

    return mat


def assign_mats(ob_name, mats):
    ob = bpy.data.objects.get(ob_name)
    if ob is None:
        print("WARN missing object:", ob_name)
        return
    # Replace slots in place so polygon material_index values are NEVER wiped!
    while len(ob.data.materials) < len(mats):
        ob.data.materials.append(None)
    for i, m in enumerate(mats):
        ob.data.materials[i] = m


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--master", required=True)
    a = p.parse_args(T.argv_after_dashes())
    T.open_master(a.master)

    asset_dir = os.path.dirname(os.path.abspath(a.master))
    tex_dir = os.path.join(asset_dir, "textures")
    paths = generate_textures(tex_dir)

    img_wood_c = load_img(paths["wood_col"], non_color=False)
    img_wood_n = load_img(paths["wood_nrm"], non_color=True)
    img_wood_r = load_img(paths["wood_rgh"], non_color=True)

    img_cream_c = load_img(paths["fabric_cream"], non_color=False)
    img_purp_c = load_img(paths["fabric_purple"], non_color=False)
    img_fab_n = load_img(paths["fabric_nrm"], non_color=True)

    img_gold_c = load_img(paths["gold_col"], non_color=False)
    img_gold_r = load_img(paths["gold_rgh"], non_color=True)
    img_gold_n = load_img(paths["gold_nrm"], non_color=True)

    img_enam_c = load_img(paths["enamel_col"], non_color=False)

    # Create delivery materials
    m_wood = make_mat("MAT_Wood", metallic=0.0, col_img=img_wood_c, rgh_img=img_wood_r, nrm_img=img_wood_n, nrm_str=0.80)
    m_enamel = make_mat("MAT_PurpleEnamel", metallic=0.05, roughness=0.40, col_img=img_enam_c, coat=0.20)
    m_gold = make_mat("MAT_Gold", metallic=0.76, col_img=img_gold_c, rgh_img=img_gold_r, nrm_img=img_gold_n, nrm_str=0.40)
    m_text_gold = make_mat("MAT_SignTextGold", base_col=rgb(238, 192, 102), metallic=0.72, roughness=0.28,
                           emit_col=rgb(248, 190, 88), emit_str=0.14)
    m_gem = make_mat("MAT_GemViolet", base_col=rgb(154, 68, 208), metallic=0.08, roughness=0.14,
                     emit_col=rgb(162, 72, 218), emit_str=0.16, coat=0.85)
    m_star = make_mat("MAT_GoldStar", base_col=rgb(255, 224, 134), metallic=0.35, roughness=0.20,
                      emit_col=rgb(255, 212, 114), emit_str=1.05)
    m_cream = make_mat("MAT_FabricCream", metallic=0.0, roughness=0.86, col_img=img_cream_c, nrm_img=img_fab_n, nrm_str=0.50)
    m_purple = make_mat("MAT_FabricPurple", metallic=0.0, roughness=0.86, col_img=img_purp_c, nrm_img=img_fab_n, nrm_str=0.50)
    m_iron = make_mat("MAT_WroughtIron", base_col=rgb(58, 50, 46), metallic=0.78, roughness=0.44)
    m_lantern = make_mat("MAT_LanternGlow", base_col=rgb(255, 192, 88), metallic=0.0, roughness=0.18,
                         emit_col=rgb(255, 168, 56), emit_str=2.2)

    assign_mats(PREFIX + "TimberFrame_LOD0", [m_wood])
    assign_mats(PREFIX + "Counter_LOD0", [m_wood])
    assign_mats(PREFIX + "Shelves_LOD0", [m_wood])
    assign_mats(PREFIX + "SignBoard_LOD0", [m_enamel])
    assign_mats(PREFIX + "SignText_LOD0", [m_text_gold])
    assign_mats(PREFIX + "GoldTrim_LOD0", [m_gold])
    assign_mats(PREFIX + "GemsAndStars_LOD0", [m_gem, m_star])
    assign_mats(PREFIX + "Awning_LOD0", [m_cream, m_purple])
    assign_mats(PREFIX + "BackCurtain_LOD0", [m_cream, m_purple])
    assign_mats(PREFIX + "Lanterns_LOD0", [m_iron])
    assign_mats(PREFIX + "LanternGlass_LOD0", [m_lantern])

    # Pack all images so the .blend and GLB export are 100% self-contained
    bpy.ops.file.pack_all()
    T.save_master(a.master)
    print(f"MATERIALS COMPLETE: {len(paths)} packed PBR textures in {tex_dir}")


if __name__ == "__main__":
    main()
