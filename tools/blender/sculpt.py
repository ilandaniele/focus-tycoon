"""Animals modelled from code. Shapes live in sculpts.json: x is the side, y runs from nose (-) to tail (+), z is up.

Parts are fused into one skin unless they are "loose". Each part may be mirrored.
  {"tube": [[x, y, z, half width, half height?], ...], "color": hex or one per point}
  {"ball": [x, y, z, rx, ry, rz], "color": hex}
  {"sheet": [[root points], [tip points]], "thick": size, "color": [root, tip], "rays": darkening}
"paint" recolours the fused skin by area and "curl" turns a part into wool.
"""
import json
import math
import os

import bmesh
import bpy
import numpy as np
from mathutils import Vector, kdtree, noise

import colors

SHAPES_PATH = os.path.join(os.path.dirname(__file__), "sculpts.json")
TONE = "tone"
SIDES = 28
STEPS = 6
DOME = (0.35, 0.7, 1.0, 1.25, 1.45)
SHEET_COLUMNS = 22
SHEET_ROWS = 6
VOXEL_SHARE = 0.012
SMOOTHING = 6
WOOL_SHADE = 0.3


class Clay:
    def __init__(self) -> None:
        self.points, self.faces, self.colors, self.curls = [], [], [], []

    def add(self, points: np.ndarray, faces: list, tones: np.ndarray, curl: float) -> None:
        start = len(self.points)
        self.points.extend(points.tolist())
        self.colors.extend(tones.tolist())
        self.curls.extend([curl] * len(points))
        self.faces.extend([tuple(start + index for index in face) for face in faces])

    def body(self, name: str) -> bpy.types.Object:
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.points, [], self.faces)
        shell = bmesh.new()
        shell.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(shell, faces=shell.faces)
        shell.to_mesh(mesh)
        shell.free()
        body = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(body)
        return body


def build(name: str) -> bpy.types.Object:
    with open(SHAPES_PATH, encoding="utf-8") as handle:
        shape = json.load(handle)[name]
    root = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(root)
    material = _material()
    skin, loose = Clay(), Clay()
    for part in shape["parts"]:
        clay = loose if part.get("loose", False) or "sheet" in part else skin
        for side in (1.0, -1.0) if part.get("mirror", False) else (1.0,):
            _add(clay, part, side)
    for body in (_fused(skin, shape), _painted(loose.body("loose"), np.array(loose.colors))):
        body.data.materials.append(material)
        body.parent = root
    return root


def _add(clay: Clay, part: dict, side: float) -> None:
    if "tube" in part:
        points, faces, tones = _tube(part)
    elif "ball" in part:
        points, faces, tones = _ball(part)
    else:
        points, faces, tones = _sheet(part)
    clay.add(points * np.array([side, 1.0, 1.0]), faces, tones, part.get("curl", 0.0))


def _tube(part: dict) -> tuple:
    rows = np.array([row if len(row) == 5 else [*row, row[3]] for row in part["tube"]], dtype=float)
    tones = _tones(part["color"], len(rows))
    path = _with_domes(_smooth(np.concatenate([rows, tones], axis=1)))
    points, shades = [], []
    turns = np.linspace(0.0, math.tau, SIDES, endpoint=False)
    for index, row in enumerate(path):
        along = Vector(path[min(index + 1, len(path) - 1)][:3] - path[max(index - 1, 0)][:3]).normalized()
        across = Vector((1.0, 0.0, 0.0))
        across = (across - along * across.dot(along)).normalized()
        upward = along.cross(across)
        for turn in turns:
            points.append(row[:3] + np.array(across) * math.cos(turn) * row[3] + np.array(upward) * math.sin(turn) * row[4])
            shades.append(row[5:])
    faces = _strip(len(path), SIDES)
    faces += [tuple(range(SIDES)), tuple(range((len(path) - 1) * SIDES, len(path) * SIDES))]
    return np.array(points), faces, np.array(shades)


def _smooth(rows: np.ndarray) -> np.ndarray:
    path = []
    for index in range(len(rows) - 1):
        start, end = rows[index], rows[index + 1]
        before, after = rows[max(index - 1, 0)], rows[min(index + 2, len(rows) - 1)]
        for step in range(STEPS):
            t = step / STEPS
            path.append(0.5 * (2.0 * start + (end - before) * t + (2.0 * before - 5.0 * start + 4.0 * end - after) * t * t + (3.0 * start - before - 3.0 * end + after) * t ** 3))
    path.append(rows[-1])
    path = np.array(path)
    path[:, 3:] = np.maximum(path[:, 3:], 0.0)
    return path


def _with_domes(path: np.ndarray) -> np.ndarray:
    return np.array(_dome(path[0], path[1])[::-1] + list(path) + _dome(path[-1], path[-2]))


def _dome(tip: np.ndarray, inside: np.ndarray) -> list:
    out = tip[:3] - inside[:3]
    out = out / np.linalg.norm(out)
    reach = min(tip[3], tip[4])
    rows = []
    for turn in DOME:
        row = tip.copy()
        row[:3] += out * reach * math.sin(turn)
        row[3:5] *= math.cos(turn)
        rows.append(row)
    return rows


def _ball(part: dict) -> tuple:
    middle, radii = np.array(part["ball"][:3]), np.array(part["ball"][3:])
    rings = SIDES // 2
    polar = np.linspace(0.04, math.pi - 0.04, rings)
    turns = np.linspace(0.0, math.tau, SIDES, endpoint=False)
    units = np.array([[math.sin(p) * math.cos(t), math.sin(p) * math.sin(t), math.cos(p)] for p in polar for t in turns])
    faces = _strip(rings, SIDES) + [tuple(range(SIDES)), tuple(range((rings - 1) * SIDES, rings * SIDES))]
    return middle + units * radii, faces, np.repeat(_tones(part["color"], 1), len(units), axis=0)


def _sheet(part: dict) -> tuple:
    root, tip = (_resampled(np.array(edge, dtype=float)) for edge in part["sheet"])
    tones = _tones(part["color"], 2)
    middle = root.mean(axis=0) - tip.mean(axis=0)
    normal = np.cross(root[-1] - root[0], middle)
    normal = normal / np.linalg.norm(normal) * part.get("thick", 0.012)
    points, shades = [], []
    for face in (1.0, -1.0):
        for row in range(SHEET_ROWS):
            far = row / (SHEET_ROWS - 1)
            for column in range(SHEET_COLUMNS):
                edge = 1.0 - abs(2.0 * column / (SHEET_COLUMNS - 1) - 1.0) ** 6
                points.append(root[column] * (1.0 - far) + tip[column] * far + normal * face * (1.0 - 0.8 * far) * (0.2 + 0.8 * edge))
                ray = 1.0 - part.get("rays", 0.0) * (column % 2)
                shades.append((tones[0] * (1.0 - far ** 2) + tones[1] * far ** 2) * ray)
    return np.array(points), _shell(), np.array(shades)


def _shell() -> list:
    """Two grids, front and back, closed along the border."""
    back = SHEET_ROWS * SHEET_COLUMNS
    faces = []
    for row in range(SHEET_ROWS - 1):
        for column in range(SHEET_COLUMNS - 1):
            corner = row * SHEET_COLUMNS + column
            quad = (corner, corner + 1, corner + SHEET_COLUMNS + 1, corner + SHEET_COLUMNS)
            faces += [quad, tuple(back + index for index in reversed(quad))]
    border = list(range(SHEET_COLUMNS))
    border += [row * SHEET_COLUMNS + SHEET_COLUMNS - 1 for row in range(1, SHEET_ROWS)]
    border += [back - 1 - column for column in range(1, SHEET_COLUMNS)]
    border += [row * SHEET_COLUMNS for row in range(SHEET_ROWS - 2, 0, -1)]
    for index, spot in enumerate(border):
        after = border[(index + 1) % len(border)]
        faces.append((after, spot, back + spot, back + after))
    return faces


def _resampled(edge: np.ndarray) -> np.ndarray:
    path = _smooth(np.concatenate([edge, np.zeros_like(edge)], axis=1))[:, :3] if len(edge) > 2 else edge
    lengths = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    spots = np.linspace(0.0, lengths[-1], SHEET_COLUMNS)
    return np.stack([np.interp(spots, lengths, path[:, axis]) for axis in range(3)], axis=1)


def _strip(rings: int, sides: int) -> list:
    faces = []
    for ring in range(rings - 1):
        for step in range(sides):
            after = (step + 1) % sides
            faces.append((ring * sides + step, ring * sides + after, (ring + 1) * sides + after, (ring + 1) * sides + step))
    return faces


def _tones(color, count: int) -> np.ndarray:
    chosen = color if isinstance(color, list) else [color] * count
    return np.array([colors.linear(tone) for tone in chosen])


def _fused(clay: Clay, shape: dict) -> bpy.types.Object:
    body = clay.body("skin")
    source = np.array(clay.points)
    voxel = float((source.max(axis=0) - source.min(axis=0)).max()) * shape.get("voxel", VOXEL_SHARE)
    remesh = body.modifiers.new("fuse", "REMESH")
    remesh.mode = "VOXEL"
    remesh.voxel_size = voxel
    smooth = body.modifiers.new("smooth", "SMOOTH")
    smooth.iterations = shape.get("smoothing", SMOOTHING)
    mesh = bpy.data.meshes.new_from_object(body.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    body.modifiers.clear()
    body.data = mesh
    nearest = kdtree.KDTree(len(source))
    for index, point in enumerate(source):
        nearest.insert(point, index)
    nearest.balance()
    owners = [nearest.find(vertex.co)[1] for vertex in mesh.vertices]
    tones = _blended(mesh, np.array(clay.colors)[owners], shape.get("blend", 1))
    tones = _curled(mesh, np.array(clay.curls)[owners], tones)
    return _painted(body, _repainted(mesh, tones, shape.get("paint", [])))


def _blended(mesh: bpy.types.Mesh, tones: np.ndarray, rounds: int) -> np.ndarray:
    ends = np.array([edge.vertices[:] for edge in mesh.edges])
    for _round in range(rounds):
        total, count = tones.copy(), np.ones((len(tones), 1))
        for here, there in ((0, 1), (1, 0)):
            np.add.at(total, ends[:, here], tones[ends[:, there]])
            np.add.at(count, ends[:, here], 1.0)
        tones = total / count
    return tones


def _curled(mesh: bpy.types.Mesh, curls: np.ndarray, tones: np.ndarray) -> np.ndarray:
    """Curl is the size of a lock of wool; each lock swells and the gaps between them darken."""
    shifts = []
    for index, vertex in enumerate(mesh.vertices):
        if curls[index] == 0.0:
            continue
        near = min(noise.voronoi(vertex.co / curls[index])[0][0], 1.0)
        shifts.append((vertex, vertex.normal * curls[index] * 0.55 * (0.5 - near)))
        tones[index, :3] *= 1.0 - WOOL_SHADE * near ** 2
    for vertex, shift in shifts:
        vertex.co += shift
    return tones


def _repainted(mesh: bpy.types.Mesh, tones: np.ndarray, coats: list) -> np.ndarray:
    points = np.array([vertex.co for vertex in mesh.vertices])
    for coat in coats:
        mask = _mask(points, coat)[:, None]
        tones = tones * (1.0 - mask) + np.array(colors.linear(coat["color"])) * mask
    return tones


def _mask(points: np.ndarray, coat: dict) -> np.ndarray:
    """Areas combine by product. "y" bands may lean with height; "ball" is mirrored to both sides."""
    soft = coat.get("soft", 0.02)
    mask = np.full(len(points), float(coat.get("strength", 1.0)))
    along = points[:, 1] + coat.get("lean", 0.0) * points[:, 2] + coat.get("bow", 0.0) * points[:, 2] ** 2
    for key, values in (("x", np.abs(points[:, 0])), ("y", along), ("z", points[:, 2])):
        if key in coat:
            mask *= _step(values - coat[key][0], soft) * _step(coat[key][1] - values, soft)
    if "ball" in coat:
        offset = (points * np.array([0.0, 1.0, 1.0]) + np.abs(points) * np.array([1.0, 0.0, 0.0]) - coat["ball"][:3]) / coat["ball"][3:]
        mask *= _step((1.0 - np.linalg.norm(offset, axis=1)) * min(coat["ball"][3:]), soft)
    if "spots" in coat:
        size, share = coat["spots"]
        near = np.array([noise.voronoi(Vector(point) / size)[0][0] for point in points])
        mask *= _step((share - near) * size, soft)
    return mask


def _step(values: np.ndarray, soft: float) -> np.ndarray:
    return np.clip(values / soft + 0.5, 0.0, 1.0)


def _painted(body: bpy.types.Object, tones: np.ndarray) -> bpy.types.Object:
    """Strands of fur can only read colours stored as bytes per face corner."""
    corners = np.empty(len(body.data.loops), dtype=np.int32)
    body.data.loops.foreach_get("vertex_index", corners)
    layer = body.data.color_attributes.new(TONE, "BYTE_COLOR", "CORNER")
    layer.data.foreach_set("color", np.clip(tones, 0.0, 1.0)[corners].astype(np.float32).ravel())
    return body


def _material() -> bpy.types.Material:
    material = bpy.data.materials.new("skin")
    material.use_nodes = True
    nodes = material.node_tree.nodes
    tone = nodes.new("ShaderNodeVertexColor")
    tone.layer_name = TONE
    bsdf = next(node for node in nodes if node.type == "BSDF_PRINCIPLED")
    material.node_tree.links.new(tone.outputs["Color"], bsdf.inputs["Base Color"])
    return material
