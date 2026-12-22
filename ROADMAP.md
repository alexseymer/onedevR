# Roadmap

Mirrors §11 and §18 of
[`project_plan.md`](https://alexseymer.github.io/onedevR/project_plan.md).
Public, and will shift as real API testing against a live OneDev
instance surfaces quirks the plan didn’t anticipate.

## Phase 0 — Planning

Plan document (`project_plan.md`)

GitHub repo created

License decision (MIT)

README skeleton

Maintainer & org decided (currently: personal repo under `alexseymer`)

## Phase 1 — MVP (issue core)

Goal: package installable, tests green, issue CRUD functional.

Package skeleton via
[`usethis::create_package()`](https://usethis.r-lib.org/reference/create_package.html)

[`od_request()`](https://alexseymer.github.io/onedevR/reference/od_request.md),
[`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)
— low-level HTTP + env-based config

[`od_resolve_project_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_project_id.md),
[`od_resolve_project_path()`](https://alexseymer.github.io/onedevR/reference/od_resolve_project_path.md)

[`od_query_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_issues.md),
[`od_resolve_issue_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_issue_id.md),
[`od_get_issue()`](https://alexseymer.github.io/onedevR/reference/od_get_issue.md)

[`od_create_issue()`](https://alexseymer.github.io/onedevR/reference/od_create_issue.md),
[`od_issue_set_title()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_title.md),
[`od_issue_set_description()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_description.md),
[`od_issue_set_fields()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_fields.md),
[`od_issue_transition_state()`](https://alexseymer.github.io/onedevR/reference/od_issue_transition_state.md)

UI-number → internal-ID resolution tested against mock queries

README quick start (5-minute onboarding)

Estimate per plan: 1–2 working days.

## Phase 2 — Issues+

[`od_get_issue_fields()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_fields.md)

[`od_list_iterations()`](https://alexseymer.github.io/onedevR/reference/od_list_iterations.md),
[`od_add_issue_iterations()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_iterations.md)

`od_create_issue(..., iteration_ids =)`

[`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md)
— explicit connection object instead of env-only

Estimate per plan: 2–3 working days.

## Phase 3 — Builds & Pull Requests

[`od_query_builds()`](https://alexseymer.github.io/onedevR/reference/od_query_builds.md),
[`od_get_build()`](https://alexseymer.github.io/onedevR/reference/od_get_build.md),
[`od_resolve_build_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_build_id.md)

Pull request listing / review comments:
[`od_query_pull_requests()`](https://alexseymer.github.io/onedevR/reference/od_query_pull_requests.md),
[`od_get_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request.md),
[`od_resolve_pull_request_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_pull_request_id.md),
[`od_get_pull_request_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_comments.md),
[`od_get_pull_request_reviews()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_reviews.md)

Estimate per plan: 1 week+.

## Phase 4 — Publishing

GitHub Release v0.1.0 —
<https://github.com/alexseymer/onedevR/releases/tag/v0.1.0>

pkgdown site (`_pkgdown.yml` + GitHub Pages workflow →
<https://alexseymer.github.io/onedevR/>)

CRAN name check: `onedevr` appears **available** (no CRAN page as of
2026-08-02). Actual CRAN submission deferred; GitHub (+ optional
R-universe) is the distribution path for v0.1.0.

## Phase 5 — tod parity (goal set 2026-12-10)

Goal: `od_*` functions cover all `tod` features (except `tod stack`).
Tracking matrix and feature list:
[`TOD-PARITY.md`](https://alexseymer.github.io/onedevR/TOD-PARITY.md)
(baseline tod v4.6.1); tracking issue:
<https://github.com/alexseymer/onedevR/issues/97>

Phase 5.0: resolver bug and shared helpers (F0–F6)

Phase 5.1: issues (I1–I8)

Phase 5.2: pull requests and code comments (P1–P10)

Phase 5.3: builds and misc reads (B1–B4, M1)

Phase 5.4: local Git commands (L1–L4)

## Settled questions (plan §17)

1.  GitHub org — stay under `alexseymer` (no dedicated org for now).
2.  Function prefix — keep `od_*` (mirrors `gitlabr`’s `gl_*`).
3.  Distribution — **GitHub only** (releases and the pkgdown site on
    GitHub Pages). No CRAN submission, no R-universe and no other
    registry or hosting for now (decision 2026-11-27).
4.  License — **MIT**.
5.  Auth — Bearer (token) and **Basic Auth** (`username` +
    `password`/`token`).
6.  Return format — list endpoints return **tibbles** by default
    (`options(onedevr.as_tibble = TRUE)` / `as_tibble = FALSE` to opt
    out); single-object getters and write helpers stay as lists.

## Beyond Phase 4

Ergonomics (v0.3.0): tibbles + Basic Auth

Projects / users / build artifacts / download (v0.4.0)

Job run / rebuild / cancel (v0.5.0)

Packages + repository commit helpers (v0.5.0)

Dogfood hardening (v0.5.1): build/PR status keywords, pagination, query
DSL

Issue title/description payload fix + variant error aggregation (v0.5.2)
— <https://github.com/alexseymer/onedevR/releases/tag/v0.5.2>

Boards + project settings read path (v0.6.0):
[`od_list_boards()`](https://alexseymer.github.io/onedevR/reference/od_list_boards.md),
[`od_get_board()`](https://alexseymer.github.io/onedevR/reference/od_get_board.md),
[`od_query_board_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_board_issues.md),
[`od_get_project_setting()`](https://alexseymer.github.io/onedevR/reference/od_get_project_setting.md),
[`od_get_iteration()`](https://alexseymer.github.io/onedevR/reference/od_get_iteration.md)

Review follow-up and security hardening (v0.7.0): iteration names
([`od_resolve_iteration_ids()`](https://alexseymer.github.io/onedevR/reference/od_resolve_iteration_ids.md)),
406 hint, comment body variants (#14–#16), query escaping, secret
masking, credential-partitioned cache, origin check, `od_error` results,
TLS warning (#19–#25), tests for every export, live-test workflow (#26),
vulnerability and secret monitoring in CI

GitHub Release v0.7.0 published 2026-11-06 —
<https://github.com/alexseymer/onedevR/releases/tag/v0.7.0>

Field fixes and
[`od_whoami()`](https://alexseymer.github.io/onedevR/reference/od_whoami.md)
(v0.7.1): paging for `count` \> 100, HTML error pages shortened, single
comment body, `/users/me` fallback, `scripts/diagnose-comments.R`

Scope narrowed (2026-11-12): public general-purpose client; unverified
areas (batch, parallel, streaming, caching, webhooks, SSH keys) marked
experimental

Live verification of the full surface, area by area, promoting
experimental functions once verified

Live verification of comment posting (2026-11-22, v0.7.2): all five
probes of `scripts/diagnose-comments.R` succeed once the author is sent;
all 18 live tests pass locally against the target instance

tod feature parity except `tod stack`, number lookup scoped to the
connection project, hardening (v0.8.0, 2026-12-10)

Six tod parity gaps closed (v0.9.0, 2026-12-10, \#105-#109, \#111)

Estimates in hours, pull request label setter (v0.10.0, 2026-12-11,
\#104, \#110)

Comments without a known current user go through tod (v0.10.1,
2026-12-16, \#114)

Naming and parity audit: renames with deprecated aliases, naming test,
ssh key and iterations fixes (v0.11.0, 2026-12-22, \#121, \#119, \#122)

Playground smoke harness (v0.7.8, 2026-12-08):
`scripts/seed-playground.R`, `scripts/smoke-exports.R`, npm seed helper,
and Cursor skill; artifact root listing unwraps directory `children`

Experimental areas reviewed (v0.7.7, 2026-11-29): batch
create/update/transition, caching, paging and build-log helpers verified
live and no longer experimental; the “parallel” helpers never ran in
parallel and are deprecated; issue titles and descriptions were stored
with literal quotes and are fixed

Probe pull request in a test project (v0.7.6, 2026-11-25): found the
missing author on pull request comments; issue/PR links verified with
data

Endpoint audit against `/~api/help` (v0.7.5, 2026-11-25): eight read
functions fixed (files, groups, issue and PR links, boards), nine marked
as not offered by the verified instance; `scripts/check-api-endpoints.R`

Live verification release (v0.7.4): query escaping and iteration body
verified,
[`od_add_issue_iterations()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_iterations.md)
sends only the array

Review fixes (v0.7.3): argument order of
[`od_add_issue_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_comment.md),
author lookup,
[`od_create_issue()`](https://alexseymer.github.io/onedevR/reference/od_create_issue.md)
keeps the id when the fetch fails, batch `numbers` aligned; repo-level
agy persona and `scripts/review-prep.sh`

Live verification of query escaping (2026-11-23): quotes, backslash,
parentheses and umlauts round-trip, an injected `state` value matches
nothing; two live tests in `test-live.R`

Live verification of the iteration body variants (2026-11-23): the raw
id array works, `{iterationIds: [...]}` is rejected with HTTP 400 and
was removed; a live test covers
[`od_add_issue_iterations()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_iterations.md)
and `od_create_issue(iteration_ids =)`

Repository secrets for `live-tests.yaml` (2026-11-22): the weekly run
passes

CRAN pre-check (2026-11-14): `R CMD check --as-cran` leaves only
environment notes, “New submission” and 403 answers of github.com to
automated URL checks; submission itself waits for live verification

Principle review (2026-11-20): batch, parallel, streaming and caching
stay in core, marked experimental. No second repository for now. Four
functions have passing live tests (`od_batch_create_issues`,
`od_stream_query_results`, `od_chunked_foreach`, `od_enable_cache`); the
experimental marker stays until the interfaces settle.

Distribution decision (2026-11-27): GitHub only. CRAN, R-universe and
other registries are not planned; a change needs an explicit decision of
the maintainer
