"""Finds legs in a mesh and moves them with two-bone inverse kinematics in the Y-Z plane."""
import math

import numpy as np

import skeleton

FOOT_SLICE = 0.07
CENTRE_GAP = 0.12
ANKLE = 0.14
REACH = 0.995


class Leg:
    def __init__(self, name: str, pivot: np.ndarray, knee: np.ndarray, ankle: np.ndarray, bend: float) -> None:
        self.name = name
        self.pivot = pivot
        self.knee = knee
        self.ankle = ankle
        self.thigh = float(np.linalg.norm((knee - pivot)[1:]))
        self.shin = float(np.linalg.norm((ankle - knee)[1:]))
        self.bend = bend

    @property
    def length(self) -> float:
        return float(self.pivot[2] - self.ankle[2])

    def turns(self, step: float, lift: float, body: tuple, toe: float) -> dict:
        target = self.ankle[1:] + np.array([step - body[0], lift - body[1]]) - self.pivot[1:]
        reach = min(float(np.linalg.norm(target)), (self.thigh + self.shin) * REACH)
        reach = max(reach, abs(self.thigh - self.shin) * 1.02 + 1e-4)
        cosine = (self.thigh ** 2 + reach ** 2 - self.shin ** 2) / (2.0 * self.thigh * reach)
        heading = _angle(target)
        thigh_angle = heading + self.bend * math.acos(max(-1.0, min(1.0, cosine)))
        knee = np.array([math.cos(thigh_angle), math.sin(thigh_angle)]) * self.thigh
        shin_angle = _angle(target / np.linalg.norm(target) * reach - knee)
        thigh = _short(thigh_angle - _angle((self.knee - self.pivot)[1:]))
        shin = _short(shin_angle - _angle((self.ankle - self.knee)[1:]))
        return {
            self.name + "_thigh": (thigh, 0.0, 0.0),
            self.name + "_shin": (_short(shin - thigh), 0.0, 0.0),
            self.name + "_foot": (_short(toe - shin), 0.0, 0.0),
        }


def feet(rig: skeleton.Skeleton, pairs: int) -> list:
    """Ground contacts as (side, centre), front pair first."""
    points = rig.points
    middle = (rig.low[0] + rig.high[0]) / 2.0
    grounded = points[:, 2] < rig.low[2] + rig.size[2] * FOOT_SLICE
    found = []
    for side in (-1.0, 1.0):
        spots = points[grounded & (side * (points[:, 0] - middle) > rig.size[0] * CENTRE_GAP / 2.0)]
        groups = [spots] if pairs == 1 else _halves(spots)
        found.append([group.mean(axis=0) for group in groups])
    return [(side, found[index][pair]) for pair in range(pairs) for index, side in enumerate("LR")]


def add_leg(rig: skeleton.Skeleton, name: str, foot: np.ndarray, belly: float, pivot_z: float, radius: float, bend: float) -> Leg:
    points = rig.points
    middle = (rig.low[0] + rig.high[0]) / 2.0
    side = np.sign(foot[0] - middle)
    near = side * (points[:, 0] - middle) > 0.0
    column = near & (np.abs(points[:, 1] - foot[1]) < radius)

    def centre(height: float) -> np.ndarray:
        band = column & (np.abs(points[:, 2] - height) < belly * 0.16)
        spot = points[band].mean(axis=0) if band.any() else foot
        return np.array([spot[0], spot[1], height])

    top = centre(belly * 0.95)
    pivot = np.array([top[0], top[1], pivot_z])
    knee = centre(pivot_z * 0.5)
    ankle = centre(max(pivot_z * ANKLE, 0.004))
    along, out = (ankle - pivot)[1:], (knee - pivot)[1:]
    offset = along[0] * out[1] - along[1] * out[0]
    if abs(offset) > 0.03 * np.linalg.norm(ankle - pivot) ** 2:
        bend = float(np.sign(offset))
    leg = Leg(name, pivot, knee, ankle, bend)
    rig.bone(name + "_thigh", tuple(pivot))
    rig.bone(name + "_shin", tuple(knee), name + "_thigh")
    rig.bone(name + "_foot", tuple(ankle), name + "_shin")
    height = points[:, 2]
    axis = np.interp(height, [ankle[2], knee[2], pivot[2]], [ankle[1], knee[1], pivot[1]])
    around = 1.0 - skeleton.ramp(np.abs(points[:, 1] - axis), radius * 0.7, radius)
    across = skeleton.ramp(side * (points[:, 0] - middle), 0.0, max(abs(foot[0] - middle) * 0.6, 1e-4))
    below = 1.0 - skeleton.ramp(height, belly * 0.85, pivot_z * 1.05)
    lower = 1.0 - skeleton.ramp(height, knee[2] * 0.85, knee[2] * 1.15)
    tip = 1.0 - skeleton.ramp(height, ankle[2] * 0.8, ankle[2] * 1.3)
    rig.split(around * across * below, [
        (name + "_thigh", 1.0 - lower),
        (name + "_shin", lower * (1.0 - tip)),
        (name + "_foot", lower * tip),
    ])
    return leg


def step(phase: float, stride: float, lift: float, duty: float) -> tuple:
    """Foot path over one cycle: planted and sliding back, then swinging forward. Forward is -Y."""
    phase %= 1.0
    if phase < duty:
        return stride * (phase / duty - 0.5), 0.0, 0.0
    swing = (phase - duty) / (1.0 - duty)
    eased = swing * swing * (3.0 - 2.0 * swing)
    return stride * (0.5 - eased), lift * math.sin(math.pi * swing), 0.5 * math.sin(math.pi * swing) * (1.0 - swing)


def _halves(spots: np.ndarray) -> list:
    front, back = spots[:, 1].min(), spots[:, 1].max()
    for _round in range(12):
        ahead = np.abs(spots[:, 1] - front) <= np.abs(spots[:, 1] - back)
        front, back = spots[ahead][:, 1].mean(), spots[~ahead][:, 1].mean()
    return [spots[ahead], spots[~ahead]]


def _angle(vector: np.ndarray) -> float:
    return math.atan2(vector[1], vector[0])


def _short(angle: float) -> float:
    return (angle + math.pi) % (2.0 * math.pi) - math.pi
