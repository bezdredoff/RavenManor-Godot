# Eight ball and tarot

- `cards/*.webp`: 78 card faces, 320x532, named by the card ids of `data/raven/fortune.v1.json`. **Temporary**: they are to be redrawn, see `docs/production/TAROT_COMFYUI_TASK_RU.md`.
- `card_back.svg`, `eight_ball.svg`, `tarot_deck.svg`, `eight_ball.gdshader`: drawn for Raven Manor.

## Where the temporary faces come from

Scans by Holly Voley of the 1909 deck printed by William Rider & Son, drawn by Pamela Colman Smith (died 1951). The drawings are in the public domain in the USA, the UK and the EU. Taken from `images/` of github.com/TaroSchenker/tarot-card-data at commit `dd238d1c7b1a00484c42f89f4ce757cc37e19567`, whose LICENSE says the same about the pictures. The texts of that repository (CC BY) are not used: every meaning in the game was written for Raven Manor.

"Rider-Waite" is a trade mark of U.S. Games Systems for cards. The game and its store page must call the deck simply "Tarot". Later printings (1971 and on) are not free, so do not mix their pictures in.

## Replacing them

    python scripts/raven/tools/fortune/bake_tarot_deck.py <folder with m00.png ... p14.png>

The tool cuts each picture to the frame and replaces only the cards it finds. Then renew the checksums in `data/raven/production/art_workflow_handbook.json`.
