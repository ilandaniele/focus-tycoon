"""Builds an armature for a model that ships without one. Models face -Y, Z is up."""
import math

import bpy
import numpy as np
from mathutils import Matrix, Vector

BONE_LENGTH = 0.05
ROOT = "body"


class Skeleton:
    def __init__(self, bodies: list) -> None:
        self.bodies = bodies
        self.points = np.concatenate([_coordinates(body) for body in bodies])
        self.low = self.points.min(axis=0)
        self.high = self.points.max(axis=0)
        self.size = self.high - self.low
        self.free = np.ones(len(self.points))
        self.weights = {}
        self.bones = []
        self.armature = None

    def bone(self, name: str, head: tuple, parent: str = ROOT) -> None:
        self.bones.append((name, Vector(head), None if name == ROOT else parent))

    def claim(self, chain: list) -> None:
        """Each (bone, mask) takes its share of the weight that is still unassigned."""
        for name, mask in chain:
            share = self.free * np.clip(mask, 0.0, 1.0)
            self.weights[name] = self.weights.get(name, 0.0) + share
            self.free = self.free - share

    def split(self, area: np.ndarray, chain: list) -> None:
        """Shares an area among bones whose masks add up to one."""
        taken = self.free * np.clip(area, 0.0, 1.0)
        for name, mask in chain:
            self.weights[name] = self.weights.get(name, 0.0) + taken * mask
        self.free = self.free - taken

    def bind(self) -> bpy.types.Object:
        self.weights[ROOT] = self.weights.get(ROOT, 0.0) + self.free
        data = bpy.data.armatures.new("rig")
        self.armature = bpy.data.objects.new("rig", data)
        bpy.context.scene.collection.objects.link(self.armature)
        bpy.context.view_layer.objects.active = self.armature
        bpy.ops.object.mode_set(mode="EDIT")
        for name, head, parent in self.bones:
            bone = data.edit_bones.new(name)
            bone.head = head
            bone.tail = head + Vector((0.0, BONE_LENGTH, 0.0))
            bone.roll = 0.0
            if parent is not None:
                bone.parent = data.edit_bones[parent]
                bone.inherit_scale = "NONE"
        bpy.ops.object.mode_set(mode="OBJECT")
        self._skin()
        for bone in self.armature.pose.bones:
            bone.rotation_mode = "XYZ"
        return self.armature

    def _skin(self) -> None:
        start = 0
        for body in self.bodies:
            count = len(body.data.vertices)
            for name, weights in self.weights.items():
                group = body.vertex_groups.new(name=name)
                for index in np.nonzero(weights[start:start + count] > 0.001)[0]:
                    group.add([int(index)], float(weights[start + index]), "REPLACE")
            start += count
            body.parent = self.armature
            body.matrix_parent_inverse = Matrix.Identity(4)
            body.modifiers.new("rig", "ARMATURE").object = self.armature

    def pose(self, turns: dict, moves: dict, scales: dict) -> None:
        for bone in self.armature.pose.bones:
            bone.rotation_euler = turns.get(bone.name, (0.0, 0.0, 0.0))
            bone.location = moves.get(bone.name, (0.0, 0.0, 0.0))
            bone.scale = scales.get(bone.name, (1.0, 1.0, 1.0))
        bpy.context.view_layer.update()


def normalized(bodies: list, spec: dict) -> None:
    """Bakes every transform so the model stands on the origin at its final size, facing -Y."""
    turn = Matrix.Rotation(math.radians(spec.get("yaw", 0.0)), 4, "Z") @ Matrix.Rotation(math.radians(spec.get("pitch", 0.0)), 4, "X")
    for body in bodies:
        body.data.transform(turn @ body.matrix_world)
        body.parent = None
        body.matrix_world = Matrix.Identity(4)
    points = np.concatenate([_coordinates(body) for body in bodies])
    low, high = points.min(axis=0), points.max(axis=0)
    extent = high - low
    scale = spec["height"] / extent[2] if "height" in spec else spec["size"] / extent.max()
    center = (low + high) / 2.0
    placed = Matrix.Scale(scale, 4) @ Matrix.Translation((-center[0], -center[1], -low[2]))
    for body in bodies:
        body.data.transform(placed)


def ramp(values: np.ndarray, start: float, end: float) -> np.ndarray:
    share = np.clip((values - start) / (end - start), 0.0, 1.0)
    return share * share * (3.0 - 2.0 * share)


def _coordinates(body: bpy.types.Object) -> np.ndarray:
    flat = np.empty(len(body.data.vertices) * 3)
    body.data.vertices.foreach_get("co", flat)
    return flat.reshape(-1, 3)
