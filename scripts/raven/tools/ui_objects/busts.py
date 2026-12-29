"""Crops Evelyn's head and shoulders and the round cameos from the accepted
character art. No drawing and no generation: only a crop, a disc and a rim."""
from pathlib import Path
from PIL import Image, ImageDraw

ART = Path(__file__).resolve().parents[4] / "assets/raven"
BUSTS = {"calm": ("base_amused", 326), "curious": ("base_curious", 328), "worried": ("base_worried", 324)}
ROUND = {"evelyn": ("base_amused", 396, 45), "ada": ("base_warm", 399, 42),
         "rowan": ("base_friendly", 376, 43), "lucas": ("base_polite_smile", 388, 48)}


def art(who, pose):
    return Image.open(ART / f"characters/{who}/{pose}.webp").convert("RGBA")


def cameo(who, pose, x, y):
    side = 768
    disc = Image.new("L", (side, side), 0)
    ImageDraw.Draw(disc).ellipse((6, 6, side - 7, side - 7), fill=255)
    out = Image.new("RGBA", (side, side), "#3a2354")
    out.alpha_composite(art(who, pose).crop((x, y, x + 291, y + 291)).resize((side, side), Image.LANCZOS))
    out.putalpha(disc)
    ImageDraw.Draw(out).ellipse((6, 6, side - 7, side - 7), outline="#8468a0", width=16)
    return out.resize((192, 192), Image.LANCZOS)


if __name__ == "__main__":
    for mood, (pose, x) in BUSTS.items():
        picture = art("evelyn", pose).crop((x, 53, x + 432, 53 + 335)).resize((320, 248), Image.LANCZOS)
        picture.save(ART / f"ui/busts/evelyn_{mood}.webp", quality=92)
    for who, crop in ROUND.items():
        cameo(who, *crop).save(ART / f"ui/busts/{who}_round.webp", quality=92)
