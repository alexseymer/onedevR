# tod parity

**Goal (set 2026-12-10):** onedevr covers the full functionality of
[`tod`](https://github.com/theonedev/tod), the official OneDev CLI, except
`tod stack`. This file is the tracking list; agents keep it current with every
change.

**Reviewed 2026-12-10** against the command and flag registrations in the tod
sources: tod **v4.6.1** (commit `959a554`, still the latest), OneDev server
**17.2.11**.

## Summary

- Every tod command except `stack` has an onedevr counterpart.
- This is not yet full parity: see "Open gaps" for options and behaviour that
  differ.
- The functions added for this goal are covered by offline tests. Automated
  live tests cover only a few of the commands; most new functions were checked
  once by hand in a scratch project, and some not at all.

## How to read the matrix

| Column | Value | Meaning |
|---|---|---|
| Parity | `full` | all tod options have a counterpart with the same effect |
| | `differs` | usable, but an option or a default behaves differently |
| | `partial` | part of the command's behaviour is missing |
| | `excluded` | decided against; do not add |
| Checked | `auto` | automated live test (`tests/testthat/test-live.R`) |
| | `hand` | called once by hand against a server, successfully |
| | `partly` | some of it checked; the note says what is not |
| | `no` | not confirmed against a server in this round |

## Matrix

### `tod issue`

| tod | onedevr | Parity | Checked | Notes |
|---|---|---|---|---|
| `list` `--project --query --offset --count` | `od_query_issues()` | differs | auto | 100 results by default (tod: 25); applies `ONEDEV_ISSUE_STATE` when no query or state is given |
| `get` | `od_get_issue()`, `od_get_issue_fields()` | differs | auto | custom fields need the second call; no `link` or `reference` in the result |
| `get-comments` | `od_get_issue_comments()` | full | auto |  |
| `create` `--description --project --field --iteration --confidential --own-estimated-time --attach` | `od_create_issue()` | differs | partly | with `attachments` the estimate must be whole hours. Estimate not checked (needs a subscription) |
| `edit` `--title --description --field --iteration --confidential --own-estimated-time --attach` | `od_issue_set_title()`, `od_issue_set_description()`, `od_issue_set_fields()`, `od_issue_set_iterations()`, `od_issue_set_confidential()`, `od_issue_set_own_estimated_time()` | full | partly | estimate not checked (needs a subscription); setting iterations only checked by clearing them |
| `change-state` `--comment --field` | `od_issue_transition_state()` | full | partly | state change `auto`, comment `hand`, fields not checked |
| `link, unlink` | `od_link_issues()`, `od_unlink_issues()` | full | hand |  |
| `get-valid-links` | `od_get_issue_link_names()` | full | hand |  |
| `add-comment` `--attach` | `od_add_issue_comment()` | full | hand |  |
| `edit-comment` `--attach` | `od_edit_issue_comment()` | full | hand |  |
| `log-work` `--comment` | `od_log_issue_work()` | full | no | needs a OneDev subscription |
| `create-branch` | `od_ensure_issue_branch()` | full | hand |  |
| `checkout` `--for-write` | `od_checkout_issue()` | full | partly | `for_write = TRUE` not checked |
| `current-reference` | `od_get_current_issue_number()` | full | hand |  |
| `get-query-description` | `od_get_query_description()` | full | hand |  |
| `get-valid-fields` `--project` | `od_get_issue_field_specs()` | full | hand |  |

### `tod pr`

| tod | onedevr | Parity | Checked | Notes |
|---|---|---|---|---|
| `list` `--project --query --offset --count` | `od_query_pull_requests()` | differs | auto | 100 results by default (tod: 25) |
| `get` | `od_get_pull_request()`, `od_get_pull_request_assignees()`, `od_get_pull_request_labels()` | differs | partly | assignees and labels need their own calls; no latest update id. Only an empty label list seen |
| `get-comments` | `od_get_pull_request_comments()` | full | hand |  |
| `get-code-comments` | `od_get_pull_request_code_comments()` | full | hand |  |
| `get-builds` | `od_get_pull_request_builds()` | full | partly | only an empty result seen |
| `get-patch` `--for-code-review` | `od_get_pull_request_patch()` | full | hand |  |
| `create` `--source-branch --target-branch --source-project --target-project --description --assignee --reviewer --label --merge-strategy --attach` | `od_create_pull_request()` | differs | partly | branch via `od_get_current_branch()`. Fork target, reviewers, labels and attachments not checked |
| `get-title-and-description-requirement` | `od_get_pull_request_description_requirement()` | differs | hand | branch via `od_get_current_branch()` |
| `get-commit-message-requirement` | `od_get_pull_request_commit_requirement()` | differs | hand | branch via `od_get_current_branch()` |
| `edit` `--title --description --assignee --add-reviewer --remove-reviewer --label --merge-strategy --auto-merge --auto-merge-commit-message --attach` | `od_pull_request_set_title()`, `od_pull_request_set_description()`, `od_pull_request_set_assignees()`, `od_pull_request_add_reviewer()`, `od_pull_request_remove_reviewer()`, `od_pull_request_set_labels()`, `od_pull_request_add_label()`, `od_pull_request_remove_label()`, `od_pull_request_set_merge_strategy()`, `od_pull_request_set_auto_merge()` | full | partly | reviewers, a non-empty label set and auto-merge not checked |
| `approve` `--summary --attach` | `od_approve_pull_request()` | full | no | only the refusal for a non-reviewer was seen; needs a second user |
| `request-changes` `--summary --attach` | `od_request_pull_request_changes()` | full | no | needs a second user |
| `merge` `--commit-message` | `od_merge_pull_request()` | full | no | in `scripts/smoke-exports.R`; result not rechecked |
| `discard` `--comment` | `od_discard_pull_request()` | full | hand |  |
| `add-comment` `--attach` | `od_add_pull_request_comment()` | full | hand |  |
| `edit-comment` `--attach` | `od_edit_pull_request_comment()` | full | hand |  |
| `add-code-comment` `--on-file --from-line --to-line --attach` | `od_add_pull_request_code_comment()` | full | hand |  |
| `checkout` `--for-write` | `od_checkout_pull_request()` | full | partly | `for_write = TRUE` not checked |
| `current-reference` | `od_get_current_pull_request_number()` | full | hand |  |
| `get-query-description` | `od_get_query_description()` | full | hand |  |

### `tod code-comment`

| tod | onedevr | Parity | Checked | Notes |
|---|---|---|---|---|
| `add-reply` `--attach` | `od_reply_code_comment()` | full | partly | attachments not checked |
| `resolve, unresolve` `--note --attach` | `od_set_code_comment_resolved()` | full | partly | attachments not checked |

### `tod build`

| tod | onedevr | Parity | Checked | Notes |
|---|---|---|---|---|
| `list` `--project --query --offset --count` | `od_query_builds()` | differs | auto | 100 results by default (tod: 25) |
| `get` | `od_get_build()` | full | auto |  |
| `get-log` | `od_get_build_log()`, `od_stream_build_log()` | full | auto |  |
| `get-code-problems` | `od_get_build_code_problems()` | full | no | no report in the scratch project |
| `get-unit-test-report` `--artifact` | `od_get_build_unit_test_report()`, `od_download_unit_test_artifact()` | full | no | no report in the scratch project |
| `get-changes-since-success` | `od_get_build_changes_since_success()` | full | no | no earlier successful build |
| `run` `--branch --tag --project -p` | `od_run_job()`, `od_wait_for_build()` | full | hand | two calls: queue, then follow the log; checked again 2026-12-22. On a commit that already has a build, OneDev re-runs that build and returns its id |
| `run` `--local` | `od_run_job_local()`, `od_wait_for_build()` | full | partly | waiting on a local run not checked |
| `cancel` | `od_cancel_job()` | full | partly | request accepted (2026-12-22); the job finished too fast to show the effect |
| `get-spec-schema` | `od_get_build_spec_schema()` | full | hand |  |
| `check-spec` | `od_check_build_spec()` | differs | hand | takes the text and the branch, returns the upgraded text; tod reads and rewrites the file |
| `get-query-description` | `od_get_query_description()` | full | auto |  |

### `tod project`

| tod | onedevr | Parity | Checked | Notes |
|---|---|---|---|---|
| `list` `--query --offset --count` | `od_query_projects()` | differs | auto | 100 results by default (tod: 25) |
| `get` | `od_get_project()` | full | auto |  |
| `current` | `od_get_current_project()` | full | hand |  |
| `get-query-description` | `od_get_query_description()` | full | hand |  |

### `tod config and miscellaneous`

| tod | onedevr | Parity | Checked | Notes |
|---|---|---|---|---|
| `config set, get, path` | `od_connection()`, `od_get_config()` | differs | auto | tod's variables and config file are fallbacks and only read, never written; a token is never combined with a server from another source |
| `get-login-name` `--user` | `od_whoami()`, `od_get_user()` | full | hand |  |
| `get-unix-timestamp` | `od_get_unix_timestamp()` | full | hand |  |
| `get-valid-labels` | `od_get_valid_labels()` | full | partly | only an empty result seen |
| `get-commit-message-requirement` `--branch` | `od_get_commit_message_requirement()` | differs | hand | branch via `od_get_current_branch()` |
| `download` | `od_download()` | full | hand | an issue attachment saved and read back |
| `remote` | `od_get_git_remote()` | full | hand |  |
| `version` | `packageVersion("onedevr")`, `od_get_server_version()` | full | hand |  |
| `stack` | — | excluded | — | maintainer decision 2026-12-10 |

## Totals

| Parity | Rows | | Checked | Rows |
|---|---|---|---|---|
| full | 49 | | auto | 11 |
| differs | 13 | | hand | 30 |
| partial | 0 | | partly | 14 |
| excluded | 1 | | no | 7 |

## Open gaps

No known differences in behaviour that are not design decisions. Estimates
([#104](https://github.com/alexseymer/onedevR/issues/104)) and the label set
([#110](https://github.com/alexseymer/onedevR/issues/110)) were settled from the
OneDev 17.2.11 sources; see "Open checks" for what is still untested.

Closed in 0.9.0: fork target ([#105](https://github.com/alexseymer/onedevR/issues/105)), reading
assignees and labels ([#106](https://github.com/alexseymer/onedevR/issues/106)), waiting for a build ([#107](https://github.com/alexseymer/onedevR/issues/107)), appending
attachments ([#108](https://github.com/alexseymer/onedevR/issues/108)), current branch ([#109](https://github.com/alexseymer/onedevR/issues/109)), tod configuration
([#111](https://github.com/alexseymer/onedevR/issues/111)).

## Open checks

- **Needs a second user:** reviewers, approve, request changes, auto-merge.
- **Needs data in the scratch project:** labels, code problem and unit test
  reports, changes since success.
- **Needs a OneDev subscription:** estimates and work log.
- **Can be done now:** merge, an effect of `cancel` on a running build, `run --local`
  with waiting, `checkout` with `for_write`, attachments on code comment replies
  and resolve/unresolve.
  Checked by hand on 2026-12-19: comment edits with attachments, download,
  `get-login-name --user`, the commit message requirement. Smoke run of 2026-12-22
  (all exports, sandbox project): 139 ok, 23 skipped, 0 failed; the skips are
  functions whose endpoint OneDev 17.2.11 lacks, features that need a subscription
  or data, and merge.
- **Token permissions:** `add-comment` failed with a token that cannot call
  `GET /users/me` although it was checked `hand` with an admin token
  ([#114](https://github.com/alexseymer/onedevR/issues/114)). Checks are
  tracked in [#117](https://github.com/alexseymer/onedevR/issues/117).
- **Automated live tests** for the functions that are only checked `hand`.

## Differences by design

- Markdown is an R string, so there are no `--*-file` flags.
- The current project comes from the connection, not from the checkout (except
  for the functions that take `dir`).
- Functions return R objects (tibbles, lists), not the server's JSON.
- One function per operation, so `edit` commands map to several setters.

## Rules for agents

1. Use the public REST API (`GET <host>/~api/help`) where it offers the
   operation, `/~api/tod/<operation>` where it does not; name the tod endpoint in
   `@endpoint` and `NEWS.md`.
2. A change that closes or narrows a gap updates its row, the totals and "Open
   gaps" in the same pull request. `full` needs every option; `auto` needs a
   live test.
3. On a new tod release, compare the flag registrations in the Go sources with
   this file and bump the baseline.
4. One `od_*` function per OneDev operation.
5. Write live tests only in a scratch project.

## Feature list (first implementation round)

All features below are implemented; what is still different is listed under
"Open gaps". Plans are in the issues; tracking issue
[#97](https://github.com/alexseymer/onedevR/issues/97).

| ID | Issue | Feature |
|---|---|---|
| F0 | [#61](https://github.com/alexseymer/onedevR/issues/61) | Number resolution can return an item from another project |
| F1 | [#62](https://github.com/alexseymer/onedevR/issues/62) | Reference parser: accept `n`, `#n`, `project#n`, `KEY-n` everywhere |
| F2 | [#63](https://github.com/alexseymer/onedevR/issues/63) | One list-query builder and a `project` argument for issue, PR and build lists |
| F3 | [#64](https://github.com/alexseymer/onedevR/issues/64) | Shared transport for `/~api/tod/*` and server compatibility check |
| F4 | [#65](https://github.com/alexseymer/onedevR/issues/65) | One setter helper for single-value updates |
| F5 | [#66](https://github.com/alexseymer/onedevR/issues/66) | Attachments (`--attach`) for descriptions, comments and notes |
| F6 | [#67](https://github.com/alexseymer/onedevR/issues/67) | Custom CA certificate file (`trust-certs-file`) |
| I1 | [#68](https://github.com/alexseymer/onedevR/issues/68) | Issue create: project, confidential, estimated time |
| I2 | [#69](https://github.com/alexseymer/onedevR/issues/69) | Issue edit: confidential, estimated time, set iterations |
| I3 | [#70](https://github.com/alexseymer/onedevR/issues/70) | Issue state change with comment and fields |
| I4 | [#71](https://github.com/alexseymer/onedevR/issues/71) | Issue links: link, unlink, list valid link names |
| I5 | [#72](https://github.com/alexseymer/onedevR/issues/72) | Edit issue and pull request comments |
| I6 | [#73](https://github.com/alexseymer/onedevR/issues/73) | Log work on an issue |
| I7 | [#74](https://github.com/alexseymer/onedevR/issues/74) | Create the issue branch on the server |
| I8 | [#75](https://github.com/alexseymer/onedevR/issues/75) | Catalogue of valid issue fields |
| P1 | [#76](https://github.com/alexseymer/onedevR/issues/76) | Approve / request changes: use the update id, add a review summary |
| P2 | [#77](https://github.com/alexseymer/onedevR/issues/77) | Merge commit message and discard comment |
| P3 | [#80](https://github.com/alexseymer/onedevR/issues/80) | Pull request create: labels and merge strategy |
| P4 | [#81](https://github.com/alexseymer/onedevR/issues/81) | Pull request edit: assignees and reviewers |
| P5 | [#79](https://github.com/alexseymer/onedevR/issues/79) | Pull request edit: labels, merge strategy, auto-merge |
| P6 | [#82](https://github.com/alexseymer/onedevR/issues/82) | Code comments: list and add on a pull request |
| P7 | [#83](https://github.com/alexseymer/onedevR/issues/83) | Code comments: reply, resolve, unresolve |
| P8 | [#84](https://github.com/alexseymer/onedevR/issues/84) | Builds of a pull request |
| P9 | [#85](https://github.com/alexseymer/onedevR/issues/85) | Pull request patch |
| P10 | [#86](https://github.com/alexseymer/onedevR/issues/86) | Title, description and commit message requirements |
| B1 | [#87](https://github.com/alexseymer/onedevR/issues/87) | Code problems of a build |
| B2 | [#88](https://github.com/alexseymer/onedevR/issues/88) | Unit test report and its artifacts |
| B3 | [#89](https://github.com/alexseymer/onedevR/issues/89) | Changes since the previous successful build |
| B4 | [#90](https://github.com/alexseymer/onedevR/issues/90) | Build spec: schema and check |
| M1 | [#78](https://github.com/alexseymer/onedevR/issues/78) | Valid labels and timestamp conversion |
| L1 | [#91](https://github.com/alexseymer/onedevR/issues/91) | Infer the current project and remote from a Git checkout |
| L2 | [#92](https://github.com/alexseymer/onedevR/issues/92) | Current issue and pull request number from the branch |
| L3 | [#93](https://github.com/alexseymer/onedevR/issues/93) | Check out an issue branch or pull request |
| L4 | [#94](https://github.com/alexseymer/onedevR/issues/94) | Run a job against local changes |

## Shared helpers

`.od_ref()` / `.od_ref_path()` (references), `.od_list_scope()` /
`.od_list_query()` (list queries), `.od_tod()` (`/~api/tod/*`),
`.od_post_value()` (setters), `.od_markdown_post()` (attachments), `.od_patch()`
(patches), `.od_git()` (local Git).
