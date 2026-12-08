# Changelog

## onedevr 0.7.8

### Bug fixes

- [`od_list_build_artifacts()`](https://alexseymer.github.io/onedevR/reference/od_list_build_artifacts.md)
  crashed on the artifact root because OneDev returns a directory node
  with `path: null` and a `children` array. The helper now returns
  `children` when present so downloads and smoke runs can see files.

### Changes

- Added `scripts/seed-playground.R` to populate a disposable OneDev
  project (buildspec, branch, tag, iteration, board, PR, Smoke job) for
  live export smoke via `scripts/smoke-exports.R`.
- The help page of
  [`od_query_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_issues.md)
  says that the query covers the whole instance and how to scope it to
  one project (`"Project" is "group/name"`, checked live), as the help
  pages of
  [`od_query_builds()`](https://alexseymer.github.io/onedevR/reference/od_query_builds.md),
  [`od_query_pull_requests()`](https://alexseymer.github.io/onedevR/reference/od_query_pull_requests.md)
  and
  [`od_query_packages()`](https://alexseymer.github.io/onedevR/reference/od_query_packages.md)
  already do.

## onedevr 0.7.7

Review of the experimental areas against a live OneDev instance
(2026-11-29).

### Bug fixes

- [`od_issue_set_title()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_title.md)
  and
  [`od_issue_set_description()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_description.md)
  stored the text with literal quotes around it: the title `Fix login`
  came back as `"Fix login"`.
  [`od_request()`](https://alexseymer.github.io/onedevR/reference/od_request.md)
  encodes every body as JSON, so the text travelled as a JSON string,
  and the endpoints store the body as it arrives (checked live: the
  plain text with `Content-Type: application/json` is stored cleanly, a
  JSON string with quotes is not). The plain text is now sent first; the
  earlier forms remain as fallbacks for servers that parse the body.
  [`od_batch_update_issues()`](https://alexseymer.github.io/onedevR/reference/od_batch_update_issues.md)
  is fixed with them. **Issues you changed with these functions on an
  affected server have quotes around the title or description; set the
  text again to repair them.** A live test round-trips quotes, a
  backslash, an umlaut and line breaks.
- [`od_batch_transition_issues()`](https://alexseymer.github.io/onedevR/reference/od_batch_transition_issues.md)
  counted no successes (`count = 0`, “Transitioned 0 of 3 issues”)
  because OneDev answers with an empty body and `NULL` adds nothing to a
  list. It now records `issue_number` and `state` for each issue. The
  help no longer says “atomically”: the issues are changed one after the
  other, an unknown number is reported in `errors`, and the others are
  still changed (checked live).
- The live test for the build log read the `NULL` that
  [`od_stream_build_log()`](https://alexseymer.github.io/onedevR/reference/od_stream_build_log.md)
  returns on success as “not available” and always skipped. It now
  compares the lines with
  [`od_get_build_log()`](https://alexseymer.github.io/onedevR/reference/od_get_build_log.md)
  and
  [`od_write_log_file()`](https://alexseymer.github.io/onedevR/reference/od_write_log_file.md).

### Changes

- Verified live and no longer marked experimental:
  [`od_batch_create_issues()`](https://alexseymer.github.io/onedevR/reference/od_batch_create_issues.md),
  [`od_batch_update_issues()`](https://alexseymer.github.io/onedevR/reference/od_batch_update_issues.md),
  [`od_batch_transition_issues()`](https://alexseymer.github.io/onedevR/reference/od_batch_transition_issues.md),
  the cache
  ([`od_enable_cache()`](https://alexseymer.github.io/onedevR/reference/od_enable_cache.md)
  and the four related functions),
  [`od_stream_query_results()`](https://alexseymer.github.io/onedevR/reference/od_stream_query_results.md),
  [`od_chunked_foreach()`](https://alexseymer.github.io/onedevR/reference/od_chunked_foreach.md),
  [`od_stream_build_log()`](https://alexseymer.github.io/onedevR/reference/od_stream_build_log.md)
  and
  [`od_write_log_file()`](https://alexseymer.github.io/onedevR/reference/od_write_log_file.md).
  Still experimental:
  [`od_batch_link_issues_prs()`](https://alexseymer.github.io/onedevR/reference/od_batch_link_issues_prs.md)
  (the endpoint does not exist on the instance), webhooks, SSH keys, and
  adding or removing group members.
- [`od_stream_build_log()`](https://alexseymer.github.io/onedevR/reference/od_stream_build_log.md)
  does not stream: it downloads the whole log, parses it into lines and
  then calls the callback for each. The help said it avoids loading the
  log into memory; it now says what it does.
- **Deprecated:**
  [`od_parallel_query()`](https://alexseymer.github.io/onedevR/reference/od_parallel_query.md),
  [`od_map_parallel()`](https://alexseymer.github.io/onedevR/reference/od_map_parallel.md)
  and
  [`od_concurrent_stream()`](https://alexseymer.github.io/onedevR/reference/od_concurrent_stream.md).
  They never ran in parallel: the code evaluated every item with
  [`future::sequential`](https://future.futureverse.org/reference/sequential.html),
  and `max_workers` had no effect (one and four workers took the same
  time). They still work, now without `future`, and warn once per call;
  use [`lapply()`](https://rdrr.io/r/base/lapply.html). `future` is no
  longer a suggested package, and `is_future_installed()`, which only
  served the unused `future` code path, is removed.

## onedevr 0.7.6

Found by an end-to-end run against a live instance (a probe pull request
in a test project, discarded afterwards).

- [`od_add_pull_request_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_pull_request_comment.md)
  sends the current user as `userId`, as
  [`od_add_issue_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_comment.md)
  does. Without an author OneDev answers HTTP 500 for pull request
  comments too. It has the same `user` argument after `conn`, with the
  same rules: an unresolvable default author sends no `userId`, an
  unresolvable explicit `user` is an error, `user = NA` is rejected.
- Verified live with data for the first time:
  [`od_get_pull_request_issues()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_issues.md)
  returns the id of the issue named in `Fixes #N` of a commit message on
  the pull request, and
  [`od_get_issue_pull_requests()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_pull_requests.md)
  returns the pull request for that issue.
  [`od_approve_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_approve_pull_request.md)
  on one’s own pull request is answered with HTTP 406 (“You are not
  reviewer of this pull request”); add yourself as a reviewer
  (`reviewer_ids` of
  [`od_create_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_create_pull_request.md))
  first.
- Help pages of
  [`od_query_builds()`](https://alexseymer.github.io/onedevR/reference/od_query_builds.md),
  [`od_query_pull_requests()`](https://alexseymer.github.io/onedevR/reference/od_query_pull_requests.md)
  and
  [`od_query_packages()`](https://alexseymer.github.io/onedevR/reference/od_query_packages.md)
  say that the queries cover the whole instance and how to scope them to
  one project, checked live: `"Project" is "group/name"` for builds and
  packages, `"Target Project" is "group/name"` (or `"Source Project"`)
  for pull requests; `"Project"` is rejected there with HTTP 500.

## onedevr 0.7.5

Endpoints compared with the REST API description of a live OneDev
instance (`/~api/help`, 2026-11-25). Eight read functions failed against
the live server because they called endpoints that do not exist or do
not work that way.

- [`od_get_file()`](https://alexseymer.github.io/onedevR/reference/od_get_file.md)
  and
  [`od_get_file_text()`](https://alexseymer.github.io/onedevR/reference/od_get_file_text.md)
  read `GET /repositories/{id}/files` with the query parameters
  `revision` and `file`. The path-based URL answered HTTP 405. Checked
  live: the text of a file is as long as its `size`.
- [`od_get_group()`](https://alexseymer.github.io/onedevR/reference/od_get_group.md)
  and
  [`od_list_group_members()`](https://alexseymer.github.io/onedevR/reference/od_list_group_members.md)
  resolve the group name with `GET /groups/ids/{name}` and use the id (a
  numeric id is accepted as well). The name in the path answered
  HTTP 404.
  [`od_list_group_members()`](https://alexseymer.github.io/onedevR/reference/od_list_group_members.md)
  returns the memberships (`id`, `userId`, `groupId`), which is what
  OneDev has; use
  [`od_get_user()`](https://alexseymer.github.io/onedevR/reference/od_get_user.md)
  for user details.
- [`od_add_group_member()`](https://alexseymer.github.io/onedevR/reference/od_add_group_member.md)
  and
  [`od_remove_group_member()`](https://alexseymer.github.io/onedevR/reference/od_remove_group_member.md)
  create and delete a membership with `POST /memberships` and
  `DELETE /memberships/{id}`.
  [`od_remove_group_member()`](https://alexseymer.github.io/onedevR/reference/od_remove_group_member.md)
  fails if the user is not a member. Not verified live (they change
  permissions), so they stay experimental.
- [`od_get_issue_pull_requests()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_pull_requests.md)
  calls `GET /issues/{id}/pulls`.
  [`od_get_pull_request_issues()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_issues.md)
  calls `GET /pulls/{id}/fixed-issue-ids` and returns a tibble with the
  column `id` (internal issue ids), as the issues a pull request fixes.
  Both answered HTTP 404 before.
- `od_delete_user_ssh_key(ssh_key_id)` calls `DELETE /ssh-keys/{id}`.
  SSH key ids are global, so the `user` argument is gone; the old URL
  did not exist.
- [`od_list_boards()`](https://alexseymer.github.io/onedevR/reference/od_list_boards.md)
  uses the global boards (`GET /settings/issue`) when the project
  defines none, as OneDev does; before, a project without its own boards
  showed none although the UI shows one.
  [`od_get_board()`](https://alexseymer.github.io/onedevR/reference/od_get_board.md)
  and
  [`od_query_board_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_board_issues.md)
  find them too.
- [`od_list_webhooks()`](https://alexseymer.github.io/onedevR/reference/od_list_webhooks.md)
  reads `webHooks` from the project setting.
- Not offered by the verified instance:
  [`od_get_webhook()`](https://alexseymer.github.io/onedevR/reference/od_get_webhook.md),
  [`od_create_webhook()`](https://alexseymer.github.io/onedevR/reference/od_create_webhook.md),
  [`od_delete_webhook()`](https://alexseymer.github.io/onedevR/reference/od_delete_webhook.md),
  [`od_set_commit_status()`](https://alexseymer.github.io/onedevR/reference/od_set_commit_status.md),
  [`od_get_commit_statuses()`](https://alexseymer.github.io/onedevR/reference/od_get_commit_statuses.md),
  [`od_promote_build()`](https://alexseymer.github.io/onedevR/reference/od_promote_build.md),
  [`od_link_issue_to_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_link_issue_to_pull_request.md),
  [`od_unlink_issue_from_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_unlink_issue_from_pull_request.md)
  and
  [`od_batch_link_issues_prs()`](https://alexseymer.github.io/onedevR/reference/od_batch_link_issues_prs.md).
  Their help pages say so, and an HTTP 404 or 405 now carries a hint
  that the endpoint may not exist in your OneDev version.
- New `scripts/check-api-endpoints.R` compares every documented endpoint
  with `/~api/help` of a live instance (read-only). Four live tests
  cover the fixes.

## onedevr 0.7.4

Live verification against a OneDev instance (2026-11-23): query escaping
and the iteration body, plus a simpler
[`od_add_issue_iterations()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_iterations.md).

- [`od_add_issue_iterations()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_iterations.md)
  sends the iteration ids as a JSON array only. A live run (2026-11-23)
  showed that OneDev accepts `[id, ...]` and rejects the object form
  `{iterationIds: [...]}` with HTTP 400, so that second variant is
  removed. A failing call now reports the one request error instead of
  both variants, one of which was misleading. Success behaves as before.
  A new live test creates a scratch iteration, attaches it with
  [`od_add_issue_iterations()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_iterations.md)
  and with `od_create_issue(iteration_ids = )`, and removes everything
  again.
- Query escaping is verified against a live OneDev instance
  (2026-11-23). `.od_quote_query_value()` escapes `"` and `\`, and
  OneDev reads the result as one literal: an issue titled
  `onedevr live "quoted" back\slash (paren) ä` round-trips and is found
  with `"Title" contains <escaped title>`. A `state` of
  `Open" or "State" is "Closed` matches nothing, while the same text
  sent unescaped returns closed issues. Two new live tests keep this
  checked.

## onedevr 0.7.3

Fixes from an agy review of 0.7.2, each checked by hand against the
code.

- [`od_add_issue_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_comment.md):
  the argument order is `(issue_number, content, conn, user)` again, as
  in 0.7.1. 0.7.2 had put `user` before `conn`, so
  `od_add_issue_comment(145, "x", conn)` treated the connection as the
  author. Pass `user` by name. If you called it with `user` as the third
  positional argument in 0.7.2, name it (`user = "alice"`).
- [`od_add_issue_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_comment.md)
  finds the default author with one request (`GET /users/me`) instead of
  two. If that is refused it falls back to the login name, as before. If
  the current user cannot be determined or resolved, no `userId` is
  sent, as before. An explicit `user` that cannot be resolved is an
  error, and `user = NA` or a vector is rejected with a clear message.
- [`od_create_issue()`](https://alexseymer.github.io/onedevR/reference/od_create_issue.md)
  no longer loses the id when fetching the new issue fails (timeout,
  5xx). The issue exists then, so it warns and returns
  `list(id = <internal id>)`; a retry would have created a duplicate. A
  create answer that is not a numeric id (for example `""`) is returned
  as is instead of being fetched, which used to request `GET /issues/`.
- [`od_batch_create_issues()`](https://alexseymer.github.io/onedevR/reference/od_batch_create_issues.md):
  `numbers` stays aligned with `created`. A created issue without a
  number is `NA` instead of being dropped, which shifted every later
  number by one.
- `scripts/diagnose-comments.R`: the text probes post without an author
  again (raw
  [`od_request()`](https://alexseymer.github.io/onedevR/reference/od_request.md)),
  so the script can show whether the missing author is the cause.
  `with_user` uses
  [`od_add_issue_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_comment.md).
  Run live on 2026-11-23: all four text probes without author fail with
  HTTP 500 and create nothing, while `with_user` succeeds. That confirms
  the missing author as the cause.
- Tests: the create path where OneDev answers with the internal id, the
  fetch failure, positional `conn`, `user` validation, an unresolvable
  author and a partially failed batch.
- New `scripts/review-prep.sh` and a repo-level agy reviewer persona
  (`.agents/personas/agy-reviewer.md`) for repeatable reviews; no
  package code.

## onedevr 0.7.2

- Live check on 2026-11-22: all 18 live tests pass (2 skipped: the test
  project has no `README.md`, and the instance does not offer build log
  streaming). `scripts/diagnose-comments.R` posted all five probe
  comments without HTTP 500, so the comment author default below fixes
  the field error.

- Batch, parallel, streaming and cache stay in the package and remain
  experimental. Four of them now have passing live tests and say so in
  their help pages; the others are not yet verified against a live
  server.

- [`od_add_issue_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_comment.md)
  sends the current user (from
  [`od_whoami()`](https://alexseymer.github.io/onedevR/reference/od_whoami.md))
  as `userId` when `user` is not given. A comment without an author
  returned HTTP 500 on a live instance. If the current user cannot be
  determined, no `userId` is sent, as before.

- [`od_create_issue()`](https://alexseymer.github.io/onedevR/reference/od_create_issue.md)
  returns the created issue as documented. OneDev answers the create
  request with the internal id only, so the function now fetches the
  issue; before,
  [`od_batch_create_issues()`](https://alexseymer.github.io/onedevR/reference/od_batch_create_issues.md)
  reported every created issue as an error
  (`$ operator is invalid for atomic vectors`). Found by the live write
  test against a real instance.

- The getting-started vignette no longer contains an executable chunk,
  so `R CMD check` cannot run it when it tangles the vignette code (it
  failed without `ONEDEV_HOST`).

- [`od_add_issue_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_comment.md)
  has a new optional `user` argument (login name or numeric id) that is
  sent as `userId`, the author field of the documented request body
  (OneDev 17.2 REST API help). Field logs show HTTP 500 on every comment
  together with HTTP 403 on `GET /users/me`, which suggests a token
  without a user identity; naming the author explicitly may fix that.
  Without `user` nothing changes. `scripts/diagnose-comments.R` gained a
  probe that sends the author, so one run shows whether this is the
  cause.

- The Linux principle (small, focused, cooperating functions; open and
  iterative development) is now the stated design and development
  principle: see “Leitprinzip” in `project_plan.md`, “Design principles”
  in `CONTRIBUTING.md` and the README. `test-principles.R` enforces the
  mechanical rules: fixed dependency budget, object-first argument
  order, `conn` on every function that talks to OneDev, no prompts and
  no stdout output from library code, and plain data classes.

- `od_stream_query_results(progress = TRUE)` reports progress on stderr
  via [`message()`](https://rdrr.io/r/base/message.html) instead of
  writing to stdout with [`cat()`](https://rdrr.io/r/base/cat.html).

- New pull-request and issue templates ask for the checks of the
  Definition of Done and for a reproducible example.

- Documentation shortened: `ai-examples` (1,515 -\> about 240 lines) now
  keeps only patterns specific to onedevr (connections, UI numbers,
  project scope, queries and paging, return shapes, errors, escape
  hatch), and `function-map` (1,101 -\> about 790 lines) drops the
  workflow examples that the workflow vignettes already cover. Every
  remaining example is checked by the tests.

- CRAN readiness: `R CMD check --as-cran` now reports only environment
  and “new submission” notes. The `tod` URL in `DESCRIPTION` is in angle
  brackets, a dead link in the function map is fixed, and
  `CONTRIBUTING.md`, `LIVE-TESTS.md` and `REFACTORING.md` are no longer
  part of the package tarball.

- New regression tests (`test-field-log.R`) for problems seen in real
  use: non-ASCII request bodies, state names with spaces, merge-conflict
  and unrecognized-field messages, transition errors, missing iterations
  and unknown query fields.

- HTTP errors from
  [`od_request()`](https://alexseymer.github.io/onedevR/reference/od_request.md)
  and the helpers built on it are now conditions of class
  `od_http_error` (also an `error`) with the fields `status`, `method`
  and `url`. The message text is unchanged. Use
  `tryCatch(..., od_http_error = function(e) e$status)` instead of
  parsing the message.
  [`od_whoami()`](https://alexseymer.github.io/onedevR/reference/od_whoami.md)
  uses the status when it is available.

- Documentation examples that called functions with arguments that do
  not exist are fixed (`od_run_job(parameters =)` is `params`,
  `od_download_build_artifact(local_path =)` is `path`,
  `od_promote_build(promotion_name =)` is `status`, `od_request(data =)`
  is `body`, and others). A new test parses the code blocks of the
  README and vignettes and fails on unknown or surplus arguments.

## onedevr 0.7.1

Fixes and a small helper from field use against a real OneDev instance.

### Scope

- Batch, parallel, streaming, caching, webhook and SSH-key functions are
  now marked **Experimental** on their help pages and in the reference
  index: they are tested offline only and their interface may change. No
  behaviour changes.

### Fixes from the field log

- New
  [`od_whoami()`](https://alexseymer.github.io/onedevR/reference/od_whoami.md)
  returns the login name of the current user. When `GET /users/me` is
  refused (HTTP 401/403/404, as seen with some tokens), it falls back to
  the connection’s `username` (`ONEDEV_USERNAME`) and otherwise explains
  what to set.
  [`od_get_user_emails()`](https://alexseymer.github.io/onedevR/reference/od_get_user_emails.md)
  and the SSH-key helpers use the same fallback when called without a
  `user`. Setting `ONEDEV_USERNAME` together with `ONEDEV_AUTH=bearer`
  keeps token auth.
- List helpers
  ([`od_query_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_issues.md),
  [`od_query_builds()`](https://alexseymer.github.io/onedevR/reference/od_query_builds.md),
  [`od_query_pull_requests()`](https://alexseymer.github.io/onedevR/reference/od_query_pull_requests.md),
  [`od_query_projects()`](https://alexseymer.github.io/onedevR/reference/od_query_projects.md),
  [`od_query_users()`](https://alexseymer.github.io/onedevR/reference/od_query_users.md),
  [`od_query_groups()`](https://alexseymer.github.io/onedevR/reference/od_query_groups.md),
  [`od_query_packages()`](https://alexseymer.github.io/onedevR/reference/od_query_packages.md),
  [`od_list_iterations()`](https://alexseymer.github.io/onedevR/reference/od_list_iterations.md))
  now page automatically when `count` exceeds 100. OneDev rejects larger
  values with HTTP 406 “Count should not be greater than 100”; a request
  for more records is now several requests.
- HTTP error messages that contain an HTML page (for example the 500
  “Interner Fehler” page) are reduced to the page title, and every
  message is limited to 300 characters.
- [`od_add_issue_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_comment.md)
  sends only `issueId` + `content` again. The second body shape added in
  0.7.0 (`issue = list(id = ...)`) is rejected by OneDev with HTTP 400
  (unrecognized field `issue`) and only made the error message longer.
  HTTP 500 on this endpoint remains a server-side problem; the help page
  now says to check
  [`od_get_issue_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_comments.md)
  before retrying.
- New `scripts/diagnose-comments.R` posts probe comments to a scratch
  issue and reports whether the call failed and whether the comment was
  created anyway, to narrow down the HTTP 500 on `POST /issue-comments`.

## onedevr 0.7.0

### Security and vulnerability monitoring

- Raised the minimum `jsonlite` to 1.8.8: earlier versions are affected
  by RSEC-2023-3 (memory leak in the bundled yajl parser).
- New `scripts/audit-deps.R` checks installed and minimum dependency
  versions against the OSV vulnerability database. The `security`
  workflow runs it weekly, on pull requests and on demand, together with
  a secret scan (gitleaks) and CodeQL analysis of the GitHub Actions
  workflows. Dependabot keeps the workflow actions up to date. See
  `SECURITY.md` for the reporting policy.

### Documentation and build

- pkgdown builds again: the
  [`print()`](https://rdrr.io/r/base/print.html)/[`str()`](https://rdrr.io/r/utils/str.html)
  methods of `od_connection` are documented on the `od_connection` help
  page instead of in two extra topics that were missing from the
  reference index.
- Version references in README, ROADMAP, the plan and the
  getting-started vignette are consistent with the package version;
  `man/` is regenerated with roxygen2 8.1.1.
- Added an AI-assistance note to the README.
- Fixed README, function-map and workflow-vignette examples that used
  non-existent arguments (`reply_to`, field names passed as `...`), and
  the pkgdown reference index lists all exported topics.

### Tests

- Every exported function is referenced by at least one test (a guard
  test fails otherwise); new tests for the previously untested
  functions, query escaping, cache partitioning, origin checks,
  `od_error` results and the TLS warning.

### Security and correctness (review follow-up)

- Values inserted into OneDev query strings (state, iteration, UI-number
  resolution) are now quoted and escaped
  ([\#19](https://github.com/alexseymer/onedevR/issues/19)).
- [`print()`](https://rdrr.io/r/base/print.html) and
  [`str()`](https://rdrr.io/r/utils/str.html) of an `od_connection` mask
  `token` and `password`
  ([\#20](https://github.com/alexseymer/onedevR/issues/20)).
- Response caching is now partitioned by credentials, and
  [`od_request()`](https://alexseymer.github.io/onedevR/reference/od_request.md)
  uses the cache for GET requests when
  [`od_enable_cache()`](https://alexseymer.github.io/onedevR/reference/od_enable_cache.md)
  is on. Before this, the cache was never written, so
  [`od_enable_cache()`](https://alexseymer.github.io/onedevR/reference/od_enable_cache.md)
  had no effect
  ([\#21](https://github.com/alexseymer/onedevR/issues/21)).
- Absolute endpoint URLs are only accepted for the configured `host`;
  other origins are refused so credentials are never sent elsewhere
  ([\#22](https://github.com/alexseymer/onedevR/issues/22)).
- [`od_parallel_query()`](https://alexseymer.github.io/onedevR/reference/od_parallel_query.md)
  and
  [`od_map_parallel()`](https://alexseymer.github.io/onedevR/reference/od_map_parallel.md)
  return failed items classed as `od_error`; the `error` and `message`
  fields are unchanged
  ([\#24](https://github.com/alexseymer/onedevR/issues/24)).
- A one-time warning is shown when TLS verification is disabled
  ([\#25](https://github.com/alexseymer/onedevR/issues/25)).
- `test-live.R` runs in a weekly and on-demand workflow
  (`live-tests.yaml`), not on pull requests. The batch-create live test
  only runs when `ONEDEV_LIVE_ALLOW_WRITES=1`
  ([\#26](https://github.com/alexseymer/onedevR/issues/26)).
- Examples in `ai-examples` use
  [`od_query_groups()`](https://alexseymer.github.io/onedevR/reference/od_query_groups.md)
  and
  [`od_get_connection()`](https://alexseymer.github.io/onedevR/reference/od_get_connection.md);
  a test checks that README and vignettes only call exported functions
  ([\#23](https://github.com/alexseymer/onedevR/issues/23)).

### Iterations, errors and comments ([\#14](https://github.com/alexseymer/onedevR/issues/14)-#16)

- [`od_resolve_iteration_ids()`](https://alexseymer.github.io/onedevR/reference/od_resolve_iteration_ids.md)
  maps iteration names to ids;
  [`od_create_issue()`](https://alexseymer.github.io/onedevR/reference/od_create_issue.md)
  and
  [`od_add_issue_iterations()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_iterations.md)
  accept names in `iteration_ids`
  ([\#14](https://github.com/alexseymer/onedevR/issues/14)).
- HTTP 406 “Invalid query” errors include a hint on fuzzy text, board
  state names and
  [`od_get_query_description()`](https://alexseymer.github.io/onedevR/reference/od_get_query_description.md)
  ([\#15](https://github.com/alexseymer/onedevR/issues/15)).
- [`od_add_issue_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_comment.md)
  tries a second body shape and reports all variant errors on failure
  ([\#16](https://github.com/alexseymer/onedevR/issues/16)).

## onedevr 0.6.0

### Boards and project settings

- [`od_get_project_setting()`](https://alexseymer.github.io/onedevR/reference/od_get_project_setting.md)
  — `GET /projects/{id}/setting`.
- [`od_list_boards()`](https://alexseymer.github.io/onedevR/reference/od_list_boards.md)
  /
  [`od_get_board()`](https://alexseymer.github.io/onedevR/reference/od_get_board.md)
  — read `issueSetting$boardSpecs`.
- [`od_query_board_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_board_issues.md)
  — compose a board’s base/backlog query with an optional iteration
  filter, then call
  [`od_query_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_issues.md)
  (does not inject `default_issue_state`).
- [`od_get_iteration()`](https://alexseymer.github.io/onedevR/reference/od_get_iteration.md)
  — resolve an iteration by id or name.

## onedevr 0.5.2

### Bug fixes / DX

- [`od_issue_set_title()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_title.md)
  /
  [`od_issue_set_description()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_description.md)
  try the raw JSON string body first, then the object form — avoids
  OneDev accepting `list(title=)` / `list(description=)` and persisting
  the JSON literal as the title or description.
- `.od_request_with_variants()` aggregates every variant error
  (numbered) when all shapes fail, so earlier failures (e.g. unknown
  state name) are not hidden behind a bare-string Jackson
  `StateTransitionData` message.
- Docs: issue query fuzzy text (`~text~`), board-specific state names,
  UTF-8 titles from R vs Windows `cmd` codepage, and PR merge 406
  conflicts → rebase then retry.

## onedevr 0.5.1

### Dogfood hardening

- Fix `od_query_builds(status =)`: OneDev uses keyword criteria
  (`successful`, `failed`, …), not `"Status" is "..."`. Enum spellings
  like `SUCCESSFUL` map automatically.
- `od_query_pull_requests(status = "open"|"merged"|"discarded")`.
- [`od_get_query_description()`](https://alexseymer.github.io/onedevR/reference/od_get_query_description.md)
  for issue/build/PR/project DSL text.
- [`od_paginate()`](https://alexseymer.github.io/onedevR/reference/od_paginate.md)
  to walk `offset`/`count` list endpoints.
- [`od_get_file_text()`](https://alexseymer.github.io/onedevR/reference/od_get_file_text.md)
  decodes repository file content.
- Clone-url docs use actual field names `http` / `ssh`.

### Documentation

- Package hex logo at `man/figures/logo.png` (README + pkgdown
  favicons), following the usual
  [`usethis::use_logo()`](https://usethis.r-lib.org/reference/use_logo.html)
  / gitlabr layout.
- Expanded getting-started vignette (tibbles, status keywords, jobs,
  git, pagination).
- `\dontrun` examples and `@family` tags on exported helpers; pkgdown
  reference regrouped; internals use `@noRd`.

## onedevr 0.5.0

### Jobs, packages, and git

- Job control:
  [`od_run_job()`](https://alexseymer.github.io/onedevR/reference/od_run_job.md),
  [`od_rebuild_job()`](https://alexseymer.github.io/onedevR/reference/od_rebuild_job.md),
  [`od_cancel_job()`](https://alexseymer.github.io/onedevR/reference/od_cancel_job.md).
- Packages:
  [`od_query_packages()`](https://alexseymer.github.io/onedevR/reference/od_query_packages.md),
  [`od_get_pack()`](https://alexseymer.github.io/onedevR/reference/od_get_pack.md),
  [`od_get_pack_blobs()`](https://alexseymer.github.io/onedevR/reference/od_get_pack_blobs.md),
  [`od_get_pack_labels()`](https://alexseymer.github.io/onedevR/reference/od_get_pack_labels.md).
- Repository:
  [`od_list_branches()`](https://alexseymer.github.io/onedevR/reference/od_list_branches.md),
  [`od_get_branch()`](https://alexseymer.github.io/onedevR/reference/od_get_branch.md),
  [`od_get_default_branch()`](https://alexseymer.github.io/onedevR/reference/od_get_default_branch.md),
  [`od_list_tags()`](https://alexseymer.github.io/onedevR/reference/od_list_tags.md),
  [`od_get_tag()`](https://alexseymer.github.io/onedevR/reference/od_get_tag.md),
  [`od_query_commits()`](https://alexseymer.github.io/onedevR/reference/od_query_commits.md),
  [`od_get_commit()`](https://alexseymer.github.io/onedevR/reference/od_get_commit.md),
  [`od_get_file()`](https://alexseymer.github.io/onedevR/reference/od_get_file.md).

## onedevr 0.4.0

### API surface

- Projects:
  [`od_query_projects()`](https://alexseymer.github.io/onedevR/reference/od_query_projects.md)
  /
  [`od_list_projects()`](https://alexseymer.github.io/onedevR/reference/od_query_projects.md),
  [`od_get_project()`](https://alexseymer.github.io/onedevR/reference/od_get_project.md),
  [`od_get_project_clone_url()`](https://alexseymer.github.io/onedevR/reference/od_get_project_clone_url.md).
- Users:
  [`od_query_users()`](https://alexseymer.github.io/onedevR/reference/od_query_users.md),
  [`od_get_user()`](https://alexseymer.github.io/onedevR/reference/od_get_user.md),
  [`od_get_me()`](https://alexseymer.github.io/onedevR/reference/od_get_me.md),
  [`od_resolve_user_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_user_id.md),
  [`od_get_user_emails()`](https://alexseymer.github.io/onedevR/reference/od_get_user_emails.md).
- Build artifacts:
  [`od_list_build_artifacts()`](https://alexseymer.github.io/onedevR/reference/od_list_build_artifacts.md),
  [`od_download_build_artifact()`](https://alexseymer.github.io/onedevR/reference/od_download_build_artifact.md).
- Markdown/resource download with auth:
  [`od_download()`](https://alexseymer.github.io/onedevR/reference/od_download.md)
  (tod-style; OneDev has no separate issue-attachment list API).

## onedevr 0.3.0

### Ergonomics

- List/query getters return tibbles by default
  ([`od_query_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_issues.md),
  [`od_query_builds()`](https://alexseymer.github.io/onedevR/reference/od_query_builds.md),
  [`od_query_pull_requests()`](https://alexseymer.github.io/onedevR/reference/od_query_pull_requests.md),
  [`od_list_iterations()`](https://alexseymer.github.io/onedevR/reference/od_list_iterations.md),
  comment/review getters). Opt out with `as_tibble = FALSE` or
  `options(onedevr.as_tibble = FALSE)`. Helper:
  [`od_as_tibble()`](https://alexseymer.github.io/onedevR/reference/od_as_tibble.md).
- Basic Auth: `od_connection(username =, password =)` and env vars
  `ONEDEV_USERNAME` / `ONEDEV_PASSWORD` / `ONEDEV_AUTH`. Bearer remains
  the default when only a token is set.
- Roadmap open questions settled (org, prefix, license, auth, return
  format).

## onedevr 0.2.0

### API depth

- Issue comments:
  [`od_get_issue_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_comments.md),
  [`od_add_issue_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_comment.md).
- Pull request writes:
  [`od_create_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_create_pull_request.md),
  [`od_add_pull_request_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_pull_request_comment.md),
  [`od_approve_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_approve_pull_request.md),
  [`od_request_pull_request_changes()`](https://alexseymer.github.io/onedevR/reference/od_request_pull_request_changes.md),
  [`od_merge_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_merge_pull_request.md),
  [`od_discard_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_discard_pull_request.md).
- Builds:
  [`od_get_build_params()`](https://alexseymer.github.io/onedevR/reference/od_get_build_params.md),
  [`od_get_build_log()`](https://alexseymer.github.io/onedevR/reference/od_get_build_log.md)
  (parses OneDev streaming binary logs to plain text).
- Quote build status criteria as `"Status" is "..."`.

## onedevr 0.1.1

### Fixes (live OneDev hardening)

- Quote state criteria as `"State" is "..."` (unquoted `State is` is
  rejected by some OneDev query parsers).
- Resolve issue/build/PR UI numbers with fallbacks: try `path#n`, then
  `#n` / bare `n` (path-prefixed numbers return HTTP 406 on some
  instances).
- Send required `offset` / `count` query params for
  `GET /projects/{id}/iterations`.
- Live tests discover real issue/build/PR numbers instead of assuming
  `#1`.

## onedevr 0.1.0

First public release covering Phases 1–3 of the roadmap.

### Connection

- [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md),
  [`od_set_connection()`](https://alexseymer.github.io/onedevR/reference/od_set_connection.md),
  [`od_get_connection()`](https://alexseymer.github.io/onedevR/reference/od_get_connection.md)
  for explicit connections (env vars remain the fallback via
  [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)).

### Issues

- Query / get / create issues; set title, description, fields;
  transition state.
- [`od_get_issue_fields()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_fields.md),
  [`od_list_iterations()`](https://alexseymer.github.io/onedevR/reference/od_list_iterations.md),
  [`od_add_issue_iterations()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_iterations.md),
  and `iteration_ids` on
  [`od_create_issue()`](https://alexseymer.github.io/onedevR/reference/od_create_issue.md).
- UI number → internal id resolution
  ([`od_resolve_issue_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_issue_id.md)).

### Builds & pull requests

- [`od_query_builds()`](https://alexseymer.github.io/onedevR/reference/od_query_builds.md),
  [`od_get_build()`](https://alexseymer.github.io/onedevR/reference/od_get_build.md),
  [`od_resolve_build_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_build_id.md).
- [`od_query_pull_requests()`](https://alexseymer.github.io/onedevR/reference/od_query_pull_requests.md),
  [`od_get_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request.md),
  [`od_resolve_pull_request_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_pull_request_id.md),
  [`od_get_pull_request_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_comments.md),
  [`od_get_pull_request_reviews()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_reviews.md).

### Notes

- High-level helpers always take OneDev **UI numbers** (`#n`), not
  internal REST ids.
- Some write endpoints try multiple body shapes for cross-version OneDev
  compatibility.
- Live integration tests are gated behind `ONEDEV_RUN_LIVE_TESTS=1`.
