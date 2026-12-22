# onedevR

[![R-CMD-check](https://github.com/alexseymer/onedevR/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/alexseymer/onedevR/actions/workflows/R-CMD-check.yaml)
[![pkgdown](https://github.com/alexseymer/onedevR/actions/workflows/pkgdown.yaml/badge.svg)](https://github.com/alexseymer/onedevR/actions/workflows/pkgdown.yaml)
[![GitHub
release](https://img.shields.io/github/v/release/alexseymer/onedevR)](https://github.com/alexseymer/onedevR/releases/latest)
[![Lifecycle:
maturing](https://img.shields.io/badge/lifecycle-maturing-blue.svg)](https://lifecycle.r-lib.org/articles/stages.html#maturing)
[![License:
MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

`onedevr` is an R client for the [OneDev](https://onedev.io) REST API —
issues, projects, builds, and pull requests, for OneDev.

> **Note:** This code was written with AI assistance and is not yet
> thoroughly tested. Review results carefully before relying on them,
> and please report problems in the [issue
> tracker](https://github.com/alexseymer/onedevR/issues).

**References:**

- R package shape (GitLab → R):
  [`gitlabr`](https://thinkr-open.github.io/gitlabr/) — low-level
  [`od_request()`](https://alexseymer.github.io/onedevR/reference/od_request.md)
  escape hatch + high-level `od_*` wrappers, same idea as `gitlab` /
  `gl_*`.
- Working with OneDev itself: [`tod`](https://github.com/theonedev/tod)
  (TheOneDev CLI) — issue/PR/build refs, query DSL, and API conventions
  to mirror when implementing / extending `onedevr`.

## Motivation

`onedevr` was born from a practical constraint: **restricted development
environments**.

Many corporate environments restrict tooling to essential languages
only. If your development environment is confined to **R and Git**, you
cannot use the official `tod` CLI (e.g., due to firewall restrictions or
tooling policies). Yet you still need to interact with OneDev for:

- Running builds, managing artifacts, querying repositories
- Automating issue/PR workflows within R scripts or Quarto documents
- Leveraging AI-assisted coding workflows that need programmatic OneDev
  access

**`onedevr` solves this by:** 1. **Removing the `tod` dependency** —
communicate directly with OneDev’s REST API from R 2. **Enabling
AI-assisted workflows** — your coding AI (Claude, etc.) can use
`onedevr` to interact with OneDev on your behalf 3. **Being
AI-efficient** — clean, predictable function naming (`od_*`), consistent
parameter patterns, and comprehensive documentation so LLMs can reason
about the API without ambiguity

If your constraint is “I have R, I have Git, I need OneDev”, `onedevr`
is for you.

## Status

**v0.11.0** — current release. 0.11.0 renames
[`od_resolve_code_comment()`](https://alexseymer.github.io/onedevR/reference/od_resolve_code_comment.md)
and
[`od_unresolve_code_comment()`](https://alexseymer.github.io/onedevR/reference/od_resolve_code_comment.md)
to
[`od_set_code_comment_resolved()`](https://alexseymer.github.io/onedevR/reference/od_set_code_comment_resolved.md)
and `od_get_pack*()` to `od_get_package*()` (the old names still work
and warn until 0.13.0), fixes
[`od_add_user_ssh_key()`](https://alexseymer.github.io/onedevR/reference/od_add_user_ssh_key.md)
and
[`od_add_issue_iterations()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_iterations.md),
and checks function names with a test. 0.10.1 posts issue and pull
request comments through `tod` when the current user cannot be
determined (they failed with HTTP 500 before). 0.10.0 takes time
estimates in hours, as `tod` does (they were recorded as minutes
before), and sets pull request labels. 0.9.0 targets the parent project
for pull requests from a fork (as `tod` does), reads assignees and
labels, waits for builds (experimental), appends attachments on edit and
reads `tod`’s configuration. Covers the features of the OneDev CLI `tod`
except `tod stack`: issues, pull requests and code comments, builds,
attachments and local Git checkouts. **Update from any earlier
version:** older releases could hit another project’s item by number and
could expose the access token. See
[`vignette("coming-from-tod")`](https://alexseymer.github.io/onedevR/articles/coming-from-tod.md)
and [`NEWS.md`](https://alexseymer.github.io/onedevR/NEWS.md). 0.7.8
fixes artifact root listing
([`od_list_build_artifacts()`](https://alexseymer.github.io/onedevR/reference/od_list_build_artifacts.md))
and adds playground seed/smoke scripts for live export coverage. 0.7.0
added iteration names wherever iteration ids are accepted,
credential-safe caching, query-string escaping, masked secrets when
printing a connection, and automated security and vulnerability
monitoring (see
[`SECURITY.md`](https://alexseymer.github.io/onedevR/SECURITY.md)).
0.7.1 adds
[`od_whoami()`](https://alexseymer.github.io/onedevR/reference/od_whoami.md)
(current user, with a fallback when `/users/me` is refused), automatic
paging for `count` above 100, shorter error messages for HTML error
pages, and a diagnosis script for the HTTP 500 on issue comments. 0.7.2
fixes that HTTP 500 by sending the current user as comment author, and
makes
[`od_create_issue()`](https://alexseymer.github.io/onedevR/reference/od_create_issue.md)
return the created issue. 0.7.3 restores the argument order of
[`od_add_issue_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_comment.md),
keeps the id when fetching a newly created issue fails, and keeps batch
`numbers` aligned. 0.7.4 verifies query escaping and the iteration body
against a live instance and sends iteration ids as a plain array. 0.7.5
fixes eight read functions (files, groups, issue and pull request links,
boards) that called endpoints the server does not have, and marks the
ones that OneDev does not offer. 0.7.6 sends the author with pull
request comments, which OneDev otherwise rejects. 0.7.7 fixes issue
titles and descriptions that were stored with literal quotes. See
[`NEWS.md`](https://alexseymer.github.io/onedevR/NEWS.md) for the full
changelog.

## Install

``` r

# GitHub
remotes::install_github("alexseymer/onedevR")
```

**Documentation:** (also available on [pkgdown
site](https://alexseymer.github.io/onedevR/)) - [**Getting
started**](https://alexseymer.github.io/onedevR/vignettes/getting-started.Rmd)
— Installation, config, basic workflows - [**Issues
workflow**](https://alexseymer.github.io/onedevR/vignettes/issues-workflow.Rmd)
— Querying, creating, updating, automation - [**Builds
workflow**](https://alexseymer.github.io/onedevR/vignettes/builds-workflow.Rmd)
— Build management, artifacts, CI/CD - [**Pull requests
workflow**](https://alexseymer.github.io/onedevR/vignettes/pull-requests-workflow.Rmd)
— PR review, commenting, merging -
[**Contributing**](https://alexseymer.github.io/onedevR/CONTRIBUTING.md)
— Development setup, testing, documentation standards

## Quick start

``` r

library(onedevr)

# Env-based (fine for interactive use)
Sys.setenv(
  ONEDEV_HOST = "https://git.example.test",
  ONEDEV_API_TOKEN = "your-token",
  ONEDEV_PROJECT_PATH = "group/my-project"
)

od_query_issues(state = "Open")
issue <- od_get_issue(145)
fields <- od_get_issue_fields(145)

# Or an explicit connection (preferred in scripts)
conn <- od_connection(
  host = "https://git.example.test",
  token = Sys.getenv("ONEDEV_API_TOKEN"),
  project_path = "group/my-project"
)

iterations <- od_list_iterations(conn = conn)
created <- od_create_issue(
  title = "API test",
  description = "Created from R",
  fields = list(Priority = "Normal"),
  iteration_ids = iterations$id[1],  # ids or names, e.g. "Version 3.0.0"
  conn = conn
)

od_issue_set_title(created$number, "API test (renamed)", conn = conn)
od_issue_transition_state(created$number, "Closed", conn = conn)

# Builds & pull requests
builds <- od_query_builds(status = "successful", count = 10L, conn = conn)
pr <- od_get_pull_request(1, conn = conn)
comments <- od_get_pull_request_comments(1, conn = conn)

# Projects & users
projects <- od_query_projects(count = 20L, conn = conn)
me <- od_get_me(conn = conn)
```

Copy
[`.Renviron.example`](https://alexseymer.github.io/onedevR/.Renviron.example)
to `.Renviron` (gitignored) and fill in your host/token/project.
[`.env.example`](https://alexseymer.github.io/onedevR/.env.example) is
the same variable list for non-R tooling. Live integration tests are
gated behind `ONEDEV_RUN_LIVE_TESTS=1`.

## Scope and maturity

`onedevr` aims to be a general-purpose R client for the OneDev REST API.
Functions differ in how well they are proven:

- **Core** (issues, comments, iterations, boards, pull requests,
  projects, connection): used in daily work against a real instance;
  bugs found there are fixed and covered by regression tests.
- **Verified live** (also batch create/update/transition, caching,
  paging and build-log helpers): run against a real instance by the live
  tests.
- **Experimental** (batch linking, webhooks, SSH keys, adding and
  removing group members): not verified live, or the endpoint does not
  exist on the verified instance; marked “Experimental” or
  “Availability” on their help pages, and the interface may change.
- **Deprecated**: the “parallel” helpers
  ([`od_map_parallel()`](https://alexseymer.github.io/onedevR/reference/od_map_parallel.md)
  and friends), which never ran in parallel; use
  [`lapply()`](https://rdrr.io/r/base/lapply.html).
- Everything else (builds, jobs, packages, repository, users, groups) is
  tested offline and partly read-verified.

Live verification of the whole surface is the next milestone (see
[`ROADMAP.md`](https://alexseymer.github.io/onedevR/ROADMAP.md)).

## What’s in v0.7.x

- Issues, boards, builds, PRs, jobs, packages, and repository
  (branches/tags/commits/files)
- Board helpers:
  [`od_list_boards()`](https://alexseymer.github.io/onedevR/reference/od_list_boards.md),
  [`od_get_board()`](https://alexseymer.github.io/onedevR/reference/od_get_board.md),
  [`od_query_board_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_board_issues.md)
- Iterations by name or id:
  [`od_get_iteration()`](https://alexseymer.github.io/onedevR/reference/od_get_iteration.md),
  [`od_resolve_iteration_ids()`](https://alexseymer.github.io/onedevR/reference/od_resolve_iteration_ids.md)
- Status keywords for builds/PRs, query DSL helpers, and
  [`od_paginate()`](https://alexseymer.github.io/onedevR/reference/od_paginate.md)
- Tibbles by default for list queries;
  [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md)
  or env-based config
- Bearer token or Basic Auth;
  [`od_request()`](https://alexseymer.github.io/onedevR/reference/od_request.md)
  escape hatch for custom endpoints
- Security: secrets are masked when printed, credentials are only sent
  to the configured host, and dependencies are audited against OSV in CI
- Workflow vignettes (issues, builds, PRs) plus getting-started and
  function map

## Security

Tokens and passwords are masked when a connection is printed,
credentials are only sent to the configured host, and the dependencies
are audited against the [OSV](https://osv.dev) database in CI. Report
vulnerabilities privately as described in
[`SECURITY.md`](https://alexseymer.github.io/onedevR/SECURITY.md).

## Design philosophy

onedevr follows the Linux principle: **small, focused, cooperating
functions, developed openly and iteratively.**

- One `od_*` function does one OneDev operation. Multi-step workflows
  are the caller’s job, built from small pieces.
- The object you act on comes first, `conn` and options last, so
  pipelines work: `145 |> od_get_issue()`.
- Results are tibbles or plain lists (JSON-shaped);
  [`od_request()`](https://alexseymer.github.io/onedevR/reference/od_request.md)
  is the escape hatch. Library code never prompts and never writes to
  stdout.
- A small, fixed dependency budget (`httr2`, `jsonlite`, `rlang`,
  `tibble`, `vctrs`, `digest`, `curl`) and no compiled code, so it runs
  wherever R runs.
- Release early, release often: small releases, all work in public, and
  every problem from real use becomes a regression test.

The rules and how they are enforced are in
[`CONTRIBUTING.md`](https://alexseymer.github.io/onedevR/CONTRIBUTING.html#design-principles-the-linux-principle).

## Design notes worth knowing up front

- **Issue / build / PR numbers are UI numbers, not internal IDs.**
  OneDev `#145` (what you see in the UI) is a different value from the
  internal REST `id`. The high-level API always takes the UI number; see
  §9 of the plan / `tod` ref formats. A number is looked up in one
  project only (the connection project, or the one named in
  `"group/project#145"` or `"PROJ-145"`).
- **Request bodies:** write functions send the one body shape of the
  OneDev REST API; a failed write is not retried in another shape.
- **Query errors:** `"Title" contains "…"` is often rejected with HTTP
  406 “Invalid query”. Use fuzzy text `~text~` and board-exact state
  names; check `od_get_query_description("issue")`.
- **Custom issue fields are installation-specific.** There’s no fixed
  schema; `fields` is treated as a named list.
- **Connections:** pass `conn = od_connection(...)` per call, or
  `od_set_connection(conn)` for a package default. Env vars remain the
  fallback. Bearer token is default; Basic Auth via
  `username`/`password` (or `ONEDEV_USERNAME` / `ONEDEV_PASSWORD`).
- **List queries return tibbles** by default
  ([`od_query_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_issues.md),
  etc.). Use `as_tibble = FALSE` or `options(onedevr.as_tibble = FALSE)`
  for raw lists. Single-object getters stay as lists.

## Contributing

Contributions are welcome via [GitHub
issues](https://github.com/alexseymer/onedevR/issues) and pull requests.
Full detail is in
[`CONTRIBUTING.md`](https://alexseymer.github.io/onedevR/CONTRIBUTING.md).

1.  **Fork** [alexseymer/onedevR](https://github.com/alexseymer/onedevR)
    and clone your fork.

2.  **Install** development dependencies:
    `devtools::install_deps(dependencies = TRUE)`.

3.  **Branch** from `main` (`feature/…` or `fix/…`). Direct pushes to
    `main` are blocked; changes land through a PR with CI green.

4.  **Change** code under `R/` only (never edit `man/*.Rd` or
    `NAMESPACE` by hand). Follow the Linux-style rules in
    [`CONTRIBUTING.md`](https://alexseymer.github.io/onedevR/CONTRIBUTING.html#design-principles-the-linux-principle):
    one `od_*` function per OneDev operation, object first / `conn`
    last, no prompts, no stdout from library code.

5.  **Document and test** before opening a PR:

    ``` r

    devtools::document()
    devtools::test()          # offline unit tests (no OneDev required)
    devtools::check(args = "--no-manual")
    pkgdown::check_pkgdown()  # every export listed in _pkgdown.yml
    ```

    New exports need roxygen with an example, a `_pkgdown.yml` entry, at
    least one offline test, and a `NEWS.md` note. Live checks against a
    disposable OneDev project are optional: see
    [`LIVE-TESTS.md`](https://alexseymer.github.io/onedevR/LIVE-TESTS.md)
    and `scripts/smoke-exports.R`.

6.  **Open a pull request** against `main`. Use an imperative title;
    keep one topic per PR. CI (`R-CMD-check`, `pkgdown`, `security`)
    must pass.

Bug reports with a short reproducible example help most. Prefer
[`tod`](https://github.com/theonedev/tod) conventions for OneDev API
shapes over inventing new ones.

## License

MIT — see
[`LICENSE.md`](https://alexseymer.github.io/onedevR/LICENSE.md).
