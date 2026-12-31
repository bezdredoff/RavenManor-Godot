# PROC-009 — GitHub Actions start only by hand (2026-12-31)

Task IDs: PROC-009 (qa-infrastructure; new ID, integration change of workflow triggers only). Requested by the project owner.

Changes: `pages.yml`, `release-builds.yml`, `map-prod-01.yml` and `map-tea-01.yml` keep only `workflow_dispatch`. The former triggers are kept as a comment at the top of each file. Jobs are unchanged. `import-mobile-zip.yml` is unchanged: it starts only when an archive is uploaded to `incoming`, and it dispatches `pages.yml` for the candidate itself. README, AGENTS.md, `docs/PROTOTYPE_LAB_AND_PAGES.md` and `docs/process/CI_SHARDING_20261104_RU.md` describe the new order.

Verification: each workflow parses as YAML with `workflow_dispatch` as the only trigger; `bash scripts/check_data.sh` and `check_pr_governance.py` were run locally. No GitHub Actions run was started.

Owner QA: after merge, a pull request or a push to `main` starts nothing. To publish the site, run "Test and deploy Prototype Lab" on `main`; to refresh the Windows and Android downloads, run "Windows and Android test builds" on `main`.

Status impact: none; no progress shard changes. The per-PR evidence check runs only on a `pull_request` event, so until that trigger returns it has to be run locally.
