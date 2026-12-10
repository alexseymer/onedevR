# Sprint notes — infra (F2 + F6)

## NEWS bullets

* `od_query_issues()`, `od_query_pull_requests()`, and `od_query_builds()` gain
  a `project = NULL` argument that adds the matching OneDev project criterion
  (`"Project" is "…"` for issues/builds; `"Target Project" is "…"` for pull
  requests). `NULL` keeps the previous instance-wide behaviour. Shared helper
  `.od_list_query()` parenthesises the user query and keeps any `order by …`
  suffix outside the parentheses when combining filters.
* `od_connection(ca_file = )` and `od_get_config()` (`ONEDEV_TRUST_CERTS_FILE`)
  apply a custom CA PEM via curl `cainfo`. Prefer this over `insecure_ssl`.
  Unlike tod (which appends to the system trust store), `cainfo` replaces the
  system bundle — include both system and custom certs in the file if needed.

## `_pkgdown.yml` (no new exports)

* Connection: existing `od_connection`, `od_get_config` (new `ca_file` field/arg).
* Issues / builds / pull requests: existing `od_query_issues`,
  `od_query_builds`, `od_query_pull_requests` (new `project` arg only).

## Feature status

### F2 (#63) — list-query builder + `project`
**done.** `.od_list_query()` / `.od_project_list_clause()` in `R/utils.R`;
`project` wired on the three list helpers. Criteria per task: issues+builds
`"Project"`, PRs `"Target Project"`. Offline builder and list-query tests in
`tests/testthat/test-sprint-infra.R`. Live “all results carry the project”
check not run (workers must not hit the server).

### F6 (#67) — custom CA file
**done.** `ca_file` on `od_connection` / `od_get_config`
(`ONEDEV_TRUST_CERTS_FILE`); applied in `.od_prepare_request()` with
`httr2::req_options(cainfo = )`. Missing file errors at validate and request
time. Difference vs tod (replace vs append) documented on `od_connection()`.
Example env files mention `ONEDEV_TRUST_CERTS_FILE`.

## Coordinator follow-ups

* `NEWS.md`, `TOD-PARITY.md` rows for F2/F6, and `devtools::document()` /
  man pages (workers must not edit those).
* Optional live test that `project =` scopes each list helper.
