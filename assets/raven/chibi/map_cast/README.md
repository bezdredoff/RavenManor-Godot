# Map figures

Sheets for the player map, built by `scripts/raven/tools/map_cast` from drawn sheets:

    python3 scripts/raven/tools/map_cast/make.py [evelyn_walk ada_keys ...]

Rows are the directions 0, 45, 90, 135 and 180 degrees from the viewer; the left
side is mirrored in the game. Whoever holds a thing has one row. `cast.json` holds
the cell and the length of a step. Import settings are committed: lossy WebP with
mipmaps. Candidate until owner review.
