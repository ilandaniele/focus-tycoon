"""Body plans for models without animation: each one builds its skeleton and poses it for an action."""
import math

import numpy as np

import limbs
from skeleton import ROOT, Skeleton, ramp

FULL = 2.0 * math.pi
NO_POSE = ({}, {}, {})


def wave(phase: float, offset: float = 0.0) -> float:
    return math.sin(FULL * (phase + offset))


class Plan:
    """stride is the ground covered in one walk cycle, in world units; zero when feet do not set the pace."""
    stride = 0.0

    def __init__(self, rig: Skeleton, spec: dict) -> None:
        self.rig = rig
        self.spec = spec
        rig.bone(ROOT, (0.0, 0.0, rig.size[2] * 0.5))
        self.build()
        rig.bind()

    def build(self) -> None:
        raise NotImplementedError

    def poses(self, action: str, phase: float) -> tuple:
        raise NotImplementedError

    def show(self, action: str, phase: float) -> None:
        self.rig.pose(*self.poses(action, phase))


class Walker(Plan):
    """Shared by four-legged and two-legged animals: legs, neck and head, and a tail."""
    pairs = 2
    phases = {}
    duty = 0.62
    gait = {"stride": 0.62, "lift": 0.16, "bob": 0.02, "roll": 1.5, "pivot": 0.4}

    def build(self) -> None:
        rig, points = self.rig, self.rig.points
        self.tune = {**self.gait, **self.spec}
        contacts = limbs.feet(rig, self.pairs)
        self.front = min(foot[1] for _side, foot in contacts)
        self.rear = max(foot[1] for _side, foot in contacts)
        self.span = max(self.rear - self.front, rig.size[1] * 0.25)
        belly, back = self._trunk()
        self.belly = belly * self.tune.get("belly", 1.0)
        self.back = back
        pivot = self.belly + (back - self.belly) * self.tune["pivot"]
        radius = self.span * (0.42 if self.pairs == 2 else 0.8)
        names = ["front", "hind"] if self.pairs == 2 else ["hind"]
        self.legs = []
        for index, (side, foot) in enumerate(contacts):
            name = names[index // 2] + side
            bend = -1.0 if name.startswith("front") else 1.0
            self.legs.append(limbs.add_leg(rig, name, foot, self.belly, pivot, radius, bend))
        self._add_head(points)
        self._add_tail(points)
        leg = min(leg.length for leg in self.legs)
        self.step = leg * self.tune["stride"]
        self.lift = leg * self.tune["lift"]
        self.stride = self.step / self.duty

    def _trunk(self) -> tuple:
        points = self.rig.points
        centre = np.abs(points[:, 0]) < self.rig.size[0] * 0.18
        margin = self.span * (0.2 if self.pairs == 2 else -0.1)
        between = centre & (points[:, 1] > self.front + margin) & (points[:, 1] < self.rear - margin)
        heights = points[between][:, 2] if between.sum() > 3 else points[centre][:, 2]
        return max(float(heights.min()), self.rig.size[2] * 0.08), float(heights.max())

    def _add_head(self, points: np.ndarray) -> None:
        rig = self.rig
        chest = float(self.tune.get("chest", 0.0)) * self.span + self.front
        shoulder = np.array([0.0, chest, self.belly + (self.back - self.belly) * self.tune.get("shoulder", 0.65)])
        muzzle = points[points[:, 1] < rig.low[1] + rig.size[1] * 0.06].mean(axis=0)
        muzzle[0] = 0.0
        reach = muzzle - shoulder
        self.neck_length = float(np.linalg.norm(reach))
        reach = reach / self.neck_length
        nape = shoulder + reach * self.neck_length * 0.5
        rig.bone("neck", tuple(shoulder))
        rig.bone("head", tuple(nape), "neck")
        along = (points - shoulder) @ reach / self.neck_length
        ahead = 1.0 - ramp(points[:, 1], chest - self.span * 0.05, chest + self.span * 0.18)
        head = ramp(along, 0.35, 0.65)
        rig.split(ramp(along, -0.05, 0.4) * np.maximum(ahead, ramp(points[:, 2], self.back * 1.05, self.back * 1.2) * ahead), [("neck", 1.0 - head), ("head", head)])
        down = math.asin(max(-1.0, min(1.0, reach[2])))
        self.muzzle, self.shoulder, self.pitch = muzzle, shoulder, down

    def _add_tail(self, points: np.ndarray) -> None:
        rig = self.rig
        base = self.rear + self.span * self.tune.get("tail", 0.22)
        self.has_tail = rig.high[1] > base + self.span * 0.05
        if not self.has_tail:
            return
        behind = points[:, 1] > base
        root = points[behind & (points[:, 1] < base + self.span * 0.15)]
        height = float(root[:, 2].mean()) if len(root) else self.back
        length = rig.high[1] - base
        previous = ROOT
        for index in range(3):
            name = "tail%d" % index
            rig.bone(name, (0.0, base + length * index / 3.0, height), previous)
            previous = name
        far = (points[:, 1] - base) / length
        second, third = ramp(far, 0.2, 0.45), ramp(far, 0.55, 0.8)
        rig.split(ramp(far, 0.0, 0.25), [("tail0", 1.0 - second), ("tail1", second * (1.0 - third)), ("tail2", second * third)])

    def poses(self, action: str, phase: float) -> tuple:
        turns, moves, scales = {}, {}, {}
        getattr(self, "_" + action)(phase, turns, moves, scales)
        return turns, moves, scales

    def _swish(self, turns: dict, phase: float, degrees: float) -> None:
        for index in range(3 if self.has_tail else 0):
            turns["tail%d" % index] = (0.0, 0.0, math.radians(degrees) * wave(phase, -0.12 * index))

    def _plant(self, turns: dict, drop: tuple) -> None:
        for leg in self.legs:
            turns.update(leg.turns(0.0, 0.0, drop, 0.0))

    def _idle(self, phase: float, turns: dict, moves: dict, scales: dict) -> None:
        breath = 1.0 + 0.018 * wave(phase)
        scales[ROOT] = (breath, 1.0, breath)
        turns["neck"] = (math.radians(2.0) * wave(phase, 0.1), 0.0, math.radians(3.0) * wave(phase))
        turns["head"] = (math.radians(1.5) * wave(phase, 0.3), 0.0, math.radians(7.0) * wave(phase, -0.05))
        self._swish(turns, phase, 9.0)

    def _walk(self, phase: float, turns: dict, moves: dict, scales: dict) -> None:
        leg = self.legs[0].length
        rise = leg * self.tune["bob"] * (math.cos(2.0 * FULL * phase) - 1.6)
        moves[ROOT] = (0.0, 0.0, rise)
        turns[ROOT] = (0.0, math.radians(self.tune["roll"]) * wave(phase), math.radians(1.5) * wave(phase, 0.25))
        for part in self.legs:
            step, lift, toe = limbs.step(phase + self.phases[part.name], self.step, self.lift, self.duty)
            turns.update(part.turns(step, lift, (0.0, rise), toe))
        self._nod(phase, turns)
        self._swish(turns, phase, 11.0)

    def _nod(self, phase: float, turns: dict) -> None:
        turns["neck"] = (math.radians(2.5) * math.cos(2.0 * FULL * phase), 0.0, 0.0)
        turns["head"] = (-math.radians(2.0) * math.cos(2.0 * FULL * phase), 0.0, -math.radians(1.5) * wave(phase, 0.25))

    def _eat(self, phase: float, turns: dict, moves: dict, scales: dict) -> None:
        down = ramp(np.array(phase), 0.0, 0.3) * (1.0 - ramp(np.array(phase), 0.74, 1.0))
        bite = 0.06 * math.sin(FULL * 3.0 * phase) * down
        lowest = math.asin(max(-1.0, min(1.0, (self.rig.size[2] * 0.06 - self.shoulder[2]) / self.neck_length)))
        lean = min(max(self.pitch - lowest, 0.0), math.radians(self.tune.get("graze", 62.0)))
        turns["neck"] = (lean * 0.72 * down + bite, 0.0, 0.0)
        turns["head"] = (lean * 0.28 * down - bite * 1.6, 0.0, 0.0)
        drop = (0.0, -self.legs[0].length * 0.05 * float(down))
        moves[ROOT] = (0.0, drop[0], drop[1])
        self._plant(turns, drop)
        self._swish(turns, phase, 9.0)


class Quadruped(Walker):
    phases = {"hindL": 0.0, "frontL": 0.25, "hindR": 0.5, "frontR": 0.75}


class Trotter(Walker):
    """Short quick legs move in diagonal pairs."""
    phases = {"hindL": 0.0, "frontR": 0.05, "hindR": 0.5, "frontL": 0.55}
    duty = 0.55


class Bird(Walker):
    pairs = 1
    phases = {"hindL": 0.0, "hindR": 0.5}
    gait = {"stride": 0.8, "lift": 0.25, "bob": 0.03, "roll": 5.0, "pivot": 0.2, "shoulder": 0.7, "graze": 75.0, "chest": -0.1}

    def _nod(self, phase: float, turns: dict) -> None:
        thrust = math.radians(self.tune.get("nod", 9.0)) * math.sin(2.0 * FULL * phase)
        turns["neck"] = (thrust, -math.radians(self.tune["roll"]) * 0.8 * wave(phase), 0.0)
        turns["head"] = (-thrust, 0.0, 0.0)


class Hopper(Walker):
    """Both hind legs push together, the body stretches in the air and folds on landing."""
    phases = {"hindL": 0.0, "hindR": 0.0, "frontL": 0.0, "frontR": 0.0}
    gait = {**Walker.gait, "stride": 0.9, "lift": 0.3, "pivot": 0.35, "leap": 0.24, "tilt": 11.0}

    def build(self) -> None:
        super().build()
        self.leap = self.rig.size[1] * self.tune["leap"]
        self.stride = self.rig.size[1] * self.tune.get("jump", 0.95)

    def _walk(self, phase: float, turns: dict, moves: dict, scales: dict) -> None:
        air = max(0.0, math.sin(math.pi * min(max((phase - 0.12) / 0.66, 0.0), 1.0)))
        crouch = max(0.0, math.cos(FULL * (phase - 0.0))) ** 3
        moves[ROOT] = (0.0, 0.0, self.leap * air - self.legs[0].length * 0.1 * crouch)
        tilt = math.radians(self.tune["tilt"]) * wave(phase, -0.12) * air
        turns[ROOT] = (-tilt, 0.0, 0.0)
        reach = math.cos(math.pi * min(max((phase - 0.1) / 0.7, 0.0), 1.0))
        for leg in self.legs:
            ahead = -1.0 if leg.name.startswith("front") else 1.0
            swing = ahead * (0.55 * air * reach + 0.15 * air)
            fold = 0.5 * air * (1.0 - abs(reach))
            turns[leg.name + "_thigh"] = (swing, 0.0, 0.0)
            turns[leg.name + "_shin"] = (fold * leg.bend * -1.0, 0.0, 0.0)
        turns["neck"] = (tilt * 0.7, 0.0, 0.0)
        turns["tail0"] = (math.radians(12.0) * air * reach, 0.0, 0.0)
        turns["tail1"] = (math.radians(14.0) * air * reach, 0.0, 0.0)


class Swimmer(Plan):
    """A wave runs from head to tail: up and down for mammals, sideways for fish."""
    links = 7

    def build(self) -> None:
        rig = self.rig
        height = rig.size[2] * self.spec.get("axis", 0.4)
        base = self.spec.get("stiff", 0.35)
        start, length = rig.low[1] + rig.size[1] * base, rig.size[1] * (1.0 - base)
        far = np.clip((rig.points[:, 1] - start) / length, 0.0, 1.0) * self.links
        previous = ROOT
        chain = []
        for index in range(self.links):
            name = "spine%d" % index
            rig.bone(name, (0.0, start + length * index / self.links, height), previous)
            begins = ramp(far, index - 0.5, index + 0.5) if index else ramp(far, 0.0, 0.5)
            ends = ramp(far, index + 0.5, index + 1.5) if index < self.links - 1 else 0.0
            chain.append((name, begins - ends))
            previous = name
        fins = self.spec.get("fins")
        if fins:
            self._add_fins(fins)
        rig.split(np.ones(len(rig.points)), chain)

    def _add_fins(self, fins: dict) -> None:
        rig = self.rig
        points = rig.points
        root = rig.size[0] * fins["root"]
        spots = (points[:, 1] > rig.low[1] + rig.size[1] * fins["from"]) & (points[:, 1] < rig.low[1] + rig.size[1] * fins["to"])
        for name, side in (("finL", -1.0), ("finR", 1.0)):
            area = spots * ramp(side * points[:, 0], root, root * 1.6)
            chosen = points[area > 0.5]
            centre = chosen.mean(axis=0) if len(chosen) else rig.points.mean(axis=0)
            rig.bone(name, (side * root, centre[1], centre[2]))
            rig.split(area, [(name, 1.0)])

    def poses(self, action: str, phase: float) -> tuple:
        strong = 1.0 if action == "walk" else 0.4
        bend = math.radians(self.spec.get("bend", 9.0)) * strong
        turns = {}
        for index in range(self.links):
            angle = bend * (0.35 + index / self.links) * wave(phase, -0.09 * index)
            turns["spine%d" % index] = (0.0, 0.0, angle) if self.spec.get("sideways", False) else (angle, 0.0, 0.0)
        if self.spec.get("sideways", False):
            turns[ROOT] = (0.0, 0.0, -bend * 0.6 * wave(phase, 0.15))
        else:
            turns[ROOT] = (-bend * 0.6 * wave(phase, 0.15), 0.0, 0.0)
        flap = math.radians(self.spec.get("flap", 16.0)) * strong
        if self.spec.get("fins"):
            turns["finL"] = (0.0, flap * wave(phase), flap * wave(phase, 0.25))
            turns["finR"] = (0.0, -flap * wave(phase), -flap * wave(phase, 0.25))
        return turns, {}, {}


class Winged(Plan):
    """Two wings beat around the body."""

    def build(self) -> None:
        rig = self.rig
        points = rig.points
        root = rig.size[0] * self.spec.get("root", 0.06)
        height = rig.low[2] + rig.size[2] * self.spec.get("axis", 0.4)
        inside = (points[:, 1] > rig.low[1] + rig.size[1] * self.spec.get("from", 0.0)) & (points[:, 1] < rig.low[1] + rig.size[1] * self.spec.get("to", 1.0))
        above = points[:, 2] > rig.low[2] + rig.size[2] * self.spec.get("above", 0.0)
        for name, side in (("wingL", -1.0), ("wingR", 1.0)):
            rig.bone(name, (side * root * 0.5, 0.0, height))
            rig.split(inside * above * ramp(side * points[:, 0], root * 0.6, root * 1.3), [(name, 1.0)])

    def poses(self, action: str, phase: float) -> tuple:
        beats = self.spec.get("beats", 2)
        low, high = self.spec.get("flap", [-35.0, 30.0])
        angle = math.radians(low + (high - low) * (0.5 + 0.5 * wave(phase * beats)))
        lift = -self.rig.size[2] * 0.05 * wave(phase * beats, 0.1)
        return {"wingL": (0.0, angle, 0.0), "wingR": (0.0, -angle, 0.0)}, {ROOT: (0.0, 0.0, lift)}, {}


class Crawler(Plan):
    """Legs out to the sides, moved in alternating groups, with a spine that bends in slow lizards."""

    def build(self) -> None:
        rig = self.rig
        points = rig.points
        self.rows = self.spec.get("rows", 3)
        near = rig.low[1] + rig.size[1] * self.spec.get("from", 0.15)
        far = rig.low[1] + rig.size[1] * self.spec.get("to", 0.75)
        root = rig.size[0] * self.spec.get("root", 0.16)
        height = rig.size[2] * self.spec.get("axis", 0.35)
        top = 1.0 - ramp(points[:, 2], rig.size[2] * self.spec.get("top", 1.0), rig.size[2] * (self.spec.get("top", 1.0) + 0.1))
        slot = np.clip((points[:, 1] - near) / (far - near) * self.rows, -1.0, self.rows + 1.0)
        for row in range(self.rows):
            share = ramp(slot, row - 0.15, row + 0.15) * (1.0 - ramp(slot, row + 0.85, row + 1.15))
            for side, sign in (("L", -1.0), ("R", 1.0)):
                name = "leg%s%d" % (side, row)
                rig.bone(name, (sign * root, near + (far - near) * (row + 0.5) / self.rows, height))
                rig.split(share * top * ramp(sign * points[:, 0], root * 0.8, root * 1.4), [(name, 1.0)])
        self._add_ends(points, near, far, height)
        self.stride = rig.size[1] * self.spec.get("pace", 0.35)

    def _add_ends(self, points: np.ndarray, near: float, far: float, height: float) -> None:
        rig = self.rig
        rig.bone("head", (0.0, near, height))
        rig.claim([("head", 1.0 - ramp(points[:, 1], near - rig.size[1] * 0.08, near + rig.size[1] * 0.04))])
        length = max(rig.high[1] - far, 1e-4)
        rig.bone("tail0", (0.0, far, height))
        rig.bone("tail1", (0.0, far + length * 0.5, height), "tail0")
        tip = ramp(points[:, 1], far + length * 0.35, far + length * 0.65)
        rig.split(ramp(points[:, 1], far - length * 0.1, far + length * 0.3), [("tail0", 1.0 - tip), ("tail1", tip)])

    def poses(self, action: str, phase: float) -> tuple:
        turns = {}
        sway = math.radians(self.spec.get("sway", 5.0))
        strong = 1.0 if action == "walk" else 0.0
        swing, lift = math.radians(self.spec.get("swing", 17.0)), math.radians(self.spec.get("lift", 13.0))
        for row in range(self.rows):
            for side, sign in (("L", -1.0), ("R", 1.0)):
                offset = 0.5 * ((row + (side == "R")) % 2)
                forward = sign * swing * math.cos(FULL * (phase + offset)) * strong
                raised = -sign * lift * max(0.0, wave(phase, offset + 0.5)) * strong
                turns["leg%s%d" % (side, row)] = (0.0, raised, forward)
        calm = 0.45 if action == "idle" else 1.0
        turns["head"] = (0.0, 0.0, sway * calm * wave(phase))
        turns["tail0"] = (0.0, 0.0, sway * calm * wave(phase, 0.3))
        turns["tail1"] = (0.0, 0.0, sway * 1.5 * calm * wave(phase, 0.15))
        turns[ROOT] = (0.0, 0.0, -sway * 0.5 * strong * wave(phase))
        breath = 1.0 + 0.02 * wave(phase) * (1.0 - strong)
        return turns, {}, {ROOT: (breath, 1.0, breath)}


class Undulator(Plan):
    """Caterpillars and snails: a ripple of stretch and lift travels through the body."""
    links = 8

    def build(self) -> None:
        rig = self.rig
        far = (rig.points[:, 1] - rig.low[1]) / rig.size[1] * self.links
        chain = []
        for index in range(self.links):
            rig.bone("ring%d" % index, (0.0, rig.low[1] + rig.size[1] * (index + 0.5) / self.links, 0.0))
            begins = ramp(far, index - 0.5, index + 0.5) if index else 1.0
            ends = ramp(far, index + 0.5, index + 1.5) if index < self.links - 1 else 0.0
            chain.append(("ring%d" % index, begins - ends))
        rig.split(np.ones(len(rig.points)), chain)
        self.stride = rig.size[1] * self.spec.get("pace", 0.3)

    def poses(self, action: str, phase: float) -> tuple:
        strong = 1.0 if action == "walk" else 0.3
        moves = {}
        for index in range(self.links):
            lift = self.rig.size[2] * self.spec.get("lift", 0.22) * strong * (0.5 + 0.5 * wave(phase, index / self.links))
            slide = self.rig.size[1] * self.spec.get("slide", 0.03) * strong * wave(phase, index / self.links + 0.25)
            moves["ring%d" % index] = (0.0, slide, lift)
        return {}, moves, {}


class Pulser(Plan):
    """Jellyfish bells squeeze; octopus arms and jellyfish strands trail behind."""
    links = 4

    def build(self) -> None:
        rig = self.rig
        top = rig.low[2] + rig.size[2] * self.spec.get("bell", 0.6)
        below = np.clip((top - rig.points[:, 2]) / (top - rig.low[2]), 0.0, 1.0) * self.links
        previous = ROOT
        chain = []
        for index in range(self.links):
            name = "strand%d" % index
            rig.bone(name, (0.0, 0.0, top - (top - rig.low[2]) * index / self.links), previous)
            begins = ramp(below, index - 0.5, index + 0.5) if index else ramp(below, 0.0, 0.5)
            ends = ramp(below, index + 0.5, index + 1.5) if index < self.links - 1 else 0.0
            chain.append((name, begins - ends))
            previous = name
        rig.split(np.ones(len(rig.points)), chain)

    def poses(self, action: str, phase: float) -> tuple:
        strong = 1.0 if action == "walk" else 0.6
        squeeze = self.spec.get("squeeze", 0.09) * strong * wave(phase)
        scales = {ROOT: (1.0 - squeeze, 1.0 - squeeze, 1.0 + squeeze * 0.8)}
        turns = {}
        for index in range(self.links):
            pinch = self.spec.get("squeeze", 0.09) * strong * wave(phase, -0.12 * (index + 1))
            scales["strand%d" % index] = (1.0 - pinch * 1.4, 1.0 - pinch * 1.4, 1.0)
            turns["strand%d" % index] = (math.radians(4.0) * strong * wave(phase, -0.1 * index), 0.0, 0.0)
        return turns, {ROOT: (0.0, 0.0, self.rig.size[2] * 0.04 * strong * wave(phase, -0.2))}, scales


PLANS = {
    "quadruped": Quadruped,
    "trotter": Trotter,
    "bird": Bird,
    "hopper": Hopper,
    "swimmer": Swimmer,
    "winged": Winged,
    "crawler": Crawler,
    "undulator": Undulator,
    "pulser": Pulser,
}


def build(bodies: list, rig_spec: dict) -> Plan:
    return PLANS[rig_spec["plan"]](Skeleton(bodies), rig_spec)
