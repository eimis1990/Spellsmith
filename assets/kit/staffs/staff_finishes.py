"""Portable PBR finishes for the staff sheet. Texture pairs are tileable and packed."""
import bpy
import numpy as np
from io_scene_gltf2.blender.com.material_helpers import create_settings_group, get_gltf_node_name

from materials import finish, noise, png


def textured(directory, name, filename, swatch, tone, height, roughness, relief):
    rgb = np.array([int(swatch[i:i+2], 16) for i in (0, 2, 4)])
    albedo = directory / (filename + "-color.png")
    png(albedo, rgb + tone[..., None] * [1.0, .78, .58])
    mat = finish(name, swatch, roughness, image=albedo)

    # Central differences wrap at the texture boundary. PNG rows run against UV +V.
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * relief
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * relief
    normal = np.stack((-dx, dy, np.ones_like(dx)), axis=2)
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    path = directory / (filename + "-normal.png")
    png(path, (normal + 1) * 127.5)
    nodes = mat.node_tree.nodes
    texture = nodes.new("ShaderNodeTexImage")
    texture.image = bpy.data.images.load(str(path))
    texture.image.colorspace_settings.name = "Non-Color"
    texture.image.pack()
    normal_node = nodes.new("ShaderNodeNormalMap")
    normal_node.inputs["Strength"].default_value = .52
    mat.node_tree.links.new(texture.outputs["Color"], normal_node.inputs["Color"])
    mat.node_tree.links.new(normal_node.outputs["Normal"], nodes["Principled BSDF"].inputs["Normal"])
    return mat


def staff_materials(directory):
    v, u = np.mgrid[0:512, 0:512] / 512
    bend = u + .027 * noise(u, v, 4, 3, 104) + .008 * noise(u, v, 10, 4, 28)
    for x, y in ((.21, .29), (.69, .77)):
        du, dv = (u-x+.5) % 1-.5, (v-y+.5) % 1-.5
        bend += .053 * np.exp(-((du/.12)**2 + (dv/.15)**2)) * np.sin(du*20 + dv*14)
    fibres = noise(bend, v, 48, 4, 42)
    pores = np.maximum(0, noise(bend, v, 135, 14, 29)) ** 2
    rings = (.5 + .5*np.cos(2*np.pi*(bend*10 + .22*noise(u,v,7,3,111)))) ** 8
    wood = 13*fibres - 18*pores - 16*rings + 8*noise(bend, v, 11, 3, 47)
    hide = noise(u, v, 118, 144, 16) + .36*noise(u, v, 235, 220, 41)
    creases = (1 - np.abs(noise(u, v, 28, 17, 15))) ** 17
    leather = 8*hide - 14*creases + 7*noise(u, v, 10, 9, 60)
    result = {
        "wood": textured(directory, "Oiled walnut • longitudinal grain", "walnut", "905034",
                         wood, fibres-.6*pores-rings*.4, .45, .32),
        "hide": textured(directory, "Saddle leather • vegetable tanned", "saddle", "CD9567",
                         leather, hide-creases*.55, .58, .38),
        "edge": finish("Cut leather edge • burnished", "A56B48", .52),
        "lacquer": finish("Violet lacquer • shaft", "5A2975", .28),
        "plum": finish("Black plum • patinated metal", "513046", .35, .76),
        "violet": finish("Aubergine • enamel over metal", "50236E", .26, .46),
        "silver": finish("Smoked lilac silver", "B49FAC", .30, .96),
        "gold": finish("Polished yellow gold", "F6B443", .265, 1.0),
    }
    # Colored diamond is a dielectric. Its mirrored flashes come from internal refraction.
    gltf = create_settings_group(get_gltf_node_name())
    for key, name, color in (("gem", "Fancy violet diamond", "A121EB"),
                             ("light", "Fancy violet diamond • pale facets", "B84BF5")):
        mat = finish(name, color, .115, glow=color, strength=.25)
        bs = mat.node_tree.nodes["Principled BSDF"]
        bs.inputs["IOR"].default_value = 2.417
        bs.inputs["Transmission Weight"].default_value = .92
        absorption = mat.node_tree.nodes.new("ShaderNodeVolumeAbsorption")
        absorption.inputs["Color"].default_value = (.66,.042,.94,1)
        absorption.inputs["Density"].default_value = 1.7
        mat.node_tree.links.new(absorption.outputs["Volume"], mat.node_tree.nodes["Material Output"].inputs["Volume"])
        export = mat.node_tree.nodes.new("ShaderNodeGroup")
        export.node_tree = gltf
        export.name = "Export volume"
        result[key] = mat
    return result


def diamond_finish(material, depth):
    """glTF represents optical thickness per material. Use the cut's actual depth."""
    name = f"{material.name} · {depth:.3f}"
    finished = bpy.data.materials.get(name)
    if finished is None:
        finished = material.copy()
        finished.name = name
        finished.node_tree.nodes["Export volume"].inputs["Thickness"].default_value = depth
    return finished
