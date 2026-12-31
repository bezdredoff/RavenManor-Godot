#!/usr/bin/env python3
"""Redraw the tarot deck in ComfyUI, one job a card.

    python scripts/raven/comfyui/run_tarot_batch.py --dry-run      check everything without ComfyUI
    python scripts/raven/comfyui/run_tarot_batch.py --trial        four cards to judge the style
    python scripts/raven/comfyui/run_tarot_batch.py --style <png>  all cards after an accepted one
    python scripts/raven/comfyui/run_tarot_batch.py --only m09 --take 2

The prompts live in raven_tarot_manifest.json, the graph in raven_tarot_api.json.
Pictures appear in ComfyUI/output/RavenManor/tarot as <card>_00001_.png. The
chosen ones are gathered by --collect and framed by
scripts/raven/tools/fortune/bake_tarot_deck.py. The game itself is not touched.

The guide in Russian: docs/production/TAROT_COMFYUI_TASK_RU.md. Needs Pillow.
"""
from __future__ import annotations

import argparse
import copy
import json
import re
import shutil
import sys
import urllib.error
import uuid
from pathlib import Path

from PIL import Image, ImageOps

sys.path.insert(0, str(Path(__file__).resolve().parent))
import run_wall_asset_batch as comfy  # noqa: E402  the shared ComfyUI client

ROOT = Path(__file__).resolve().parents[3]
MANIFEST = Path(__file__).with_name("raven_tarot_manifest.json")
WORKFLOW = Path(__file__).with_name("raven_tarot_api.json")
CARDS = ROOT / "assets/raven/fortune/cards"
INPUT = "RavenTarot"
OUTPUT = "RavenManor/tarot"
# The frame that bake_tarot_deck.py draws around a picture.
EDGE = 16


def prompt_of(manifest, job):
    parts = [manifest["style"], "The scene: " + job["scene"] + ".", manifest["styleRule"]]
    if job["fromOldCard"]:
        parts.append(manifest["keepComposition"])
    parts.append("No text, no numbers, no border.")
    return " ".join(parts)


def build(template, manifest, job, take=0):
    """The graph of one card. Take 1, 2, ... is the same card with another seed."""
    graph = copy.deepcopy(template)
    graph["11"]["inputs"]["image"] = f"{INPUT}/{job['id']}.png"
    words = graph["20"]["inputs"]
    words["prompt"] = prompt_of(manifest, job)
    words["negative_prompt"] = manifest["negative"]
    if not job["fromOldCard"]:
        # The picture still sets the size of the canvas, but the model does not see it.
        del words["images.image_2"]
    graph["23"]["inputs"]["seed"] = job["seed"] + take * 1000
    graph["30"]["inputs"]["filename_prefix"] = f"{OUTPUT}/{job['id']}"
    return graph


def canvas(manifest, job):
    size = tuple(manifest["canvas"])
    if not job["fromOldCard"]:
        return Image.new("RGB", size, "#2c1748")
    card = Image.open(CARDS / f"{job['id']}.webp").convert("RGB")
    inside = card.crop((EDGE, EDGE, card.width - EDGE, card.height - EDGE))
    return ImageOps.fit(inside, size, Image.LANCZOS)


def problems_with(graph, info):
    """validate_graph() that knows growing inputs: images.image_1 belongs to `images`."""
    plain = copy.deepcopy(graph)
    for node in plain.values():
        declared = info.get(node["class_type"], {}).get("input", {})
        names = {**declared.get("required", {}), **declared.get("optional", {})}
        for key in list(node["inputs"]):
            group = key.split(".")[0]
            if key not in names and group in names:
                node["inputs"].setdefault(group, node["inputs"].pop(key))
    return comfy.validate_graph(plain, info)


def check(manifest, template):
    ids = [job["id"] for job in manifest["jobs"]]
    cards = [card["id"] for card in json.loads((ROOT / "data/raven/fortune.v1.json").read_text(encoding="utf-8"))["cards"]]
    if sorted(ids) != sorted(cards):
        raise ValueError("The manifest must name every card of the game once")
    if len({job["seed"] for job in manifest["jobs"]}) != len(ids):
        raise ValueError("Every card needs its own seed")
    for key, node, field in (("unet", "1", "unet_name"), ("clip", "2", "clip_name"), ("vae", "3", "vae_name")):
        if template[node]["inputs"][field] != manifest["model"][key]:
            raise ValueError(f"The graph and the manifest name different models: {key}")


def collect(source, target):
    """Copy the newest take of each card as <card>.png, ready for the frame."""
    newest = {}
    for file in source.glob("*.png"):
        match = re.fullmatch(r"([mwcsp]\d\d)_(\d+)_?", file.stem)
        if match and int(match[2]) > newest.get(match[1], (0, None))[0]:
            newest[match[1]] = (int(match[2]), file)
    target.mkdir(parents=True, exist_ok=True)
    for card, (_number, file) in newest.items():
        shutil.copy2(file, target / f"{card}.png")
    print(f"{len(newest)} pictures are in {target}")


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--server", help="ComfyUI address; found by itself when omitted")
    parser.add_argument("--comfy-root", type=Path, default=Path(r"D:\AI\ComfyUI-Desktop"))
    parser.add_argument("--trial", action="store_true", help="only the trial cards of the manifest")
    parser.add_argument("--only", help="card ids separated by commas")
    parser.add_argument("--take", type=int, default=0, help="1, 2, ... draws the same card anew")
    parser.add_argument("--style", type=Path, help="a picture that sets the style instead of the one in the manifest")
    parser.add_argument("--timeout", type=int, default=1800, help="seconds for one card")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--collect", type=Path, metavar="FOLDER", help="gather the newest take of each card and stop")
    args = parser.parse_args(argv)
    if args.collect:
        collect(args.comfy_root / "output" / OUTPUT, args.collect)
        return 0

    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    template = json.loads(WORKFLOW.read_text(encoding="utf-8"))
    check(manifest, template)
    wanted = manifest["trial"] if args.trial else args.only.split(",") if args.only else None
    jobs = [job for job in manifest["jobs"] if wanted is None or job["id"] in wanted]
    if wanted and len(jobs) != len(set(wanted)):
        raise ValueError("Unknown cards: " + ", ".join(sorted(set(wanted) - {job["id"] for job in jobs})))
    style = args.style or ROOT / manifest["styleReference"]
    pictures = {job["id"]: canvas(manifest, job) for job in jobs}
    with Image.open(style) as opened:
        example = opened.convert("RGB")
    if args.dry_run:
        print(f"Dry run passed: {len(jobs)} cards, prompts and pictures are ready")
        return 0

    server, stats = comfy.resolve_server(args.server)
    print(f"ComfyUI {(stats.get('system') or {}).get('comfyui_version', 'unknown')} at {server}")
    folder = args.comfy_root / "input" / INPUT
    folder.mkdir(parents=True, exist_ok=True)
    example.save(folder / "style.png")
    for card, picture in pictures.items():
        picture.save(folder / f"{card}.png")
    problems = problems_with(build(template, manifest, jobs[0]), comfy.request_json(server + "/object_info", timeout=120))
    if problems:
        raise RuntimeError("The graph does not fit this ComfyUI:\n - " + "\n - ".join(problems))

    client, failures = str(uuid.uuid4()), []
    for number, job in enumerate(jobs, 1):
        try:
            answer = comfy.request_json(server + "/prompt",
                                        {"prompt": build(template, manifest, job, args.take), "client_id": client}, timeout=60)
            saved = comfy.saved_images(comfy.wait_for(server, answer["prompt_id"], timeout=args.timeout), "30")
            if not saved:
                raise RuntimeError("ComfyUI saved no picture; the same take was drawn before, use --take")
            print(f"[{number}/{len(jobs)}] {job['id']}: {saved[0]}", flush=True)
        except urllib.error.HTTPError as error:
            raise RuntimeError(f"ComfyUI refused {job['id']}: {error.read().decode('utf-8', 'replace')}") from error
        except RuntimeError as error:
            failures.append(job["id"])
            print(f"[{number}/{len(jobs)}] {job['id']} FAILED: {error}", flush=True)
    if failures:
        print("Run again: --only " + ",".join(failures))
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
