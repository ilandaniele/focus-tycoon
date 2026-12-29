"""Covers an animal with fur, feathers, hide, scales or wet skin.

Looks live in art_specs.json, under stage.coats. Lengths are shares of the animal's size:
  grain, stretch, contrast   fine marks, how far they run along the body and how strong they are
  mottle, belly              large blotches and how much lighter the belly is than the back
  bump, depth, roughness     relief and shine
  cells                      size of the scales, instead of plain grain
  length, lay, density, thick   real strands: how flat they lie, how many and how wide
"""
import bmesh
import bpy
from mathutils import Vector

import parts
import sculpt

REST = "rest"
WELD_SHARE = 0.0005
STRAND_SEGMENTS = 3
STRANDS_PER_ROOT = 12
BARE_BELOW = 0.06
FULL_ABOVE = 0.45
LEG_LENGTH = 0.35
FACE_LENGTH = 0.25
FACE_SHARE = 0.3
BARE_PARTS = ("eye", "hoov", "nose", "horn", "muzzle")
BLOTCH_GRAIN = 5.0


def weld(body: bpy.types.Object) -> None:
    """Models ship with split vertices, which would keep every face flat."""
    shell = bmesh.new()
    shell.from_mesh(body.data)
    spread = [axis for vertex in shell.verts for axis in vertex.co]
    bmesh.ops.remove_doubles(shell, verts=shell.verts, dist=(max(spread) - min(spread)) * WELD_SHARE)
    bmesh.ops.recalc_face_normals(shell, faces=shell.faces)
    shell.to_mesh(body.data)
    shell.free()


def cover(coat: dict, tail: Vector) -> None:
    """Call before the animal turns: tail points from its nose to its tail."""
    bodies = [body for body in bpy.data.objects if body.type == "MESH"]
    bpy.context.view_layer.update()
    low, high = _remember_rest(bodies)
    size = max(high - low)
    for material in {slot.material for body in bodies for slot in body.material_slots if slot.material}:
        _Skin(material, coat, tail, size).paint(low.z, high.z)
    if "length" in coat:
        for body in bodies:
            _drop_vertex_colors(body)
            _grow(body, coat, tail, size, low, high)


def _remember_rest(bodies: list) -> tuple:
    places = []
    for body in bodies:
        rest = body.data.attributes.new(REST, "FLOAT_VECTOR", "POINT")
        for vertex in body.data.vertices:
            place = body.matrix_world @ vertex.co
            rest.data[vertex.index].vector = place
            places.append(place)
    low = Vector([min(place[axis] for place in places) for axis in range(3)])
    high = Vector([max(place[axis] for place in places) for axis in range(3)])
    return low, high


class _Skin:
    def __init__(self, material: bpy.types.Material, coat: dict, tail: Vector, size: float) -> None:
        self.bsdf = parts.principled(material)
        self.nodes, self.links = material.node_tree.nodes, material.node_tree.links
        self.coat, self.size = coat, size
        self.along = Vector([1.0 / coat.get("stretch", 1.0) if abs(axis) > 0.5 else 1.0 for axis in tail])

    def paint(self, floor: float, top: float) -> None:
        if self.bsdf is None:
            return
        rest = self.nodes.new("ShaderNodeAttribute")
        rest.attribute_name = REST
        place = rest.outputs["Vector"]
        grain = self._cells(place) if "cells" in self.coat else self._noise(place, self.coat["grain"], self.along)
        blotches = self._noise(place, BLOTCH_GRAIN, Vector((1.0, 1.0, 1.0)))
        height = self.nodes.new("ShaderNodeSeparateXYZ")
        self.links.new(place, height.inputs["Vector"])
        belly = self.coat.get("belly", 0.1)
        shade = self._sum(
            self._span(grain, 0.3, 0.7, -self.coat["contrast"], self.coat["contrast"]),
            self._span(blotches, 0.3, 0.7, -self.coat.get("mottle", 0.1), self.coat.get("mottle", 0.1)),
        )
        shade = self._sum(shade, self._span(height.outputs["Z"], floor, top, 1.0 + belly, 1.0 - belly))
        self._multiply(self.bsdf.inputs["Base Color"], shade)
        bump = self.nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = self.coat["bump"]
        bump.inputs["Distance"].default_value = self.coat.get("depth", 0.01) * self.size
        self.links.new(grain, bump.inputs["Height"])
        self.links.new(bump.outputs["Normal"], self.bsdf.inputs["Normal"])
        if "roughness" in self.coat:
            self.bsdf.inputs["Roughness"].default_value = self.coat["roughness"]
            self.bsdf.inputs["Sheen Weight"].default_value = 0.0

    def _noise(self, place, scale: float, along: Vector):
        lay = self.nodes.new("ShaderNodeVectorMath")
        lay.operation = "MULTIPLY"
        lay.inputs[1].default_value = along
        self.links.new(place, lay.inputs[0])
        noise = self.nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = scale / self.size
        noise.inputs["Detail"].default_value = 4.0
        self.links.new(lay.outputs["Vector"], noise.inputs["Vector"])
        return noise.outputs["Fac"]

    def _cells(self, place):
        cells = self.nodes.new("ShaderNodeTexVoronoi")
        cells.feature = "DISTANCE_TO_EDGE"
        cells.inputs["Scale"].default_value = self.coat["cells"] / self.size
        self.links.new(place, cells.inputs["Vector"])
        return self._span(cells.outputs["Distance"], 0.0, 0.18, 0.3, 0.7)

    def _span(self, value, start: float, end: float, first: float, last: float):
        span = self.nodes.new("ShaderNodeMapRange")
        for name, amount in (("From Min", start), ("From Max", end), ("To Min", first), ("To Max", last)):
            span.inputs[name].default_value = amount
        self.links.new(value, span.inputs["Value"])
        return span.outputs["Result"]

    def _sum(self, first, second):
        total = self.nodes.new("ShaderNodeMath")
        self.links.new(first, total.inputs[0])
        self.links.new(second, total.inputs[1])
        return total.outputs["Value"]

    def _multiply(self, color, factor) -> None:
        mix = self.nodes.new("ShaderNodeVectorMath")
        mix.operation = "MULTIPLY"
        if color.is_linked:
            self.links.new(color.links[0].from_socket, mix.inputs[0])
        else:
            mix.inputs[0].default_value = color.default_value[:3]
        self.links.new(factor, mix.inputs[1])
        self.links.new(mix.outputs["Vector"], color)


def _drop_vertex_colors(body: bpy.types.Object) -> None:
    """Strands misread the colours that some models bring; only our own sculpts store them in a readable way."""
    if sculpt.TONE in body.data.color_attributes:
        return
    for material in body.data.materials:
        for link in list(material.node_tree.links):
            if link.from_node.type == "VERTEX_COLOR":
                link.to_socket.default_value = (1.0, 1.0, 1.0, 1.0)
                material.node_tree.links.remove(link)


def _grow(body: bpy.types.Object, coat: dict, tail: Vector, size: float, low: Vector, high: Vector) -> None:
    scale = body.matrix_world.median_scale
    length = coat["length"] * size
    lay = tail * length * coat["lay"] + Vector((0.0, 0.0, -0.35 * length))
    combed = body.matrix_world.to_quaternion().inverted() @ lay
    places = [body.matrix_world @ vertex.co for vertex in body.data.vertices]
    heights = [(place.z - low.z) / (high.z - low.z) for place in places]
    nose, end = sorted((low.dot(tail), high.dot(tail)))
    backs = [(place.dot(tail) - nose) / (end - nose) for place in places]
    reach = body.vertex_groups.new(name="fur_length")
    for index, (height, back) in enumerate(zip(heights, backs)):
        leg = min(1.0, max(LEG_LENGTH, height / FULL_ABOVE))
        face = min(1.0, FACE_LENGTH + (1.0 - FACE_LENGTH) * back / FACE_SHARE)
        reach.add([index], leg * face, "REPLACE")
    for slot, material in enumerate(body.data.materials):
        faces = [face for face in body.data.polygons if face.material_index == slot]
        if not faces or any(name in (body.name + material.name).lower() for name in BARE_PARTS):
            continue
        patch = body.vertex_groups.new(name="fur_%d" % slot)
        rooted = {index for face in faces for index in face.vertices if heights[index] > BARE_BELOW}
        patch.add(list(rooted), 1.0, "REPLACE")
        fur = body.modifiers.new("fur_%d" % slot, "PARTICLE_SYSTEM").particle_system
        fur.vertex_group_density = patch.name
        fur.vertex_group_length = reach.name
        look = fur.settings
        look.type = "HAIR"
        look.use_advanced_hair = True
        look.count = max(5, int(sum(face.area for face in faces) * (scale / size) ** 2 * coat["density"]))
        look.hair_step = STRAND_SEGMENTS
        look.hair_length = 1.0
        look.normal_factor = length * (1.0 - coat["lay"])
        look.object_align_factor = combed
        look.factor_random = length * 0.15
        look.child_type = "INTERPOLATED"
        look.rendered_child_count = STRANDS_PER_ROOT
        look.child_length = 1.0
        look.roughness_2 = length * 0.15 / scale
        look.root_radius = coat["thick"] * size / scale
        look.tip_radius = 0.0
        look.radius_scale = 1.0
        look.material = slot + 1
