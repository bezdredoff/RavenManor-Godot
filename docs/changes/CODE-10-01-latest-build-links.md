# CODE-10-01: permanent links to the latest build

Task IDs: CODE-10-01
Changes: The README opens with the Web game and permanent links to the latest Windows and Android builds; the build workflow also runs after a change in main and replaces the files of one `latest-build` release.
Verification: Workflow syntax and shell checked locally, data and governance checks; the publishing job runs only in main and is NOT_RUN until the merge.
Owner QA: NOT_RUN.
Status impact: Evidence only; status, priority and approval are unchanged.

## Owner request

2026-12-29: the GitHub page must always lead conveniently to the latest build.

## Rules

- One release with the tag `latest-build`. Its tag, title and files move with main, its addresses never change.
- Files are replaced only after the game has started on Windows and on the Android emulator.
- The `.aab` for Google Play is not in the release; it stays an artifact of the workflow.
- Changes of documents alone do not start a build.

## Known limitation

Every build has a throwaway signature, so Android cannot install a new version over the old one. A permanent key of the owner in the repository secrets would solve it.

## Rollback

Revert the merge and delete the `latest-build` release.
