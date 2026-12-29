"""Collects build/strides/*.json into data/animal_strides.json after rendering the animals."""
import glob
import json
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
TARGET = os.path.join(ROOT, "data", "animal_strides.json")

with open(TARGET, encoding="utf-8") as handle:
    strides = json.load(handle)
for path in glob.glob(os.path.join(ROOT, "build", "strides", "*.json")):
    with open(path, encoding="utf-8") as handle:
        strides.update(json.load(handle))
with open(TARGET, "w", encoding="utf-8", newline="\n") as handle:
    json.dump(dict(sorted(strides.items())), handle, indent="\t")
    handle.write("\n")
