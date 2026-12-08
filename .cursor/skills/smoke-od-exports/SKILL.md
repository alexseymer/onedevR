---
name: smoke-od-exports
description: Live-smoke every exported od_* function against the OneDev playground from .env via scripts/smoke-exports.R. Use when the user asks to smoke-test exports, re-check all od_* functions live, verify the playground API surface, or run the export coverage harness.
---

# Smoke all exported od_* functions

## When to use

Run this whenever the user wants a live pass over **all** exported `od_*` helpers (issues, iterations, boards, builds/jobs/artifacts, PRs, projects, repos/commits, packages, users/groups, batch, cache, streaming, connection/config, `od_request()`).

## Preconditions

- Project root is the onedevr package (has `DESCRIPTION`, `NAMESPACE`, `.env`).
- `.env` has at least `ONEDEV_HOST`, `ONEDEV_API_TOKEN`, `ONEDEV_PROJECT_PATH` / `ONEDEV_PROJECT_ID` pointing at a **disposable playground** project.
- Never print, commit, or paste token values.

Optional but recommended in `.env` for fewer skips:

- `ONEDEV_USERNAME` + `ONEDEV_AUTH=bearer` (comments, whoami, SSH keys when `/users/me` is refused)
- A second branch, at least one build, board, iteration, tag, package, or PR if those getters should be exercised

## Procedure

1. If the playground is empty (no builds/PRs/boards/iterations/tags), seed it first:

```powershell
& 'C:\Program Files\R\R-4.6.0\bin\Rscript.exe' scripts/seed-playground.R
```

This writes `.onedev-buildspec.yml` + `smoke/*` via the repo file API, creates a second branch + tag + iteration + board + PR, runs the `Smoke` job, and attaches the iteration to an issue. Packages are not created via `POST /~api/packages` (read/delete only); with `packManagement: true` publish through a registry URL, e.g. `Rscript scripts/seed-npm-package.R` → `https://<host>/<project>/~npm/`.

2. Confirm export count (informational; do not hard-code 111):

```powershell
(Select-String -Path NAMESPACE -Pattern '^export\(').Count
```

3. Run the harness with writes enabled on the playground:

```powershell
$env:ONEDEV_LIVE_ALLOW_WRITES = '1'
$env:ONEDEV_RUN_LIVE_TESTS = '1'
& 'C:\Program Files\R\R-4.6.0\bin\Rscript.exe' scripts/smoke-exports.R
```

On Linux/macOS / Cursor Cloud image:

```sh
ONEDEV_LIVE_ALLOW_WRITES=1 ONEDEV_RUN_LIVE_TESTS=1 Rscript scripts/smoke-exports.R
```

4. Report the summary line (`ok` / `skip` / `fail`) and list **FAIL** rows first. Exit code 0 means no fails (skips are expected).

5. Do not treat remaining empty-playground skips (e.g. packages) or known instance gaps (HTTP 404 “not in REST API description”, HTTP 403 on users/groups) as package regressions unless the user asked for a green-field full coverage push.

## Harness contract

- Script: `scripts/smoke-exports.R`
- Loads `.env`, `pkgload::load_all(".")`, seeds a scratch issue when writes are on, cleans up scratch issues/webhooks/SSH/PRs on exit.
- Classifies permission/auth and “unavailable on instance” as **skip**, missing smoke case or unexpected errors as **fail**.

## After API or export changes

If a new `od_*` is exported and the harness ends with `no smoke case defined`, add a `run_one("od_new_name", …)` block in `scripts/smoke-exports.R` in the matching domain section, then re-run this skill.
