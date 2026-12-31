"""What ComfyUI has to draw for the visual novel: new expressions, closed eyes with an open
mouth for blinking and talking, and new arm poses. Read by prepare.py; see README.md."""

# Eyes and mouth in pixels of the accepted full-size drawing. `side` is the square cut out
# around the face; `unit` scales the masks (the 2048 px drawings of Evelyn are larger).
# `eye` widens the mask of the closed eyes where the usual one left a trace of the open eye;
# `retouch` is a spot of the closed eyes, in the 1152 px cut, that pack.py paints over with the skin beside it.
HEADS = {
    "evelyn_base": {"file": "evelyn/base_neutral.webp", "eyes": [(508, 230), (582, 220)], "mouth": (550, 278), "side": 320, "unit": 1.0},
    "evelyn_curious": {"file": "evelyn/base_curious.webp", "eyes": [(512, 236), (585, 217)], "mouth": (556, 278), "side": 320, "unit": 1.0},
    "evelyn_small": {"file": "evelyn/investigate_small.webp", "eyes": [(993, 488), (1118, 513)], "mouth": (1023, 600), "side": 600, "unit": 1.7, "eye": (30, 18)},
    "evelyn_wide": {"file": "evelyn/investigate_wide.webp", "eyes": [(1005, 493), (1132, 525)], "mouth": (1038, 605), "side": 600, "unit": 1.7, "eye": (30, 18)},
    "evelyn_decide": {"file": "evelyn/decide.webp", "eyes": [(960, 455), (1098, 435)], "mouth": (1035, 547), "side": 600, "unit": 1.7, "eye": (30, 16), "retouch": (620, 464, 650, 513)},
    "evelyn_gesture": {"file": "evelyn/relaxed_gesture.webp", "eyes": [(1010, 455), (1143, 430)], "mouth": (1093, 542), "side": 600, "unit": 1.7},
    "ada_base": {"file": "ada/base_neutral.webp", "eyes": [(519, 237), (576, 235)], "mouth": (547, 292), "side": 320, "unit": 0.95},
    "lucas_base": {"file": "lucas/base_neutral.webp", "eyes": [(496, 185), (559, 182)], "mouth": (532, 242), "side": 320, "unit": 0.95},
    "rowan_base": {"file": "rowan/base_neutral.webp", "eyes": [(495, 205), (555, 198)], "mouth": (542, 260), "side": 320, "unit": 0.95, "smile": (37, 22, 5)},
}

# Expressions that are already accepted: only eyes and mouth are drawn for them.
ACCEPTED = {
    "evelyn_base": ["neutral", "amused", "determined", "skeptical", "worried"],
    "evelyn_curious": ["curious"],
    "ada_base": ["neutral", "dry_amused", "stern", "warm", "concerned", "regretful"],
    "lucas_base": ["neutral", "professional", "polite_smile", "dry_amused", "reserved_worry", "serious"],
    "rowan_base": ["neutral", "wry", "friendly", "concerned", "focused", "nostalgic"],
    "evelyn_small": ["neutral"], "evelyn_wide": ["neutral"], "evelyn_decide": ["neutral"], "evelyn_gesture": ["neutral"],
}

# The first wording of these two gave a frightened face and strong blush lines, so it was softened.
SURPRISED = "mild pleasant surprise: almond eyes opened a little wider than usual, eyebrows slightly raised, lips just parted; calm and friendly, no white visible around the iris"
WARM = "a warm sincere smile: soft happy eyes, relaxed eyebrows, clearly smiling closed lips, faint blush"
EMBARRASSED = "slightly embarrassed: eyes glancing aside, eyebrows a little raised together, a small awkward uneven smile, a very faint even pink tint on the cheeks"
SAD = "quietly sad: lowered moist eyes, inner eyebrows raised, corners of the closed lips turned down"
LOOK_DOWN = " The head stays bowed and the eyes keep looking down at the hands."

# New expressions. Same words for the same feeling, so the cast reads as one style.
NEW = {
    "evelyn_base": {"surprised": SURPRISED, "warm": WARM, "embarrassed": EMBARRASSED, "sad": SAD},
    "evelyn_small": {
        "worried": "worried: inner eyebrows raised and drawn together, tense lips." + LOOK_DOWN,
        "amused": "amused: a small lively smile, soft eyes, one eyebrow slightly raised." + LOOK_DOWN,
        "surprised": SURPRISED + "." + LOOK_DOWN},
    "evelyn_wide": {
        "worried": "worried: inner eyebrows raised and drawn together, tense lips." + LOOK_DOWN,
        "amused": "amused: a small lively smile, soft eyes, one eyebrow slightly raised." + LOOK_DOWN,
        "surprised": SURPRISED + "." + LOOK_DOWN},
    "evelyn_decide": {
        "determined": "determined: focused eyes, eyebrows slightly lowered, firm closed lips with a hint of a smile",
        "warm": WARM, "worried": "worried: inner eyebrows raised and drawn together, tense closed lips"},
    "evelyn_gesture": {"surprised": SURPRISED, "amused": "amused: a lively half smile, bright eyes, one eyebrow raised"},
    "ada_base": {"surprised": SURPRISED, "thoughtful": "lost in thought: eyes looking aside and slightly down, calm eyebrows, closed lips"},
    "lucas_base": {"surprised": SURPRISED, "warm": WARM, "embarrassed": EMBARRASSED},
    "rowan_base": {"surprised": SURPRISED, "laughing": "laughing openly: broad joyful smile showing the upper teeth, eyes narrowed with laughter, raised cheeks",
        "embarrassed": EMBARRASSED},
}

FACE = ("Edit this existing character illustration locally. Change only the facial expression. The new expression is {what}. "
    "Keep the head position, the angle of the face, the face shape, nose, hair, ears{extra}, skin colour, iris colour, line weight and soft watercolor anime "
    "treatment exactly as in the reference. Same person, same age. Preserve the original framing.")
LIDS = ("Edit this existing character illustration locally. Change only the eyelids and the lips. Both eyes are fully closed as in a calm natural blink: "
    "the upper eyelids are lowered over the eyes, the closed lash line is a soft dark curve at the height of the lower half of the eye, no iris and no white of the eye visible. "
    "The mouth is slightly open in the middle of a spoken word, a small natural dark opening. Keep the eyebrows, the mood of the face, the face shape, nose, hair, ears{extra}, "
    "skin colour, line weight and soft watercolor anime treatment exactly as in the reference. Preserve the original framing.")
# A smile is wider than the mouth of LIDS, so its talking mouth is drawn apart and keeps smiling.
SMILES = {
    "evelyn_base": ["amused", "warm", "embarrassed"], "evelyn_small": ["amused"], "evelyn_wide": ["amused"],
    "evelyn_decide": ["warm"], "evelyn_gesture": ["amused"], "ada_base": ["dry_amused", "warm"],
    "lucas_base": ["polite_smile", "dry_amused", "warm", "embarrassed"],
    "rowan_base": ["wry", "friendly", "nostalgic", "embarrassed", "laughing"],
}
SMILE = ("Edit this existing character illustration locally. Change only the mouth. The same person goes on smiling with the same smile while saying a word: "
    "the lips are parted, {how}. The corners of the mouth stay raised and stay exactly where they are in the reference, the mouth keeps its width, its tilt and its place. "
    "One single mouth, clean skin around it, no second lip line. Keep the eyes, cheeks, nose, chin, {beard}face shape, skin colour, line weight and soft watercolor anime "
    "treatment exactly as in the reference. Preserve the original framing.")
# ComfyUI draws these mouths wider than the closed smile; pack.py narrows them by so much.
NARROWER = {"evelyn_base/embarrassed": 0.68, "evelyn_base/amused": 0.84, "evelyn_base/warm": 0.82, "evelyn_small/amused": 0.84,
    "evelyn_wide/amused": 0.84, "evelyn_decide/warm": 0.84, "evelyn_gesture/amused": 0.84, "ada_base/warm": 0.9,
    "lucas_base/polite_smile": 0.9, "lucas_base/embarrassed": 0.88}
# Half a laugh came out as open as the whole one, so between two words Rowan laughs with the
# talking mouth of his friendly smile.
SMILE_FROM = {"rowan_base/laughing": "friendly"}
SMILE_HOW = "a narrow opening along the whole smile with a thin even strip of the upper teeth"
SMILE_NEGATIVE = ", two mouths, extra lip line, small round mouth, pursed lips, frown, tongue"

FACE_NEGATIVE = ("different person, changed hairstyle, changed face shape, different head angle, extra eyes, asymmetrical deformed eyes, large open cartoon mouth, "
    "vampire fangs, glowing eyes, wrinkles, heavy makeup, 3d render, photorealism, text, watermark")

MORE_NEGATIVE = {"surprised": ", round bulging eyes, sclera above the iris, fear, shock", "embarrassed": ", red cheeks, strong blush, blush lines"}
SOFT_SEEDS = (31, 47)  # the redrawn ones; everything else was drawn with 11 and 23

BODY = ("Edit this existing character illustration locally. Change only the arms, the hands and the immediate contact area to the following action: {what} "
    "Exactly two arms and two hands, correct anatomy, natural fingers. Keep the face, hairstyle, head position, body proportions, {clothes}, "
    "colour palette, delicate anime linework and soft watercolor treatment exactly as in the reference. Preserve the original framing and the transparent background.")
BODY_NEGATIVE = ("extra arms, extra hands, extra fingers, fused fingers, missing hand, floating object, changed face, changed hairstyle, changed clothes, "
    "photorealism, glow, watermark, readable text")
EVELYN_CLOTHES = "the cream blouse with rolled three-quarter sleeves and the burgundy skirt"
# Mask: rectangles (left, top, right, bottom) in the 1088x1408 upper part of the drawing.
BODIES = {
    "evelyn_hair_tuck": {"file": "evelyn/base_neutral.webp", "clothes": EVELYN_CLOTHES, "mask": [(300, 480, 800, 1030), (300, 400, 430, 480), (665, 400, 800, 480), (640, 170, 800, 480)],
        "what": "her left hand, on the right side of the picture, is raised beside her head and tucks a strand of the long hair behind the ear, the elbow bent and close to the body. The other arm hangs relaxed."},
    "evelyn_arms_folded": {"file": "evelyn/base_neutral.webp", "clothes": EVELYN_CLOTHES, "mask": [(300, 480, 800, 1030), (300, 400, 430, 480), (665, 400, 800, 480)],
        "what": "she stands with her arms loosely folded across her waist, one hand resting on the opposite forearm, relaxed and attentive."},
    "evelyn_hand_on_chest": {"file": "evelyn/base_neutral.webp", "clothes": EVELYN_CLOTHES, "mask": [(300, 460, 800, 1030), (300, 400, 430, 480), (665, 400, 800, 480)],
        "what": "one hand is pressed flat to the upper chest below the collar, as when startled or deeply moved, the elbow bent. The other arm hangs relaxed."},
    "evelyn_teacup": {"file": "evelyn/base_neutral.webp", "clothes": EVELYN_CLOTHES, "mask": [(300, 480, 800, 1030), (300, 400, 430, 480), (665, 400, 800, 480)],
        "what": "she holds one plain ivory ceramic teacup with both hands in front of her waist, elbows gently bent, warming her fingers. No saucer, no spoon, no second cup."},
    "ada_hands_clasped": {"file": "ada/base_neutral.webp", "clothes": "the charcoal long-sleeved blouse, dark skirt and beige waist apron with one wide patch pocket", "mask": [(310, 420, 790, 1030)],
        "what": "she stands upright with both hands neatly clasped together in front of the apron at waist height, composed and dignified."},
    "rowan_arms_folded": {"file": "rowan/base_neutral.webp", "clothes": "the olive work vest, ivory shirt with rolled sleeves and brown work trousers", "mask": [(250, 420, 840, 1090)],
        "what": "he stands with his arms folded across his chest, sleeves rolled up, relaxed and good-humoured."},
}
