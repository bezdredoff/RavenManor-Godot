#!/usr/bin/env python3
"""Turns the drawings from ComfyUI into what the game loads: one sheet of small face patches
per character, the extra arm poses, and data/raven/production/vn_faces.json.
python tools/vn-faces/pack.py <folder with the chosen drawings>

The folder holds face_<head>_<emotion>.png, lids_<head>_<emotion>.png, mouth_<head>_<emotion>.png and body_<name>.png.
A missing drawing is reported and left out; the game then shows the accepted face."""
import json
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageChops, ImageDraw
import jobs
import prepare

ROOT = Path(__file__).resolve().parents[2]
ART = prepare.ART
SHEET_WIDTH = 1024
GAP = 6


def pixels(image):
    return np.asarray(image.convert("RGBA")).astype(float)


def like(drawn, source, matte):
    """ComfyUI shifts all colours a little. The skin around the mask did not change on purpose,
    so it tells by how much."""
    around = (np.asarray(matte.filter(prepare.ImageFilter.MaxFilter(31))) > 128) & (np.asarray(matte) < 3) & (source[..., 3] > 250)
    close = np.abs(drawn[..., :3] - source[..., :3]).max(axis=2) < 25
    around &= close
    result = drawn.copy()
    result[..., :3] = np.clip(drawn[..., :3] + np.median((source - drawn)[around][:, :3], axis=0), 0, 255)
    return result


def largest(image):
    """The biggest spot of a black and white picture; the shadow under the lip is another one."""
    best, count = image, 0
    left = image.copy()
    while left.getbbox():
        x, y = np.argwhere(np.asarray(left) > 0)[0][::-1]
        ImageDraw.floodfill(left, (int(x), int(y)), 128)
        spot = left.point(lambda v: 255 if v == 128 else 0)
        size = spot.histogram()[255]
        if size > count:
            best, count = spot, size
        left = left.point(lambda v: 0 if v == 128 else v)
    return best


def narrower(image, share, centre):
    x, _ = centre
    return image.transform(image.size, Image.AFFINE, (1 / share, 0, x - x / share, 0, 1, 0), Image.BICUBIC)


class Sheet:
    def __init__(self):
        self.x = self.y = self.row = 0
        self.items = []

    def add(self, image):
        w, h = image.size
        if self.x + w > SHEET_WIDTH:
            self.x, self.y, self.row = 0, self.y + self.row + GAP, 0
        place = (self.x, self.y, w, h)
        self.items.append((image, place))
        self.x += w + GAP
        self.row = max(self.row, h)
        return place

    def save(self, path):
        height = (self.y + self.row + 3) // 4 * 4
        sheet = Image.new("RGBA", (SHEET_WIDTH, height))
        for image, (x, y, _, _) in self.items:
            sheet.paste(image, (x, y))
        path.parent.mkdir(parents=True, exist_ok=True)
        sheet.save(path, lossless=True, exact=True, method=6)
        return sheet.size


def main():
    chosen = Path(sys.argv[1])
    catalog = json.loads((ROOT / "data/raven/production/vn_character_catalog.json").read_text())["entries"]
    sheets, patches, missing = {}, {}, []

    def drawing(name, size, spot=None):
        file = chosen / f"{name}.png"
        if not file.exists():
            missing.append(name)
            return None
        image = Image.open(file).convert("RGBA")
        if spot and name.startswith("lids"):
            a, b, c, d = spot
            skin = np.median(np.asarray(image)[b:d, a - 6:a], axis=(0, 1)).round().astype(int)
            soft = Image.new("L", image.size)
            soft.paste(255, spot)
            image.paste(tuple(int(v) for v in skin), (0, 0), soft.filter(prepare.ImageFilter.GaussianBlur(3)))
        return pixels(image.resize((size, size), Image.LANCZOS))

    for head, spec in jobs.HEADS.items():
        who = head.split("_")[0]
        left, top, _, _ = prepare.box(spec)
        side = spec["side"]
        full = Image.open(ART / spec["file"])
        scale = 1088 / full.width
        sheet = sheets.setdefault(who, Sheet())

        def cut(image, matte):
            """Patch in the density of the 1088 px drawings, and its place on the whole drawing."""
            small = Image.fromarray(np.dstack([image[..., :3], np.asarray(matte)]).round().astype("uint8"), "RGBA")
            size = round(side * scale)
            small = small.resize((size, size), Image.LANCZOS)
            a, b, c, d = small.getchannel("A").point(lambda v: 255 if v > 2 else 0).getbbox()
            a, b, c, d = a - 1, b - 1, c + 1, d + 1
            x, y, w, h = sheet.add(small.crop((a, b, c, d)))
            unit = side / size
            return {"at": [(left + a * unit) / full.width, (top + b * unit) / full.height, w * unit / full.width, h * unit / full.height],
                "cut": [x, y, w, h]}

        face_mask = prepare.mask(spec, "face").resize((side, side), Image.LANCZOS)
        lids_mask = np.asarray(prepare.mask(spec, "lids").resize((side, side), Image.LANCZOS))
        smile_mask = prepare.mask(spec, "smile").resize((side, side), Image.LANCZOS)
        line = round((max(e[1] for e in spec["eyes"]) + spec["mouth"][1]) / 2) - top
        eyes, mouth = lids_mask.copy(), lids_mask.copy()
        eyes[line:] = 0
        mouth[:line] = 0
        neutral = pixels(full.crop(prepare.box(spec)))
        target = "evelyn_base" if head == "evelyn_curious" else head
        for emotion in jobs.ACCEPTED[head] + list(jobs.NEW.get(head, {})):
            entry = {}
            if emotion in jobs.NEW.get(head, {}):
                face = drawing(f"face_{head}_{emotion}", side)
                if face is None:
                    continue
                face = like(face, neutral, face_mask)
                entry["face"] = cut(face, face_mask)
            elif emotion == "neutral" and head != "evelyn_base":
                face = neutral
            else:
                face = pixels(Image.open(ART / f"{who}/base_{emotion}.webp").crop(prepare.box(spec)))
                if emotion != "neutral":
                    entry["face"] = cut(face, face_mask)
            lids = drawing(f"lids_{head}_{emotion}", side, spec.get("retouch"))
            if lids is not None:
                lids = like(lids, face, Image.fromarray(lids_mask))
                entry["lids"] = cut(lids, Image.fromarray(eyes))
                entry["mouth"] = cut(lids, Image.fromarray(mouth))
            if emotion in jobs.SMILES.get(head, []):
                key = f"{head}/{emotion}"
                smile = drawing(f"mouth_{head}_{jobs.SMILE_FROM.get(key, emotion)}", side)
                if smile is not None:
                    share = jobs.NARROWER.get(key, 1.0)
                    centre = (spec["mouth"][0] - left, spec["mouth"][1] - top)
                    smile = like(smile, face, smile_mask)
                    # Only the lips themselves, so that a chin line or hair beside them is not moved.
                    lips = Image.fromarray((np.abs(smile - face)[..., :3].max(axis=2) > 18).astype("uint8") * 255)
                    lips = lips.filter(prepare.ImageFilter.MedianFilter(3)).filter(prepare.ImageFilter.MaxFilter(3))
                    lips = largest(ImageChops.multiply(lips, smile_mask.point(lambda v: 255 if v > 8 else 0)))
                    lips = lips.filter(prepare.ImageFilter.MaxFilter(5 if scale == 1 else 9))
                    lips = lips.filter(prepare.ImageFilter.GaussianBlur(1.5 / scale))
                    soft = narrower(ImageChops.multiply(lips, smile_mask), share, centre)
                    smile = pixels(narrower(Image.fromarray(smile.round().astype("uint8"), "RGBA"), share, centre))
                    entry["mouth"] = cut(smile, soft)
            patches[f"{target}/{emotion}"] = entry

    names = {"evelyn": "RM-CHAR-EVELYN", "ada": "RM-CHAR-ADA", "lucas": "RM-CHAR-LUCAS", "rowan": "RM-CHAR-ROWAN"}
    paths = {}
    for who, sheet in sheets.items():
        path = ART / f"faces/{who}.webp"
        width, height = sheet.save(path)
        paths[names[who]] = "res://" + path.relative_to(ROOT).as_posix()
        for key, entry in patches.items():
            if key.startswith(who):
                for part in entry.values():
                    x, y, w, h = part["cut"]
                    part["cut"] = [x / width, y / height, w / width, h / height]

    bodies = []
    for name, body in jobs.BODIES.items():
        file = chosen / f"body_{name}.png"
        if not file.exists():
            missing.append(file.stem)
            continue
        source = Image.open(ART / body["file"]).convert("RGBA")
        matte = Image.open(chosen / f"body_{name}.mask.png").convert("L")
        old, new, a = pixels(source.crop((0, 0, 1088, 1408))), pixels(Image.open(file)), np.asarray(matte)[..., None] / 255.0
        # Premultiplied, so a changed outline gets no dark or light rim.
        alpha = old[..., 3:] * (1 - a) + new[..., 3:] * a
        rgb = (old[..., :3] * old[..., 3:] * (1 - a) + new[..., :3] * new[..., 3:] * a) / np.maximum(alpha, 1e-6)
        done = source.copy()
        done.paste(Image.fromarray(np.dstack([rgb, alpha]).round().clip(0, 255).astype("uint8"), "RGBA"), (0, 0))
        who, variant = name.split("_", 1)
        path = ART / who / f"{variant}.webp"
        done.save(path, lossless=True, method=6)
        bodies.append({"id": f"RM-VN-{name.upper().replace('_', '-')}", "characterId": names[who], "variant": variant,
            "emotion": "neutral", "path": "res://" + path.relative_to(ROOT).as_posix(), "width": 1088, "height": 1920, "status": "candidate"})

    heads = {}
    for item in catalog + bodies:
        who = item["characterId"].split("-")[-1].lower()
        variant = item["variant"]
        head = f"{who}_base"
        if variant == "sleeve_wipe":  # the arm is in front of the eyes
            continue
        if item["width"] == 2048:
            head = {"decide": "evelyn_decide", "relaxed_gesture": "evelyn_gesture"}.get(variant) or (
                "evelyn_wide" if variant in ("childhood_box", "diary", "household_ledger", "investigate_wide") else "evelyn_small")
        heads[item["id"]] = head

    def rounded(value):
        if isinstance(value, float):
            return round(value, 6)
        if isinstance(value, dict):
            return {k: rounded(v) for k, v in value.items()}
        return [rounded(v) for v in value] if isinstance(value, list) else value

    data = {"schemaVersion": 1, "source": "tools/vn-faces/pack.py", "status": "candidate_art_pending_owner_review",
        "rule": "Patches are laid over a drawing by raven_vn_portrait.gdshader. at = place on the drawing, cut = place on the sheet, both 0..1.",
        "sheets": paths, "heads": heads, "patches": rounded(patches), "bodies": bodies}
    (ROOT / "data/raven/production/vn_faces.json").write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n")
    print(len(patches), "faces,", len(bodies), "poses; missing:", ", ".join(missing) or "none")


main()
