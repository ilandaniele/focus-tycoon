"""Flowers, shrubs and rosettes built petal by petal as single meshes.

{"flora": style, "at": [[x, z], ...], "h": height, "r": size, "colors": [...]}
Points are [x, height, z] in tile units.
"""
import math
import random

import bpy
from mathutils import Vector

import colors
import foliage

STEM = "5E9E4C"
LEAF = "4E9A4F"
GOLDEN_ANGLE = math.pi * (3.0 - math.sqrt(5.0))
UP = Vector((0.0, 1.0, 0.0))
TO_CAMERA = Vector((0.6, 0.5, 0.6)).normalized()
GLOW = 0.3
LENGTH_STEPS = 6
PROFILES = {
    "round": (0.3, 0.68, 0.92, 1.0, 0.86, 0.5, 0.0),
    "point": (0.45, 0.8, 1.0, 0.95, 0.72, 0.38, 0.0),
    "blade": (0.8, 1.0, 1.0, 0.9, 0.7, 0.4, 0.0),
}


def build(part: dict) -> bpy.types.Object:
    rng = random.Random(repr(sorted(part.items(), key=str)))
    mesh = foliage.Mesh()
    for index, at in enumerate(part["at"]):
        color = part["colors"][index % len(part["colors"])]
        height = part.get("h", 0.3) * rng.uniform(0.86, 1.14)
        STYLES[part["flora"]](mesh, part, Vector((at[0], 0.0, at[1])), height, color, rng)
    return mesh.body(GLOW)


def _daisy(mesh, part, foot, height, color, rng) -> None:
    radius, count = part.get("r", 0.09), part.get("petals", 14)
    head = _stalk(mesh, foot, height, rng)
    facing = (TO_CAMERA + UP * 0.55 + _jitter(rng, 0.35)).normalized()
    width = part.get("wide", 0.36)
    for layer, (reach, lift, shade) in enumerate(((1.0, 0.1, 0.92), (0.82, 0.3, 1.06))):
        _whorl(mesh, head, facing, count, radius * reach, width, lift, colors.shade(color, shade), rng, layer * math.pi / count)
    _heart(mesh, head + facing * radius * 0.1, facing, radius * part.get("eye", 0.3), part.get("center", "F5C542"))


def _spike(mesh, part, foot, height, color, rng) -> None:
    radius = part.get("r", 0.05)
    tip = _stalk(mesh, foot, height, rng)
    whorls = 11
    for ring in range(whorls):
        climb = ring / (whorls - 1)
        middle = foot.lerp(tip, 0.42 + 0.58 * climb)
        size = radius * (1.25 - 0.75 * climb)
        for bud in range(7):
            turn = math.tau * bud / 7 + ring * 0.45
            out = (Vector((math.cos(turn), 0.0, math.sin(turn))) + UP * (0.5 + climb * 0.5)).normalized()
            petal(mesh, middle, out, out.cross(UP).cross(out), size, 0.62, 0.2, "round", colors.shade(color, rng.uniform(0.82, 1.18)))


def _globe(mesh, part, foot, height, color, rng) -> None:
    head = _stalk(mesh, foot, height, rng)
    _florets(mesh, head, part.get("r", 0.1), color, 90, rng)


def _shrub(mesh, part, foot, height, color, rng) -> None:
    body = foot + UP * height * 0.48
    _foliage_ball(mesh, body, height * 0.5, rng)
    blooms = part.get("blooms", 11)
    for index in range(blooms):
        lift = 0.97 - 1.15 * index / blooms
        ring = math.sqrt(max(0.0, 1.0 - lift * lift))
        turn = index * GOLDEN_ANGLE + rng.uniform(-0.25, 0.25)
        out = Vector((math.cos(turn) * ring, lift, math.sin(turn) * ring))
        tone = colors.shade(color, rng.uniform(0.9, 1.1))
        spot = body + out * height * 0.5
        if part.get("bloom") == "globe":
            _florets(mesh, spot, part["r"], tone, 46, rng)
        else:
            _rose(mesh, spot, (out + TO_CAMERA * 0.6).normalized(), part["r"], tone, rng)


def _rosette(mesh, part, foot, height, color, rng) -> None:
    _spiral(mesh, foot + UP * height * 0.2, UP, part.get("r", 0.1), part.get("petals", 24), "point", color, part.get("center", color), rng)


def _pad(mesh, part, foot, _height, color, rng) -> None:
    radius, sides = part["r"], 26
    middle = foot + UP * 0.02
    notch = rng.uniform(0.0, math.tau)
    rim = []
    for index in range(sides + 1):
        turn = notch + 0.24 + (math.tau - 0.48) * index / sides
        rim.append(middle + Vector((math.cos(turn), 0.05, math.sin(turn))) * radius * (1.0 + 0.03 * math.sin(turn * 5.0)))
    for index in range(sides):
        tone = colors.shade(color, 0.9 if index % 4 == 0 else 1.05)
        mesh.quad([middle, rim[index], rim[index + 1], middle], UP, tone)


def _stalk(mesh, foot, height, rng) -> Vector:
    lean = _jitter(rng, 0.1)
    lean.y = 0.0
    head = foot + UP * height + lean * height
    bend = foot + UP * height * 0.55 + lean * height * 0.2
    thick = 0.007 + height * 0.012
    mesh.tube([foot, bend, head], [thick * 1.25, thick, thick * 0.85], 0, 0.0, STEM, False)
    for index in range(5):
        turn = math.tau * index / 5 + rng.uniform(-0.5, 0.5)
        out = (Vector((math.cos(turn), 0.0, math.sin(turn))) * 0.55 + UP).normalized()
        petal(mesh, foot, out, out.cross(UP).cross(out), height * rng.uniform(0.42, 0.66), 0.2, -0.45, "blade", colors.shade(LEAF, rng.uniform(0.85, 1.25)))
    return head


def _whorl(mesh, head, facing, count, length, width, lift, color, rng, turned) -> None:
    right, up = _frame(facing)
    for index in range(count):
        turn = turned + math.tau * index / count + rng.uniform(-0.07, 0.07)
        out = (right * math.cos(turn) + up * math.sin(turn) + facing * lift).normalized()
        petal(mesh, head, out, facing, length * rng.uniform(0.9, 1.06), width, -0.18, "round", colors.shade(color, rng.uniform(0.93, 1.07)))


def _spiral(mesh, middle, facing, radius, count, profile, outer, inner, rng) -> None:
    right, up = _frame(facing)
    for index in range(count):
        depth = index / (count - 1)
        turn = index * GOLDEN_ANGLE
        flat = right * math.cos(turn) + up * math.sin(turn)
        out = (flat * (1.0 - depth * 0.8) + facing * (0.18 + 1.1 * depth)).normalized()
        tone = colors.shade(outer if depth < 0.6 else inner, rng.uniform(0.92, 1.05) + 0.12 * depth)
        petal(mesh, middle, out, (facing - flat * 0.5 * depth).normalized(), radius * (1.0 - 0.52 * depth), 0.52, 0.3, profile, tone)


def _rose(mesh, middle, facing, radius, color, rng) -> None:
    _spiral(mesh, middle, facing, radius, 17, "round", color, colors.shade(color, 0.8), rng)


def _florets(mesh, middle, radius, color, count, rng) -> None:
    mesh.ellipsoid(middle, [radius * 0.8] * 3, colors.shade(color, 0.62))
    for index in range(count):
        lift = 1.0 - 1.9 * (index + 0.5) / count
        ring = math.sqrt(max(0.0, 1.0 - lift * lift))
        turn = index * GOLDEN_ANGLE
        out = Vector((math.cos(turn) * ring, lift, math.sin(turn) * ring))
        size = radius * 5.2 / math.sqrt(count) * 0.5
        _whorl(mesh, middle + out * radius * rng.uniform(0.84, 1.0), out, 5, size, 0.8, 0.15, colors.shade(color, 0.88 + 0.2 * lift), rng, rng.uniform(0.0, 1.0))


def _foliage_ball(mesh, middle, radius, rng) -> None:
    mesh.ellipsoid(middle, [radius * 0.78] * 3, colors.shade(LEAF, 0.6))
    for _ in range(420):
        out = Vector(foliage.direction(rng))
        tone = colors.shade(LEAF, 0.82 + 0.24 * out.y + rng.uniform(-0.1, 0.12))
        mesh.leaf(middle + out * radius * rng.uniform(0.8, 1.0), out, radius * rng.uniform(0.24, 0.36), 0.6, tone, rng)


def _heart(mesh, middle, facing, radius, color) -> None:
    mesh.ellipsoid(middle, [radius] * 3, colors.shade(color, 0.72))
    right, up = _frame(facing)
    for index in range(34):
        ring = math.sqrt((index + 0.5) / 34)
        turn = index * GOLDEN_ANGLE
        spot = middle + (right * math.cos(turn) + up * math.sin(turn)) * radius * ring * 0.9 + facing * radius * math.sqrt(1.0 - ring * ring * 0.8)
        mesh.ellipsoid(spot, [radius * 0.15] * 3, colors.shade(color, 0.9 + 0.3 * ring), 4, 6)


def petal(mesh, base, out, normal, length, width, curl, profile, color) -> None:
    """A curved leaf shape: `width` is relative to its length, `curl` bends the tip along the normal."""
    side = out.cross(normal).normalized()
    normal = side.cross(out).normalized()
    if normal.dot(TO_CAMERA) < 0.0 and normal.y < 0.0:
        normal = -normal
    points, normals, tones, faces = [], [], [], []
    for step in range(LENGTH_STEPS + 1):
        t = step / LENGTH_STEPS
        middle = base + out * length * t + normal * length * curl * t * t
        half = side * length * width * 0.5 * PROFILES[profile][step]
        for across in (-1.0, 0.0, 1.0):
            points.append(middle + half * across + normal * length * width * 0.14 * abs(across) * PROFILES[profile][step])
            normals.append((normal + side * across * -0.35 + out * 0.15).normalized())
            tones.append(colors.shade(color, 0.74 + 0.36 * t - (0.07 if across == 0.0 else 0.0)))
        if step:
            row = (step - 1) * 3
            faces += [(row, row + 1, row + 4, row + 3), (row + 1, row + 2, row + 5, row + 4)]
    mesh.shaded(points, faces, normals, tones)


def _frame(facing: Vector) -> tuple:
    right = facing.cross(UP if abs(facing.y) < 0.95 else Vector((1.0, 0.0, 0.0))).normalized()
    return right, right.cross(facing).normalized()


def _jitter(rng: random.Random, amount: float) -> Vector:
    return Vector((rng.uniform(-amount, amount), rng.uniform(-amount, amount), rng.uniform(-amount, amount)))


STYLES = {"daisy": _daisy, "spike": _spike, "globe": _globe, "shrub": _shrub, "rosette": _rosette, "pad": _pad}
