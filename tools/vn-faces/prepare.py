#!/usr/bin/env python3
"""Cuts the inputs and masks for ComfyUI and writes ready API graphs to <out>/graphs.
python tools/vn-faces/prepare.py <out>            first round
python tools/vn-faces/prepare.py <out> --lids <folder of chosen new faces>   blink and talk for them
python tools/vn-faces/prepare.py <out> --smiles <same folder>   talking mouths of the smiling faces"""
import json
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
import jobs

ART = Path(__file__).resolve().parents[2] / "assets/raven/characters"
WORK = 1152  # the face is drawn at this size, then scaled back


def box(head):
    (ax, ay), (bx, by) = head["eyes"]
    s = head["side"]
    x, y = round((ax + bx) / 2 - s / 2), round((ay + by) / 2 + 0.06 * s - s / 2)
    return x, y, x + s, y + s


def mask(head, kind):
    """White where ComfyUI may draw, in the size of the full drawing cut."""
    x, y, _, _ = box(head)
    u = head["unit"]
    (ax, ay), (bx, by) = [(p[0] - x, p[1] - y) for p in head["eyes"]]
    mx, my = head["mouth"][0] - x, head["mouth"][1] - y
    k = 4
    im = Image.new("L", (head["side"] * k,) * 2)
    d = ImageDraw.Draw(im)
    if kind == "face":
        d.polygon([(px * k, py * k) for px, py in [
            (ax - 25 * u, ay - 27 * u), (bx + 25 * u, by - 27 * u), (bx + 27 * u, by + 17 * u),
            (mx + 27 * u, my + 9 * u), (mx, my + 17 * u), (mx - 27 * u, my + 9 * u), (ax - 27 * u, ay + 17 * u)]], fill=255)
    elif kind == "smile":
        rx, ry, up = head.get("smile", (35, 17, 2))
        d.ellipse([(mx - rx * u) * k, (my - (ry + up) * u) * k, (mx + rx * u) * k, (my + (ry - up) * u) * k], fill=255)
    else:
        eye = head.get("eye", (25, 13))
        for ex, ey, rx, ry in [(ax, ay, *eye), (bx, by, *eye), (mx, my, 22, 12)]:
            d.ellipse([(ex - rx * u) * k, (ey - ry * u) * k, (ex + rx * u) * k, (ey + ry * u) * k], fill=255)
    return im.resize((WORK, WORK), Image.LANCZOS).filter(ImageFilter.GaussianBlur(6))


def graph(name, prompt, negative, seed, body=False):
    g = {
        "1": ("UNETLoader", {"unet_name": "qwen_image_2.1_int8_convrot.safetensors", "weight_dtype": "default"}),
        "2": ("CLIPLoader", {"clip_name": "qwen3vl_8b_int8_convrot.safetensors", "type": "qwen_image", "device": "default"}),
        "3": ("VAELoader", {"vae_name": "qwen_image_2.1_vae_bf16.safetensors"}),
        "4": ("QwenImage21Cache", {"model": ["1", 0], "device": "gpu", "dtype": "int8"}),
        "10": ("LoadImage", {"image": f"RavenVnFaces/{name}.png"}),
        "11": ("JoinImageWithAlpha", {"image": ["10", 0], "alpha": ["10", 1]}),
        "13": ("LoadImage", {"image": f"RavenVnFaces/{name}.mask.png"}),
        "14": ("ImageToMask", {"image": ["13", 0], "channel": "red"}),
        "20": ("TextEncodeQwenImage21", None),
        "21": ("VAEEncode", {"pixels": ["11", 0], "vae": ["3", 0]}),
        "22": ("SetLatentNoiseMask", {"samples": ["21", 0], "mask": ["14", 0]}),
        "23": ("KSampler", {"model": ["4", 0], "positive": ["20", 0], "negative": ["20", 1], "latent_image": ["22", 0], "seed": seed,
            "steps": 25, "cfg": 3.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}),
        "24": ("VAEDecode", {"samples": ["23", 0], "vae": ["3", 0]}),
        "31": ("SaveImage", {"images": ["24", 0], "filename_prefix": f"RavenVnFaces/{name}_s{seed}"}),
    }
    sample = json.loads((ART.parents[2] / "art-handbook/files/workflows/inpaint-lucas-glasses_adjust.replay.api.json").read_text())
    g["20"] = ("TextEncodeQwenImage21", {**sample["20"]["inputs"], "prompt": prompt})
    g["20"][1]["images.image_1"] = ["11", 0]
    for key in g["20"][1]:
        if key.startswith("negative"):
            g["20"][1][key] = negative
    if body:
        g["25"] = ("RavenCleanNativeAlpha", {"image": ["24", 0], "black_point": 0.06, "white_point": 0.94})
        g["31"][1]["images"] = ["25", 0]
    return {k: {"class_type": c, "inputs": i} for k, (c, i) in g.items()}


def main():
    out = Path(sys.argv[1])
    chosen = Path(sys.argv[3]) if len(sys.argv) > 3 else None
    smiles = "--smiles" in sys.argv
    for sub in ("input", "graphs"):
        (out / sub).mkdir(parents=True, exist_ok=True)
    listed = []

    def add(name, picture, matte, prompt, negative, seeds, body=False):
        picture.save(out / "input" / f"{name}.png")
        matte.save(out / "input" / f"{name}.mask.png")
        for seed in seeds:
            (out / "graphs" / f"{name}_s{seed}.json").write_text(json.dumps(graph(name, prompt, negative, seed, body), indent=1))
            listed.append(f"{name}_s{seed}")

    for key, head in jobs.HEADS.items():
        extra = " and rectangular glasses" if key.startswith("lucas") else " and stubble" if key.startswith("rowan") else ""
        who = key.split("_")[0]
        if chosen is None:
            source = Image.open(ART / head["file"]).convert("RGBA").crop(box(head)).resize((WORK, WORK), Image.LANCZOS)
            for emotion, what in jobs.NEW.get(key, {}).items():
                add(f"face_{key}_{emotion}", source, mask(head, "face"), jobs.FACE.format(what=what, extra=extra),
                    jobs.FACE_NEGATIVE + jobs.MORE_NEGATIVE.get(emotion, ""), jobs.SOFT_SEEDS if emotion in jobs.MORE_NEGATIVE else (11, 23))
            for emotion in jobs.ACCEPTED[key]:
                file = head["file"] if emotion == "neutral" else f"{who}/base_{emotion}.webp"
                cut = Image.open(ART / file).convert("RGBA").crop(box(head)).resize((WORK, WORK), Image.LANCZOS)
                add(f"lids_{key}_{emotion}", cut, mask(head, "lids"), jobs.LIDS.format(extra=extra), jobs.FACE_NEGATIVE, (11,))
        elif smiles:
            for emotion in jobs.SMILES.get(key, []):
                if f"{key}/{emotion}" in jobs.SMILE_FROM:
                    continue
                if emotion in jobs.NEW.get(key, {}):
                    cut = Image.open(chosen / f"face_{key}_{emotion}.png").convert("RGBA")
                else:
                    cut = Image.open(ART / f"{who}/base_{emotion}.webp").convert("RGBA").crop(box(head)).resize((WORK, WORK), Image.LANCZOS)
                add(f"mouth_{key}_{emotion}", cut, mask(head, "smile"), jobs.SMILE.format(how=jobs.SMILE_HOW, beard="stubble, " if who == "rowan" else ""),
                    jobs.FACE_NEGATIVE + jobs.SMILE_NEGATIVE, (11, 23))
        else:
            for emotion in jobs.NEW.get(key, {}):
                add(f"lids_{key}_{emotion}", Image.open(chosen / f"face_{key}_{emotion}.png").convert("RGBA"), mask(head, "lids"),
                    jobs.LIDS.format(extra=extra), jobs.FACE_NEGATIVE, (11,))
    if chosen is None:
        for name, body in jobs.BODIES.items():
            matte = Image.new("L", (1088, 1408))
            for r in body["mask"]:
                ImageDraw.Draw(matte).rounded_rectangle(r, 30, fill=255)
            add(f"body_{name}", Image.open(ART / body["file"]).convert("RGBA").crop((0, 0, 1088, 1408)), matte.filter(ImageFilter.GaussianBlur(5)),
                jobs.BODY.format(what=body["what"], clothes=body["clothes"]), jobs.BODY_NEGATIVE, (11, 23), True)
    # One of each kind first, so a bad setting shows at once.
    pilot = ["face_evelyn_base_surprised_s11", "lids_lucas_base_neutral_s11", "body_evelyn_hair_tuck_s11"]
    listed.sort(key=lambda n: (n not in pilot, not n.startswith("lids"), not n.startswith("face"), n))
    (out / "queue.txt").write_text("\n".join(listed) + "\n")
    print(len(listed), "drawings")


if __name__ == "__main__":
    main()
