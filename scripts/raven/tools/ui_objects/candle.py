"""The put-out twin of the Match-3 candle: the same tile without its flame,
colder and darker. The burning one is the tile itself, so both match the board."""
from pathlib import Path
import cv2
import numpy as np

ART = Path(__file__).resolve().parents[4] / "assets/raven"
tile = cv2.imread(str(ART / "match3/gothic/candle.webp"), cv2.IMREAD_UNCHANGED)
color, alpha = tile[..., :3].copy(), tile[..., 3].astype(np.float32)
# Above the rim the flame goes; where it covers the far rim, wax is filled in.
RIM = 53
alpha[:RIM, 108:150] *= 0.0
alpha[RIM - 1:RIM + 1, 108:150] *= 0.6
flame = np.zeros(alpha.shape, np.uint8)
flame[RIM - 2:57, 116:142] = 255
color = cv2.inpaint(color, flame, 4, cv2.INPAINT_TELEA).astype(np.float32) / 255
grey = color @ np.array([0.114, 0.587, 0.299], np.float32)
cold = grey[..., None] * np.array([0.78, 0.62, 0.70], np.float32)
out = np.clip(color * 0.22 + cold * 0.62, 0, 1)
cv2.imwrite(str(ART / "ui/objects/candle_off.webp"),
            np.dstack([out * 255, alpha]).round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 95])
