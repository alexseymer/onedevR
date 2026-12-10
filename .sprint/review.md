# Adversarial review of `integration/tod-parity` (3e7aa04)

Branch `sprint/cloud-review`. Tests: `tests/testthat/test-sprint-review.R`.
No OneDev server was available: "proven" means proven against stubs (or a local
HTTP server) for the client's behaviour, never for the server's.

Run with R 4.5.0 in a UTF-8 locale: 938 passed, 0 failed, 32 skipped (29 live,
3 open findings). In the C locale two older tests fail on non-ASCII text, before
and after these changes. `R CMD check` and pkgdown were not run.

## Proven and fixed

| # | Severity | Finding |
|---|---|---|
| 1 | High | Ids went into the URL unchecked and curl resolves `..`. `od_delete_user_ssh_key("../issues/283")` sent `DELETE /~api/issues/283` with the token (seen on a local server). Same for webhook, pack and commit ids, artifact paths, project paths (including `path#n`), and `use_internal_id = TRUE`. |
| 2 | High | Number resolution used the response cache. After an issue moved or a number was reused, writes by number went to the previously cached item for up to the TTL. |
| 3 | High | `od_get_config()` returned a plain list, so printing it (or `str()`) showed the token and password. |
| 4 | High | A host without a scheme (`git.example.test`) was requested over plain `http`, sending the token unencrypted. Now `https`; anyone who relied on this for a plain-http server must write `http://`. |
| 5 | Medium | A fractional number was rounded to 7 digits: `1234567.5` addressed item `1234568`, `145.0000001` item `145`. |
| 6 | Medium | A numeric `project_path` (project named `2024`) was used as project id 2024, so `od_create_issue()` would write into another project. Assumes OneDev allows all-digit project names. |
| 7 | Medium | `od_add_issue_iterations("other/proj#5", "Sprint 1")` looked the name up in the connection project and sent that project's iteration id to the other project's issue. |
| 8 | Medium | `od_write_log_file()` emptied the target file before resolving the build; a wrong number or failed download destroyed it. |
| 9 | Low | The resolver did not compare the number of a hit with the number asked for. |
| 10 | Low | Cache keys joined query values with `&`: `od_get_file("main&file=a", "b")` and `od_get_file("main", "a&file=b")` shared an entry. |
| 11 | Low | `.od_post_value(array = TRUE)` sent a named vector as an object; `.od_tod()` silently dropped vector query values and all but the first line of a vector body. No current caller does this. |
| 12 | Low | `od_add_group_member(g, NA)` looked up a user named `NA`. |
| 13 | Low | `od_connection(project_id = 100000)` became `1e+05` (every lookup failed). |

## Proven, left open (needs a decision)

Skipped tests named `OPEN:`; run with `ONEDEVR_REVIEW_OPEN=1` to see them fail.

1. **Medium: board queries are not scoped to the project.**
   `od_query_board_issues()` sends only the board's query, and `GET /issues` is
   instance-wide. Feeding the returned `$number` into `od_issue_*()` or
   `od_batch_*()` then changes the connection project's item with that number.
   The right clause depends on whether a board includes child projects.
2. **Medium: failed creates are sent again.** `.od_request_with_variants()`
   retries with the next body shape on any error, including a timeout after the
   server already created the issue, so `od_create_issue()` can create it twice.
   Retrying only on a rejected body needs the server's status for that.
3. **Low: writes do not drop cached reads.** With the cache on, reading an item
   after changing it returns the old value. `od_clear_cache()` is the documented
   workaround.

## Suspected, not proven (no test)

- `od_create_pull_request()` returns the raw `POST /pulls` reply. If that is the
  internal id, as for issues, then `od_merge_pull_request(created)` reads it as a
  UI number and merges a different pull request. The docs promise a parsed pull
  request. Check live; if so, fetch it as `od_create_issue()` does.
- `od_get_pull_request_issues()` and `od_run_job()` return internal ids. Passing
  them on without `use_internal_id = TRUE` addresses another item (documented).
- Vector input uses only the first element: `od_merge_pull_request(c(1, 2))`
  merges 1 and says nothing about 2.
- `od_resolve_iteration_ids(17.9)` truncates to 17.
- `od_stream_query_results()` ignores `conn` if the fetcher has no `conn`
  argument, so the fetcher uses its default connection.
- A same-host redirect would turn a POST into a GET and report success.

## Checked, no defect found

- Redirects to another origin: libcurl 8.14.1 did not forward Bearer or Basic
  credentials to a different port (local server).
- Absolute URLs in `od_request()` and `od_download()`: userinfo, backslash,
  other-port and lookalike-host variants are refused.
- Query injection through references: quotes and wildcards are rejected, and
  hits are checked against the project.
- The cache is partitioned by credentials; `.od_tod(changes_data = TRUE)` is
  never cached.
