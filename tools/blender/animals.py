import math
import os

import bpy
from mathutils import Matrix, Vector

import coat
import colors
import gaits
import parts
import proportions
import sculpt
import skeleton

FACING_DEG = 90.0
SPECKLE_SCALE = 14.0
FUR_ROUGHNESS = 0.7
TAIL = Vector((0.0, 1.0, 0.0))
GRAZERS = ("quadruped", "trotter", "bird", "hopper")


def load(art_dir: str, spec: dict, shape: dict) -> tuple:
    if "sculpt" in spec:
        return _rig(sculpt.build(spec["sculpt"]), spec)
    root = parts.import_model(os.path.join(art_dir, spec["model"]))
    _drop_helpers(root)
    if "rig" in spec:
        return _rig(root, spec)
    root.rotation_euler.z = math.radians(FACING_DEG)
    proportions.reshape(shape)
    play(clip(spec, "idle"), 0.0)
    low, high = _bounds()
    if "height" in spec:
        scale = spec["height"] / (high.z - low.z)
    else:
        scale = spec["size"] / max(high - low)
    center = (low + high) / 2.0
    root.scale = (scale, scale, scale)
    root.location = (-center.x * scale, -center.y * scale, -low.z * scale)
    motion = _motion(0.0)
    root.parent = motion
    return motion, None


def face(motion: bpy.types.Object, away: bool) -> None:
    motion.rotation_euler.z = motion["facing"] + (math.pi / 2.0 if away else 0.0)
    bpy.context.view_layer.update()


def _rig(root: bpy.types.Object, spec: dict) -> tuple:
    bodies = [body for body in root.children_recursive if body.type == "MESH"]
    skeleton.normalized(bodies, spec)
    if "fin" in spec:
        _thicken_fin(bodies, spec["fin"])
    plan = gaits.build(bodies, spec["rig"])
    motion = _motion(math.radians(FACING_DEG))
    plan.rig.armature.parent = motion
    return motion, plan


def _thicken_fin(bodies: list, fin: dict) -> None:
    """Some back fins are paper thin and their two sides cross once smoothed."""
    for body in bodies:
        for vertex in body.data.vertices:
            if vertex.co.z > fin["above"]:
                vertex.co.x *= fin["by"]


def _motion(facing: float) -> bpy.types.Object:
    motion = bpy.data.objects.new("motion", None)
    motion["facing"] = facing
    bpy.context.scene.collection.objects.link(motion)
    return motion


def tint(factor: float) -> None:
    if factor == 1.0:
        return
    for material in bpy.data.materials:
        bsdf = parts.principled(material)
        if bsdf is None:
            continue
        color = bsdf.inputs["Base Color"]
        if color.is_linked:
            mix = material.node_tree.nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            mix.blend_type = "MULTIPLY"
            mix.inputs["Factor"].default_value = 1.0
            mix.inputs["B"].default_value = (factor, factor, factor, 1.0)
            material.node_tree.links.new(color.links[0].from_socket, mix.inputs["A"])
            material.node_tree.links.new(mix.outputs["Result"], color)
        else:
            value = color.default_value
            color.default_value = (value[0] * factor, value[1] * factor, value[2] * factor, value[3])


def dye(tones: dict) -> None:
    for material in bpy.data.materials:
        tone = tones.get(material.name.split(".")[0])
        if tone is not None:
            parts.principled(material).inputs["Base Color"].default_value = colors.linear(tone)


def whiten(speckled: bool) -> None:
    for material in bpy.data.materials:
        bsdf = parts.principled(material)
        if bsdf is None or not bsdf.inputs["Base Color"].is_linked:
            continue
        nodes, links = material.node_tree.nodes, material.node_tree.links
        color = bsdf.inputs["Base Color"]
        pale = nodes.new("ShaderNodeHueSaturation")
        pale.inputs["Saturation"].default_value = 0.06
        lift = nodes.new("ShaderNodeGamma")
        lift.inputs["Gamma"].default_value = 0.5
        links.new(color.links[0].from_socket, pale.inputs["Color"])
        links.new(pale.outputs["Color"], lift.inputs["Color"])
        links.new(_speckled(nodes, links, lift.outputs["Color"]) if speckled else lift.outputs["Color"], color)


def _speckled(nodes: bpy.types.Nodes, links: bpy.types.NodeLinks, base: bpy.types.NodeSocket) -> bpy.types.NodeSocket:
    noise = nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = SPECKLE_SCALE
    speckles = nodes.new("ShaderNodeValToRGB")
    speckles.color_ramp.elements[0].position = 0.33
    speckles.color_ramp.elements[0].color = (0.3, 0.27, 0.25, 1.0)
    speckles.color_ramp.elements[1].position = 0.38
    mix = nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs["Factor"].default_value = 1.0
    coordinates = nodes.new("ShaderNodeTexCoord")
    links.new(coordinates.outputs["Generated"], noise.inputs["Vector"])
    links.new(noise.outputs["Fac"], speckles.inputs["Fac"])
    links.new(base, mix.inputs[6])
    links.new(speckles.outputs["Color"], mix.inputs[7])
    return mix.outputs[2]


def soften(levels: int, sheen: float, welded: bool) -> None:
    for body in [body for body in bpy.data.objects if body.type == "MESH"]:
        if welded:
            coat.weld(body)
        if "custom_normal" in body.data.attributes:
            body.data.attributes.remove(body.data.attributes["custom_normal"])
        body.data.shade_smooth()
        body.modifiers.new("weld", "WELD")
        _crease_open_edges(body.data)
        surface = body.modifiers.new("soften", "SUBSURF")
        surface.levels = levels
        surface.render_levels = levels
    for material in bpy.data.materials:
        bsdf = parts.principled(material)
        if bsdf is not None:
            bsdf.inputs["Sheen Weight"].default_value = sheen
            bsdf.inputs["Metallic"].default_value = 0.0
            bsdf.inputs["Roughness"].default_value = max(bsdf.inputs["Roughness"].default_value, FUR_ROUGHNESS)


def _crease_open_edges(mesh: bpy.types.Mesh) -> None:
    faces_per_edge = {}
    for polygon in mesh.polygons:
        for key in polygon.edge_keys:
            faces_per_edge[key] = faces_per_edge.get(key, 0) + 1
    crease = mesh.attributes.new("crease_edge", "FLOAT", "EDGE")
    for edge in mesh.edges:
        crease.data[edge.index].value = 1.0 if faces_per_edge.get(edge.key) == 1 else 0.0


def dress(look: dict, rigged: bool) -> None:
    """Rigged models still face -Y at this point; the others were turned while loading."""
    turn = 0.0 if rigged else math.radians(FACING_DEG)
    coat.cover(look, Matrix.Rotation(turn, 3, "Z") @ TAIL)


def clip(spec: dict, action: str) -> str:
    return spec.get("actions", {}).get(action, action)


def can(spec: dict, action: str) -> bool:
    if "rig" in spec:
        return action != "eat" or spec["rig"]["plan"] in GRAZERS and spec["rig"].get("eats", True)
    return action != "eat" or action in spec.get("actions", {})


def frame_range(name: str) -> tuple:
    start, end = bpy.data.actions[name].frame_range
    return start, end


def play(name: str, frame: float) -> None:
    action = bpy.data.actions[name]
    for armature in [body for body in bpy.data.objects if body.type == "ARMATURE"]:
        data = armature.animation_data or armature.animation_data_create()
        for track in data.nla_tracks:
            track.mute = True
        data.action = action
        if action.slots:
            data.action_slot = action.slots[0]
    whole = math.floor(frame)
    bpy.context.scene.frame_set(int(whole), subframe=frame - whole)


def _drop_helpers(root: bpy.types.Object) -> None:
    for body in list(root.children_recursive):
        if body.type == "MESH" and not body.data.materials:
            bpy.data.objects.remove(body)


def _bounds() -> tuple:
    depsgraph = bpy.context.evaluated_depsgraph_get()
    points = []
    for body in bpy.data.objects:
        if body.type != "MESH":
            continue
        evaluated = body.evaluated_get(depsgraph)
        mesh = evaluated.to_mesh()
        points.extend(evaluated.matrix_world @ vertex.co for vertex in mesh.vertices)
        evaluated.to_mesh_clear()
    low = Vector((min(p.x for p in points), min(p.y for p in points), min(p.z for p in points)))
    high = Vector((max(p.x for p in points), max(p.y for p in points), max(p.z for p in points)))
    return low, high
