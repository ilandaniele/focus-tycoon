import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import numpy as np

import animals
import iso_scene
import parts
import trim

PROJECT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
ART_DIR = os.path.join(PROJECT_DIR, "art")
TARGET_DIR = os.path.join(PROJECT_DIR, "assets")
JOIN_MASKS = 16
SPIN_FRAMES = 10
FRAME_STEP = {"idle": 2, "eat": 2}
STRIPS = (("idle", False), ("walk", False), ("walk", True), ("eat", False))
STRIDES_DIR = os.path.join(PROJECT_DIR, "build", "strides")
TILE_GROUPS = ("paths/", "beds/")
SPECS_PATH = os.path.join(os.path.dirname(__file__), "art_specs.json")


def main(only: list) -> None:
    with open(SPECS_PATH, encoding="utf-8") as handle:
        specs = json.load(handle)
    stage = specs["stage"]
    rendered = 0
    for key, spec in specs["objects"].items():
        if _wanted(key, only):
            render_object(stage, specs["palette"], key, spec)
            rendered += 1
            for mask in range(1, JOIN_MASKS) if "arm" in spec else ():
                render_object(stage, specs["palette"], "%s_%d" % (key, mask), {**spec, "parts": parts.joined(spec, mask)})
                rendered += 1
    for group in ("animals", "flyers", "visitors"):
        for actor_id, spec in specs[group].items():
            key = "%s/%s" % (group, actor_id)
            if _wanted(key, only):
                render_actor(stage, key, spec)
                rendered += 1
    print("%d keys rendered" % rendered)


def render_object(stage: dict, palette: dict, key: str, spec: dict) -> None:
    width, depth = spec["size"]
    base = spec.get("canvas", stage["object_canvas"]["%dx%d" % (width, depth)])
    canvas = (base[0] * stage["asset_scale"], base[1] * stage["asset_scale"])
    anchor = (canvas[0] / 2.0, canvas[1] - (width + depth) * 16.0 * stage["asset_scale"])
    iso_scene.reset(stage)
    spin = spec.get("spin")
    pivot = parts.build(spec["parts"], palette, ART_DIR, stage["flat_materials"], stage["glow_materials"], spin)
    if not spec.get("no_shadow", False):
        parts.add_shadow_catcher(width, depth)
    iso_scene.frame(stage, canvas, anchor)
    frames = []
    for index in range(SPIN_FRAMES if spin else 1):
        if spin:
            parts.turn(pivot, spin["axis"], spin["sector"] * index / SPIN_FRAMES)
        frames.append(iso_scene.fade_shadow_floor(iso_scene.capture(), stage["shadow_floor"]))
    if not key.startswith(TILE_GROUPS):
        iso_scene.save(_trimmed(frames[:1])[0], _target(key))
        frames = _trimmed(frames)
    else:
        iso_scene.save(frames[0], _target(key))
    if spin:
        iso_scene.save(np.concatenate(frames, axis=1), _target(key + "_spin"))


def render_actor(stage: dict, key: str, spec: dict) -> None:
    scale = stage["asset_scale"]
    width, height = spec.get("canvas", stage["animal_canvas"])
    canvas = (width * scale, height * scale)
    anchor = (canvas[0] / 2.0, canvas[1] - stage["foot_margin"] * scale)
    count = stage["animal_frames"]
    iso_scene.reset({**stage, "ambient": stage["animal_ambient"]})
    shape = {**stage["animal_shape"], **spec.get("shape", {})}
    motion, plan = animals.load(ART_DIR, spec, shape)
    look = {**stage["animal_look"], **spec.get("look", {})}
    animals.soften(look["subdivision"], look["sheen"], "coat" in spec)
    animals.tint(spec.get("tint", 1.0))
    animals.dye(spec.get("dye", {}))
    if "white" in spec:
        animals.whiten(spec["white"] == "speckled")
    if "coat" in spec:
        animals.dress({**stage["coats"][spec["coat"]], **spec.get("coat_tune", {})}, plan is not None)
    iso_scene.frame(stage, canvas, anchor)
    strips = [strip for strip in STRIPS if animals.can(spec, strip[0]) and strip[0] in spec.get("strips", [strip[0]])]
    frames = []
    for action, away in strips:
        animals.face(motion, away)
        for index in range(count):
            if plan is not None:
                plan.show(action, index / count)
            else:
                clip = animals.clip(spec, action)
                start, end = animals.frame_range(clip)
                animals.play(clip, start + (end - start) * index / count)
            frames.append(iso_scene.capture())
    frames = _trimmed(frames)
    iso_scene.save(frames[0], _target(key))
    for order, (action, away) in enumerate(strips):
        strip = frames[order * count:(order + 1) * count:FRAME_STEP.get(action, 1)]
        name = action + ("_away" if away else "")
        iso_scene.save(np.concatenate(strip, axis=1), _target("%s_%s" % (key, name)))
    if plan is not None and plan.stride > 0.0:
        _note_stride(key, plan.stride)


def _note_stride(key: str, stride: float) -> None:
    os.makedirs(STRIDES_DIR, exist_ok=True)
    with open(os.path.join(STRIDES_DIR, key.split("/")[1] + ".json"), "w", encoding="utf-8") as handle:
        json.dump({key.split("/")[1]: round(stride, 4)}, handle)


def _trimmed(frames: list) -> list:
    upright = [frame[::-1] for frame in frames]
    area = trim.box([np.rint(frame[..., 3] * 255.0) for frame in upright])
    return [trim.crop(frame, area)[::-1] for frame in upright]


def _wanted(key: str, only: list) -> bool:
    return not only or key in only


def _target(key: str) -> str:
    return os.path.join(TARGET_DIR, *key.split("/")) + ".png"


if __name__ == "__main__":
    arguments = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    main(arguments)
