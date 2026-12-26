import math
import random

STEM = "5E9E4C"
LEAF = "4E9A4F"
PETALS = 8
SPIKE_BUDS = 7
GLOBE_BUDS = 26
GOLDEN_ANGLE = math.pi * (3.0 - math.sqrt(5.0))


def expand(part: dict) -> list:
    """Turns {"flora": style, "at": [[x, z], ...], "h": height, "r": size, "colors": [...]} into shapes."""
    rng = random.Random(repr(sorted(part.items(), key=str)))
    pieces = []
    for index, at in enumerate(part["at"]):
        color = part["colors"][index % len(part["colors"])]
        height = part.get("h", 0.3) * rng.uniform(0.88, 1.12)
        pieces.extend(STYLES[part["flora"]](at, height, part.get("r", 0.09), color, part.get("center", "F5C542"), rng))
    return pieces


def _daisy(at, height, radius, color, center, rng) -> list:
    head = (at[0], height, at[1])
    pieces = _stem(at, height) + _blades(at, height * 0.55, rng)
    right, up = (0.707, 0.0, -0.707), (-0.354, 0.866, -0.354)
    for index in range(PETALS):
        angle = math.tau * index / PETALS
        cos, sin = math.cos(angle) * radius * 0.72, math.sin(angle) * radius * 0.72
        pieces.append(_blob([head[i] + right[i] * cos + up[i] * sin for i in range(3)], radius * 0.38, color))
    front = [head[0] + 0.5 * radius * 0.35, head[1] + 0.2 * radius, head[2] + 0.5 * radius * 0.35]
    pieces.append(_blob(front, radius * 0.5, center))
    return pieces


def _spike(at, height, radius, color, _center, rng) -> list:
    pieces = _stem(at, height * 0.6) + _blades(at, height * 0.45, rng)
    for index in range(SPIKE_BUDS):
        climb = index / (SPIKE_BUDS - 1)
        size = radius * (1.0 - 0.6 * climb)
        sway = size * 0.35 * (-1 if index % 2 else 1)
        pieces.append(_blob([at[0] + sway, height * (0.45 + 0.55 * climb), at[1] - sway], size, color))
    return pieces


def _globe(at, height, radius, color, _center, rng) -> list:
    pieces = _stem(at, height) + _blades(at, height * 0.5, rng)
    return pieces + _ball((at[0], height, at[1]), radius, color, 0.34, rng)


def _shrub(at, height, radius, color, _center, rng) -> list:
    body = height * 0.5
    pieces = [_blob([at[0], body, at[1]], height * 0.5, LEAF, [1.0, 0.9, 1.0])]
    for index in range(9):
        angle = index * GOLDEN_ANGLE
        lift = 0.95 - 0.13 * index
        ring = math.sqrt(max(0.0, 1.0 - lift * lift)) * height * 0.52
        spot = (at[0] + math.cos(angle) * ring, body + lift * height * 0.47, at[1] + math.sin(angle) * ring)
        pieces.extend(_ball(spot, radius, color, 0.45, rng, 7))
    return pieces


def _rosette(at, height, radius, color, center, _rng) -> list:
    pieces = []
    for index in range(15):
        angle = index * GOLDEN_ANGLE
        ring = radius * (1.0 - index / 17.0)
        spot = [at[0] + math.cos(angle) * ring, height * (0.25 + index / 20.0), at[1] + math.sin(angle) * ring]
        pieces.append(_blob(spot, radius * 0.36, color if index < 10 else center, [1.0, 0.75, 1.0]))
    return pieces


def _ball(middle, radius, color, bud, rng, buds: int = GLOBE_BUDS) -> list:
    pieces = [_blob(middle, radius * 0.86, color)]
    for index in range(buds):
        lift = 1.0 - 1.7 * (index + 0.5) / buds
        ring = math.sqrt(max(0.0, 1.0 - lift * lift))
        angle = index * GOLDEN_ANGLE + rng.uniform(-0.2, 0.2)
        spot = [middle[0] + math.cos(angle) * ring * radius * 0.8, middle[1] + lift * radius * 0.8, middle[2] + math.sin(angle) * ring * radius * 0.8]
        pieces.append(_blob(spot, radius * bud, _shade(color, rng.uniform(0.9, 1.08))))
    return pieces


def _stem(at, height) -> list:
    return [{"shape": "cylinder", "size": [0.011, height], "at": [at[0], at[1]], "y": height / 2.0, "color": STEM}]


def _blades(at, height, rng) -> list:
    pieces = []
    for index in range(4):
        angle = math.tau * index / 4 + rng.uniform(-0.5, 0.5)
        reach = 0.05
        spot = [at[0] + math.cos(angle) * reach, height * 0.45, at[1] + math.sin(angle) * reach]
        pieces.append(_blob(spot, height * 0.5, _shade(LEAF, rng.uniform(0.92, 1.2)), [0.22, 1.0, 0.22]))
    return pieces


def _blob(spot, radius, color, stretch=None) -> dict:
    piece = {"shape": "sphere", "size": [radius], "at": [spot[0], spot[2]], "y": spot[1], "color": color, "low": True}
    if stretch is not None:
        piece["s"] = stretch
    return piece


def _shade(color: str, factor: float) -> str:
    return "".join("%02X" % min(255, round(int(color[i:i + 2], 16) * factor)) for i in (0, 2, 4))


STYLES = {"daisy": _daisy, "spike": _spike, "globe": _globe, "shrub": _shrub, "rosette": _rosette}
