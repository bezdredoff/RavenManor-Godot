# Map figures

Sheets for the player map, rendered with Blender (bpy) from the models in
`scripts/raven/tools/map_cast`:

    python3 scripts/raven/tools/map_cast/make.py <folder for frames> [name:thing ...]

Rows are the directions 0, 45, 90, 135 and 180 degrees from the viewer; the left
side is mirrored in the game. `cast.json` holds the cell and the length of a step.
Import settings are committed: lossy WebP with mipmaps. Candidate until owner review.
