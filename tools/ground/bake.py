"""Bakes the seamless ground textures used by shaders/ground.gdshader."""
import os

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

SIZE = 512
OVERSAMPLE = 2
TILE = (256, 128)
LIGHT = (-0.8, -0.35)
PROJECT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GROUND_DIR = os.path.join(PROJECT_DIR, "assets", "ground")
FX_DIR = os.path.join(PROJECT_DIR, "assets", "fx")
PATHS_DIR = os.path.join(PROJECT_DIR, "assets", "paths")


def rgb(code: str) -> np.ndarray:
    return np.array([int(code[index:index + 2], 16) for index in (0, 2, 4)], dtype=float)


def noise(rng: np.random.Generator, blur: float) -> np.ndarray:
    field = gaussian_filter(rng.standard_normal((SIZE, SIZE)), blur, mode="wrap")
    return field / np.abs(field).max()


def flat(code: str) -> np.ndarray:
    return np.ones((SIZE, SIZE, 3)) * rgb(code)


def shade(height: np.ndarray, strength: float) -> np.ndarray:
    across = np.roll(height, -1, 1) - np.roll(height, 1, 1)
    down = np.roll(height, -1, 0) - np.roll(height, 1, 0)
    return -(across * LIGHT[0] + down * LIGHT[1]) * -strength


def smooth(low: float, high: float, value: np.ndarray) -> np.ndarray:
    ratio = np.clip((value - low) / (high - low), 0.0, 1.0)
    return ratio * ratio * (3.0 - 2.0 * ratio)


def jittered(rng: np.random.Generator, count: int, jitter: float) -> np.ndarray:
    step = SIZE / count
    rows, columns = np.mgrid[0:count, 0:count]
    offset = (rows % 2) * 0.5
    points = np.stack([(columns + 0.5 + offset) * step, (rows + 0.5) * step], -1).reshape(-1, 2)
    return (points + rng.uniform(-jitter, jitter, points.shape) * step) % SIZE


def cells(points: np.ndarray) -> tuple:
    shifts = np.array([(x, y) for x in (-SIZE, 0, SIZE) for y in (-SIZE, 0, SIZE)])
    tiled = np.concatenate([points + shift for shift in shifts])
    rows, columns = np.mgrid[0:SIZE, 0:SIZE]
    distance, index = cKDTree(tiled).query(np.stack([columns, rows], -1).reshape(-1, 2), k=2)
    distance = distance.reshape(SIZE, SIZE, 2)
    return distance[..., 1] - distance[..., 0], distance[..., 0], (index[:, 0] % len(points)).reshape(SIZE, SIZE)


def strokes(base: np.ndarray, rng: np.random.Generator, count: int, length: tuple, width: float, tones: list, lean: float) -> np.ndarray:
    side = SIZE * OVERSAMPLE
    canvas = Image.fromarray(np.uint8(np.clip(base, 0, 255))).resize((side, side), Image.BICUBIC)
    draw = ImageDraw.Draw(canvas)
    patches = noise(rng, 34.0)
    roots = rng.uniform(0, SIZE, (count, 2))
    for x, y in roots[np.argsort(roots[:, 1])]:
        tone = rgb(tones[rng.integers(len(tones))]) + patches[int(y), int(x)] * 12.0
        tall = rng.uniform(*length)
        tip = (x + rng.uniform(-lean, lean) * tall, y - tall)
        fill = tuple(int(value) for value in np.clip(tone, 0, 255))
        for dx in (-SIZE, 0, SIZE):
            for dy in (-SIZE, 0, SIZE):
                if -40 < x + dx < SIZE + 40 and -40 < y + dy < SIZE + 40:
                    corners = [(x - width, y), (x + width, y), tip]
                    draw.polygon([((px + dx) * OVERSAMPLE, (py + dy) * OVERSAMPLE) for px, py in corners], fill=fill)
    return np.asarray(canvas.resize((SIZE, SIZE), Image.LANCZOS), dtype=float)


def grass(rng: np.random.Generator) -> np.ndarray:
    base = flat("76AE58") + noise(rng, 30.0)[..., None] * 9.0
    return strokes(base, rng, 9000, (9.0, 20.0), 1.7, ["7BB45C", "82BB61", "8AC267", "74AC56", "93CA70", "7FB95F"], 0.35)


def pebbles(ground: np.ndarray, rng: np.random.Generator, count: int, radius: float, tones: list, chance: float) -> np.ndarray:
    _edge, distance, index = cells(jittered(rng, count, 0.45))
    kept = rng.random(count * count) < chance
    sizes = rng.uniform(0.45, 1.0, count * count) * radius
    reach = sizes[index]
    dome = np.sqrt(np.clip(1.0 - (distance / reach) ** 2, 0.0, 1.0)) * kept[index]
    cover = smooth(0.05, 0.35, dome)[..., None]
    shadow = np.roll(cover, (2, 3), (0, 1))
    palette = np.array([rgb(tone) for tone in tones])[rng.integers(len(tones), size=count * count)]
    stone = palette[index] + shade(dome * reach, 16.0)[..., None]
    return ground * (1.0 - shadow * 0.25) * (1.0 - cover) + stone * cover


def dirt(rng: np.random.Generator) -> np.ndarray:
    ground = flat("CFA06C") + noise(rng, 26.0)[..., None] * 13.0 + noise(rng, 5.0)[..., None] * 7.0 + noise(rng, 1.0)[..., None] * 6.0
    ground += shade(noise(rng, 9.0), 260.0)[..., None]
    return pebbles(ground, rng, 13, 11.0, ["DDBB8E", "B98C5E", "C9B79C", "E3C79E"], 0.34)


def cobble(rng: np.random.Generator) -> np.ndarray:
    count = 10
    edge, _distance, index = cells(jittered(rng, count, 0.24))
    height = smooth(2.0, 17.0, edge + noise(rng, 5.0) * 3.0)
    tones = ["C9C0B2", "BDB4A7", "D4CBBB", "B3ACA3", "C6B9A6", "CDC7BE"]
    palette = np.array([rgb(tone) for tone in tones])[rng.integers(len(tones), size=count * count)]
    palette = palette + rng.uniform(-7, 7, (count * count, 1))
    stone = palette[index] + shade(height, 105.0)[..., None] + noise(rng, 2.0)[..., None] * 6.0
    joint = flat("8C8468") + noise(rng, 14.0)[..., None] * np.array([-14.0, 5.0, -10.0])
    cover = smooth(0.12, 0.4, height)[..., None]
    return joint * (1.0 - cover) + stone * cover


def planks(rng: np.random.Generator) -> np.ndarray:
    count = 10
    wide = SIZE / count
    rows, columns = np.mgrid[0:SIZE, 0:SIZE].astype(float)
    board = (columns // wide).astype(int)
    inside = np.minimum(columns % wide, wide - columns % wide)
    grain = gaussian_filter(rng.standard_normal((SIZE, SIZE)), (26.0, 1.1), mode="wrap")
    grain /= np.abs(grain).max()
    tones = np.array([rgb(tone) for tone in ["C48F5C", "B98552", "CC9966", "BE8A5A", "C69460"]])
    wood = tones[rng.integers(len(tones), size=count)][board] + grain[..., None] * 22.0
    joint_row = rng.integers(0, 4, count)[board] * SIZE / 4.0
    gap = np.abs((rows - joint_row + SIZE / 2.0) % SIZE - SIZE / 2.0)
    height = smooth(0.5, 5.0, inside) * smooth(0.5, 4.0, gap)
    nail = np.hypot(columns % wide - wide / 2.0, gap - 13.0) < 3.0
    wood = wood + shade(height, 45.0)[..., None]
    wood = np.where(nail[..., None], wood * 0.62, wood)
    return wood * (0.42 + 0.58 * height[..., None])


def stepping(rng: np.random.Generator) -> np.ndarray:
    count = 5
    _edge, distance, index = cells(jittered(rng, count, 0.13))
    sizes = rng.uniform(33.0, 41.0, count * count)[index] + noise(rng, 9.0) * 7.0
    dome = smooth(0.0, 9.0, sizes - distance)
    tones = np.array([rgb(tone) for tone in ["D8D2C6", "CBC4B6", "C2BBB0", "DDD5C4"]])
    stone = tones[rng.integers(len(tones), size=count * count)][index] + shade(dome, 70.0)[..., None] + noise(rng, 2.0)[..., None] * 7.0
    shadow = np.roll(dome, (4, 6), (0, 1)) * (1.0 - dome) * 0.45
    alpha = dome + shadow
    color = stone * (dome / np.maximum(alpha, 0.001))[..., None] + rgb("2F4A24") * (shadow / np.maximum(alpha, 0.001))[..., None]
    return np.dstack([color, alpha * 255.0])


def sand(rng: np.random.Generator) -> np.ndarray:
    rows, columns = np.mgrid[0:SIZE, 0:SIZE] / SIZE * 2.0 * np.pi
    ripples = np.sin(columns * 5.0 + rows * 6.0 + noise(rng, 34.0) * 5.0)
    ground = flat("E8CB8E") + ripples[..., None] * 5.0 + noise(rng, 30.0)[..., None] * 9.0 + noise(rng, 0.8)[..., None] * 8.0
    return pebbles(ground, rng, 9, 9.0, ["D9B87C", "C9A46C", "F0DCAE"], 0.25)


def snow(rng: np.random.Generator) -> np.ndarray:
    drifts = noise(rng, 24.0)
    ground = flat("E9F2F8") + drifts[..., None] * np.array([9.0, 6.0, 3.0]) + shade(drifts, 420.0)[..., None]
    edge, _distance, _index = cells(jittered(rng, 4, 0.4))
    ice = smooth(0.05, 0.3, noise(rng, 38.0))[..., None]
    cracks = (1.0 - smooth(0.6, 2.6, edge))[..., None]
    frozen = flat("BFDDEB") + cracks * 38.0 + noise(rng, 9.0)[..., None] * 6.0
    return ground * (1.0 - ice) + frozen * ice


def leaves(ground: np.ndarray, rng: np.random.Generator, count: int, tones: list) -> np.ndarray:
    side = SIZE * OVERSAMPLE
    canvas = Image.fromarray(np.uint8(np.clip(ground, 0, 255))).resize((side, side), Image.BICUBIC)
    draw = ImageDraw.Draw(canvas)
    turns = np.linspace(0.0, 2.0 * np.pi, 13)
    for _ in range(count):
        center = rng.uniform(0, SIZE, 2)
        angle, long = rng.uniform(0, 2.0 * np.pi), rng.uniform(5.0, 9.5)
        outline = np.stack([np.cos(turns) * long, np.sin(turns) * long * 0.42 * np.abs(np.sin(turns / 2.0)) ** 0.4], -1)
        turn = np.array([[np.cos(angle), -np.sin(angle)], [np.sin(angle), np.cos(angle)]])
        shape = outline @ turn.T + center
        tone = rgb(tones[rng.integers(len(tones))])
        for dx in (-SIZE, 0, SIZE):
            for dy in (-SIZE, 0, SIZE):
                for drop, fill in ((2.0, tone * 0.55), (0.0, tone)):
                    points = [((px + dx + drop) * OVERSAMPLE, (py + dy + drop) * OVERSAMPLE) for px, py in shape]
                    draw.polygon(points, fill=tuple(int(value) for value in fill))
    return np.asarray(canvas.resize((SIZE, SIZE), Image.LANCZOS), dtype=float)


def litter(rng: np.random.Generator) -> np.ndarray:
    moss = noise(rng, 30.0)[..., None]
    ground = flat("7D8A50") + moss * np.array([-14.0, 16.0, -6.0]) + noise(rng, 2.0)[..., None] * 9.0
    return leaves(ground, rng, 620, ["A98A4E", "8E7440", "94A055", "B6975A", "6F8E4A", "9C6F42"])


def soil(rng: np.random.Generator) -> np.ndarray:
    ground = flat("B99468") + noise(rng, 24.0)[..., None] * 12.0 + noise(rng, 2.0)[..., None] * 9.0 + shade(noise(rng, 6.0), 110.0)[..., None]
    ground = pebbles(ground, rng, 14, 8.0, ["CDB08A", "A17C52", "D8C3A2"], 0.4)
    return leaves(ground, rng, 90, ["8FAE5B", "7C9A4C", "C9A15C"])


def cliff(rng: np.random.Generator) -> np.ndarray:
    rows, columns = np.mgrid[0:SIZE, 0:SIZE].astype(float)
    warp = noise(rng, 22.0) * 26.0
    band = np.sin((rows + warp) / SIZE * 2.0 * np.pi * 7.0)
    edge, _distance, index = cells(jittered(rng, 7, 0.42))
    height = smooth(0.0, 14.0, edge)
    tones = np.array([rgb(tone) for tone in ["B68A60", "A67B54", "C09469", "AD8158"]])
    rock = tones[rng.integers(len(tones), size=49)][index] + band[..., None] * 9.0 + shade(height, 90.0)[..., None]
    rock = rock * (0.72 + 0.28 * height[..., None]) + noise(rng, 2.0)[..., None] * 9.0
    lip = 74.0 + noise(rng, 7.0) * 46.0 + noise(rng, 2.5) * 22.0
    lip = np.broadcast_to(lip[:1], rows.shape)
    turf = smooth(3.0, -3.0, rows - lip)[..., None]
    under = smooth(46.0, 0.0, rows - lip)[..., None]
    rock = rock * (1.0 - under * 0.42)
    return rock * (1.0 - turf) + (rgb("6FA653") + noise(rng, 3.0)[..., None] * 14.0) * turf


def variation(rng: np.random.Generator) -> np.ndarray:
    edge, _distance, _index = cells(jittered(rng, 7, 0.4))
    channels = [noise(rng, 34.0), noise(rng, 9.0), noise(rng, 3.0)]
    web = 1.0 - smooth(0.0, 9.0, edge + noise(rng, 6.0) * 4.0)
    return np.dstack([field * 127.0 + 128.0 for field in channels] + [web * 255.0])


def tile(texture: Image.Image, backdrop: Image.Image) -> Image.Image:
    width, height = TILE
    rows, columns = np.mgrid[0:height, 0:width]
    across, down = (columns + 0.5) / width - 0.5, (rows + 0.5) / height - 0.5
    u, v = across + down + 0.5, down - across + 0.5
    inside = np.clip((np.minimum(np.minimum(u, 1.0 - u), np.minimum(v, 1.0 - v))) * width / 2.0 + 0.5, 0.0, 1.0)
    ground = Image.alpha_composite(backdrop, texture).convert("RGB").resize((SIZE // 2, SIZE // 2), Image.LANCZOS)
    texel = np.asarray(ground)[np.uint8(np.clip(v, 0, 0.999) * 128) , np.uint8(np.clip(u, 0, 0.999) * 128)]
    return Image.fromarray(np.dstack([texel, np.uint8(inside * 255)]))


def ripple() -> Image.Image:
    side = Image.new("RGBA", (512, 192), (255, 255, 255, 0))
    draw = ImageDraw.Draw(side)
    for reach, alpha, width in ((1.0, 90, 8), (0.72, 170, 11)):
        across, down = 244 * reach, 88 * reach
        draw.ellipse((256 - across, 96 - down, 256 + across, 96 + down), outline=(255, 255, 255, alpha), width=width)
    return side.resize((128, 48), Image.LANCZOS)


def heart() -> Image.Image:
    turns = np.linspace(0.0, 2.0 * np.pi, 120)
    across = 16.0 * np.sin(turns) ** 3
    down = -(13.0 * np.cos(turns) - 5.0 * np.cos(2 * turns) - 2.0 * np.cos(3 * turns) - np.cos(4 * turns))
    canvas = Image.new("RGBA", (512, 512), (240, 90, 110, 0))
    draw = ImageDraw.Draw(canvas)
    for size, fill in ((14.5, (255, 248, 236, 255)), (12.0, (240, 90, 110, 255))):
        draw.polygon([(256 + x * size, 240 + y * size) for x, y in zip(across, down)], fill=fill)
    draw.ellipse((140, 130, 200, 180), fill=(255, 190, 196, 255))
    return canvas.resize((64, 64), Image.LANCZOS)


TEXTURES = [grass, dirt, cobble, planks, stepping, sand, snow, litter, soil, cliff, variation]
PATHS = {"path_dirt": "dirt", "path_stone": "cobble", "path_wood": "planks", "path_garden": "stepping"}


def bake() -> dict:
    baked = {}
    for order, paint in enumerate(TEXTURES):
        pixels = np.uint8(np.clip(paint(np.random.default_rng(order + 7)), 0, 255))
        baked[paint.__name__] = Image.fromarray(pixels).convert("RGBA")
    return baked


if __name__ == "__main__":
    os.makedirs(GROUND_DIR, exist_ok=True)
    textures = bake()
    for name, image in textures.items():
        image.save(os.path.join(GROUND_DIR, name + ".png"), optimize=True)
    for sprite in (ripple, heart):
        sprite().save(os.path.join(FX_DIR, sprite.__name__ + ".png"), optimize=True)
    for item_id, name in PATHS.items():
        tile(textures[name], textures["grass"]).save(os.path.join(PATHS_DIR, item_id + ".png"), optimize=True)
