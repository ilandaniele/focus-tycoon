"""Leafy crowns, palm fronds and rounded trunks built as single meshes.

Points are [x, height, z] in tile units, like the rest of art_specs.json.
"""
import math
import random

import bpy
from mathutils import Vector

import colors

ROUGHNESS = 0.9
LEAF_GLOW = 0.32
RING_POINTS = 24
TUBE_STEPS = 10
CORE_SIZE = 0.8
CORE_SHADE = 0.72
LEAFLETS = 13
CLUMP_SIZE = 0.46
GOLDEN_ANGLE = math.pi * (3.0 - math.sqrt(5.0))


def build(part: dict) -> bpy.types.Object:
    rng = random.Random(repr(sorted(part.items(), key=str)))
    kind = next(kind for kind in BUILDERS if kind in part)
    return BUILDERS[kind](part, rng)


def handles(part: dict) -> bool:
    return any(kind in part for kind in BUILDERS)


def _crown(part: dict, rng: random.Random) -> bpy.types.Object:
    """{"crown": [[x, y, z, rx, ry, rz], ...], "leaf": size, "density": leaves per unit area, "clumps": per blob, "colors": [...]}"""
    leaf = part.get("leaf", 0.09)
    mesh = Mesh()
    for index, blob in enumerate(_clumped(part["crown"], part.get("clumps", 0), rng)):
        middle, radii = blob[:3], blob[3:]
        color = part["colors"][index % len(part["colors"])]
        if part.get("core", True):
            mesh.ellipsoid(middle, [r * CORE_SIZE for r in radii], colors.shade(color, CORE_SHADE))
        mean = sum(radii) / 3.0
        count = int(part.get("density", 420) * 4.0 * math.pi * mean * mean)
        for _ in range(count):
            outward = direction(rng)
            depth = rng.uniform(0.8, 1.04)
            spot = [middle[i] + outward[i] * radii[i] * depth for i in range(3)]
            light = 0.8 + 0.2 * outward[1] + (depth - 0.92) + rng.uniform(-0.08, 0.1)
            mesh.leaf(spot, outward, leaf * rng.uniform(0.75, 1.2), part.get("slim", 0.55), colors.shade(color, light), rng)
    return mesh.body(LEAF_GLOW)


def _clumped(blobs: list, clumps: int, rng: random.Random) -> list:
    """Breaks each smooth blob into smaller clumps, like the leaf masses at the end of real branches."""
    if clumps == 0:
        return blobs
    broken = []
    for blob in blobs:
        for index in range(clumps):
            lift = 1.0 - 1.7 * (index + 0.5) / clumps
            ring = math.sqrt(1.0 - lift * lift)
            turn = index * GOLDEN_ANGLE + rng.uniform(-0.35, 0.35)
            out = (math.cos(turn) * ring, lift, math.sin(turn) * ring)
            size = CLUMP_SIZE * rng.uniform(0.82, 1.22)
            reach = rng.uniform(0.56, 0.74)
            broken.append([blob[i] + out[i] * blob[3 + i] * reach for i in range(3)] + [radius * size for radius in blob[3:]])
    return broken


def _palm(part: dict, rng: random.Random) -> bpy.types.Object:
    """{"palm": [x, y, z], "fronds": count, "reach": length, "droop": fall, "color": hex}"""
    mesh = Mesh()
    count = part.get("fronds", 11)
    for index in range(count):
        angle = math.tau * index / count + rng.uniform(-0.12, 0.12)
        lift = 0.55 if index % 2 else 0.2
        reach = part["reach"] * rng.uniform(0.9, 1.08) * (0.86 if index % 2 else 1.0)
        mesh.frond(part["palm"], angle, reach, lift, part.get("droop", 0.75), part["color"], rng)
    return mesh.body(LEAF_GLOW)


def _tube(part: dict, _rng: random.Random) -> bpy.types.Object:
    """{"tube": [[x, y, z], ...], "radii": [one per point], "ribs": count, "rib": depth, "color": hex, "dome": true}"""
    mesh = Mesh()
    mesh.tube(part["tube"], part["radii"], part.get("ribs", 0), part.get("rib", 0.1), part["color"], part.get("dome", False))
    if "cut" in part:
        mesh.cut_ends(part["tube"], part["radii"], part["cut"])
    return mesh.body(0.0)


class Mesh:
    def __init__(self) -> None:
        self.points, self.faces, self.normals, self.colors = [], [], [], []

    def add(self, points: list, faces: list, normals: list, color: str) -> None:
        start = len(self.points)
        self.points.extend(points)
        self.normals.extend(normals)
        self.colors.extend([colors.linear(color)] * len(points))
        self.faces.extend(tuple(start + i for i in face) for face in faces)

    def shaded(self, points: list, faces: list, normals: list, tones: list) -> None:
        start = len(self.points)
        self.add(points, faces, normals, tones[0])
        self.colors[start:] = [colors.linear(tone) for tone in tones]

    def cut_ends(self, path, radii, color) -> None:
        """Flat sawn faces with growth rings on both ends of a tube."""
        ends = ((path[0], path[1], radii[0]), (path[-1], path[-2], radii[-1]))
        for tip, inside, radius in ends:
            out = (Vector(tip) - Vector(inside)).normalized()
            side = out.cross(Vector((0.0, 1.0, 0.0))).normalized()
            other = out.cross(side)
            for ring in range(4):
                edge = radius * (1.0 - 0.24 * ring)
                middle = Vector(tip) + out * 0.004 * (ring + 1)
                points = [middle + (side * math.cos(math.tau * i / 24) + other * math.sin(math.tau * i / 24)) * edge for i in range(24)]
                self.add(points, [tuple(range(24))], [out] * 24, colors.shade(color, 0.86 if ring % 2 else 1.04))

    def leaf(self, spot, outward, size, slim, color, rng) -> None:
        normal = Vector(outward)
        along = Vector(direction(rng))
        along = along - normal * along.dot(normal) * 0.75 + Vector((0.0, -0.35, 0.0))
        along.normalize()
        across = along.cross(normal + Vector(direction(rng)) * 0.5)
        across.normalize()
        base = Vector(spot) - along * size * 0.5
        half = across * size * slim * 0.5
        points = [base, base + along * size * 0.45 + half, base + along * size, base + along * size * 0.45 - half]
        self.quad(points, normal, color)

    def quad(self, points, normal, color) -> None:
        facing = (points[1] - points[0]).cross(points[2] - points[0]).dot(normal)
        self.add(points, [(0, 1, 2, 3) if facing >= 0.0 else (3, 2, 1, 0)], [normal] * 4, color)

    def frond(self, base, angle, reach, lift, droop, color, rng) -> None:
        out = Vector((math.cos(angle), 0.0, math.sin(angle)))
        side = Vector((-out.z, 0.0, out.x))
        start = Vector(base)

        def spine(t: float) -> Vector:
            return start + out * reach * t + Vector((0.0, reach * (lift * t * 1.6 - droop * t * t * 1.5), 0.0))

        for index in range(LEAFLETS):
            t = 0.1 + 0.9 * index / (LEAFLETS - 1)
            here, ahead = spine(t), spine(min(t + 0.12, 1.12))
            forward = (ahead - here).normalized()
            length = reach * 0.42 * math.sin(math.pi * (0.16 + 0.76 * t))
            for sign in (-1.0, 1.0):
                tip = here + side * sign * length * 0.8 + forward * length * 0.55 + Vector((0.0, -length * 0.32, 0.0))
                width = forward * reach * 0.055
                middle = here.lerp(tip, 0.45)
                normal = (Vector((0.0, 1.0, 0.0)) + side * sign * 0.35 + out * 0.2).normalized()
                tone = colors.shade(color, (1.04 if sign > 0 else 0.88) * (0.86 + 0.2 * t) * rng.uniform(0.95, 1.05))
                self.quad([here, middle + width, tip, middle - width], normal, tone)

    def ellipsoid(self, middle, radii, color, rings: int = 8, sides: int = 14) -> None:
        points, normals, faces = [], [], []
        for ring in range(rings + 1):
            polar = math.pi * ring / rings
            for index in range(sides):
                turn = math.tau * index / sides
                unit = (math.sin(polar) * math.cos(turn), math.cos(polar), math.sin(polar) * math.sin(turn))
                points.append([middle[i] + unit[i] * radii[i] for i in range(3)])
                normals.append(unit)
        for ring in range(rings):
            for index in range(sides):
                after = (index + 1) % sides
                faces.append((ring * sides + index, ring * sides + after, (ring + 1) * sides + after, (ring + 1) * sides + index))
        self.add(points, faces, normals, color)

    def tube(self, path, radii, ribs, rib, color, dome) -> None:
        spine = _smooth_path([Vector(point) for point in path], radii)
        if dome:
            spine = _with_dome(spine)
        points, normals, faces, tones = [], [], [], []
        side = None
        for index, (middle, radius) in enumerate(spine):
            before, after = spine[max(index - 1, 0)][0], spine[min(index + 1, len(spine) - 1)][0]
            along = (after - before).normalized()
            guess = side if side is not None else Vector((1.0, 0.0, 0.0))
            side = (guess - along * guess.dot(along)).normalized()
            other = along.cross(side)
            for step in range(RING_POINTS * 2):
                turn = math.tau * step / (RING_POINTS * 2)
                wave = 0.5 + 0.5 * math.cos(turn * ribs) if ribs else 1.0
                out = side * math.cos(turn) + other * math.sin(turn)
                points.append(middle + out * radius * (1.0 - rib + rib * wave))
                normals.append(out)
                tones.append(colors.shade(color, 0.72 + 0.34 * wave if ribs else 1.0))
        sides = RING_POINTS * 2
        for ring in range(len(spine) - 1):
            for step in range(sides):
                after = (step + 1) % sides
                faces.append((ring * sides + step, ring * sides + after, (ring + 1) * sides + after, (ring + 1) * sides + step))
        self.shaded(points, faces, normals, tones)

    def body(self, glow: float) -> bpy.types.Object:
        mesh = bpy.data.meshes.new("foliage")
        mesh.from_pydata([_to_blender(point) for point in self.points], [], self.faces)
        layer = mesh.color_attributes.new("tone", "FLOAT_COLOR", "POINT")
        for index, color in enumerate(self.colors):
            layer.data[index].color = color
        mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
        mesh.normals_split_custom_set_from_vertices([_to_blender(normal) for normal in self.normals])
        mesh.materials.append(_material(glow))
        body = bpy.data.objects.new("foliage", mesh)
        bpy.context.scene.collection.objects.link(body)
        return body


def _smooth_path(path: list, radii: list) -> list:
    spine = []
    for index in range(len(path) - 1):
        before, start = path[max(index - 1, 0)], path[index]
        end, after = path[index + 1], path[min(index + 2, len(path) - 1)]
        for step in range(TUBE_STEPS):
            t = step / TUBE_STEPS
            point = 0.5 * (2.0 * start + (end - before) * t + (2.0 * before - 5.0 * start + 4.0 * end - after) * t * t + (3.0 * start - before - 3.0 * end + after) * t ** 3)
            spine.append((point, radii[index] + (radii[index + 1] - radii[index]) * t))
    spine.append((path[-1], radii[-1]))
    return spine


def _with_dome(spine: list) -> list:
    tip, radius = spine[-1]
    along = (tip - spine[-2][0]).normalized()
    cap = [(tip + along * radius * math.sin(turn), max(radius * math.cos(turn), 0.001)) for turn in (0.3, 0.6, 0.9, 1.2, 1.42, 1.57)]
    return spine + cap


def direction(rng: random.Random) -> tuple:
    height = rng.uniform(-0.75, 1.0)
    turn = rng.uniform(0.0, math.tau)
    ring = math.sqrt(1.0 - height * height)
    return (math.cos(turn) * ring, height, math.sin(turn) * ring)


def _to_blender(point) -> tuple:
    return (point[0], -point[2], point[1])


def _material(glow: float) -> bpy.types.Material:
    material = bpy.data.materials.new("foliage")
    material.use_nodes = True
    nodes, links = material.node_tree.nodes, material.node_tree.links
    bsdf = next(node for node in nodes if node.type == "BSDF_PRINCIPLED")
    tone = nodes.new("ShaderNodeVertexColor")
    tone.layer_name = "tone"
    links.new(tone.outputs["Color"], bsdf.inputs["Base Color"])
    links.new(tone.outputs["Color"], bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = glow
    bsdf.inputs["Roughness"].default_value = ROUGHNESS
    return material


BUILDERS = {"crown": _crown, "palm": _palm, "tube": _tube}
