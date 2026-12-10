# tod parity

**Project goal (set 2026-12-10):** onedevr covers the full functionality
of [`tod`](https://github.com/theonedev/tod), the official OneDev CLI.
Every `tod` command that talks to a OneDev server has an `od_*` function
(or a documented combination of them) with the same options. This file
is the tracking list; agents keep it current with every change.

Baseline: tod **v4.6.1** (commit `959a554`, 2026-12-07), OneDev server
**17.2.11** (the verification instance; its `/~api/tod/check-version`
requires tod \>= 4.6.1). Source of the command list: tod `cli.md` and
`*_commands.go`.

## Rules for agents

1.  **Status values:** `done` (all tod options covered and tested),
    `partial` (function exists, options missing; listed in the Gap
    column), `missing`, `local` (works on a local Git checkout; in
    scope, phase 4), `excluded` (decided against; do not add).
2.  **Endpoint choice:** use the public REST API
    (`GET <host>/~api/help`) when it offers the operation. Use
    `/~api/tod/<operation>` only where REST has no equivalent (code
    problems, unit test reports, valid fields/links/labels,
    requirements, patch info, time parsing). tod endpoints are versioned
    with tod (`minRequiredTodVersion`), so name the tod endpoint in
    `@endpoint` and in `NEWS.md`, and add a live test.
3.  **Definition of Done adds:** a change that closes or narrows a gap
    updates the row here in the same PR. A new tod release is checked
    against this file (`git log` of tod since the baseline commit) and
    the baseline line is bumped.
4.  **Linux principle still applies:** one `od_*` function per OneDev
    operation. A tod command with several options may map to several
    functions (for example `tod pr edit` → one setter per property).
5.  **Order:** follow the “Order” section below; one topic per branch.

## Matrix

### `tod issue`

| tod | onedevr | Status | Gap |
|----|----|----|----|
| `issue list` (`--project --query --offset --count`) | [`od_query_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_issues.md) | partial | no `project` argument; the query covers the whole instance unless `"Project" is "…"` is added |
| `issue get <ref>` | [`od_get_issue()`](https://alexseymer.github.io/onedevR/reference/od_get_issue.md) | partial | refs: only `n`/`#n` in the connection project; no `project#n`, no `KEY-n` |
| `issue get-comments` | [`od_get_issue_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_comments.md) | done |  |
| `issue create` | [`od_create_issue()`](https://alexseymer.github.io/onedevR/reference/od_create_issue.md) | partial | no `project`, `own_estimated_time`, `confidential`, attachments |
| `issue edit` | [`od_issue_set_title()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_title.md), [`od_issue_set_description()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_description.md), [`od_issue_set_fields()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_fields.md), [`od_add_issue_iterations()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_iterations.md) | partial | no setter for confidential, own estimated time; iterations can only be added, not set |
| `issue change-state` | [`od_issue_transition_state()`](https://alexseymer.github.io/onedevR/reference/od_issue_transition_state.md) | partial | no `comment`, no `fields` |
| `issue link` / `unlink` | — | missing | REST `/issue-links` |
| `issue get-valid-links` | — | missing | tod `get-valid-issue-links` |
| `issue add-comment` | [`od_add_issue_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_comment.md) | partial | no attachments |
| `issue edit-comment` | — | missing |  |
| `issue log-work` | — | missing | REST `/issue-works` or tod `log-work` |
| `issue create-branch` | — | missing | tod `ensure-issue-branch` |
| `issue get-query-description` | `od_get_query_description("issue")` | done |  |
| `issue get-valid-fields` | — | missing | [`od_get_issue_fields()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_fields.md) returns one issue’s values, not the field catalogue (tod `get-valid-issue-fields`) |
| `issue checkout`, `issue current-reference` | — | local |  |

### `tod pr`

| tod | onedevr | Status | Gap |
|----|----|----|----|
| `pr list` | [`od_query_pull_requests()`](https://alexseymer.github.io/onedevR/reference/od_query_pull_requests.md) | partial | no `project` argument |
| `pr get` | [`od_get_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request.md) | partial | refs as for issues |
| `pr get-comments` | [`od_get_pull_request_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_comments.md) | done |  |
| `pr get-code-comments` | — | missing |  |
| `pr get-builds` | — | missing | REST `/pulls/{id}/current-builds` |
| `pr get-patch` (`--for-code-review`) | — | missing | tod `get-pull-request-patch-info` |
| `pr create` | [`od_create_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_create_pull_request.md) | partial | no `labels`, `merge_strategy` |
| `pr get-title-and-description-requirement` | — | missing |  |
| `pr get-commit-message-requirement` | — | missing |  |
| `pr edit` | [`od_pull_request_set_title()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_set_title.md), [`od_pull_request_set_description()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_set_description.md) | partial | no assignees, add/remove reviewer, labels, merge strategy, auto-merge (all in REST `/pulls/{id}/…`) |
| `pr approve <update-id>` | [`od_approve_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_approve_pull_request.md) | partial | no review summary; **suspected bug:** REST path is `/pulls/{updateId}/approve`, onedevr sends the request id |
| `pr request-changes <update-id>` | [`od_request_pull_request_changes()`](https://alexseymer.github.io/onedevR/reference/od_request_pull_request_changes.md) | partial | same as approve |
| `pr merge` | [`od_merge_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_merge_pull_request.md) | partial | no commit message |
| `pr discard` | [`od_discard_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_discard_pull_request.md) | partial | no comment |
| `pr add-comment` | [`od_add_pull_request_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_pull_request_comment.md) | partial | no attachments |
| `pr edit-comment` | — | missing |  |
| `pr add-code-comment` | — | missing |  |
| `pr get-query-description` | `od_get_query_description("pull_request")` | done |  |
| `pr checkout`, `pr current-reference` | — | local |  |

### `tod code-comment`

| tod | onedevr | Status | Gap |
|----|----|----|----|
| `code-comment add-reply` | — | missing | REST `/code-comment-replies` |
| `code-comment resolve` / `unresolve` | — | missing |  |

### `tod build`

| tod | onedevr | Status | Gap |
|----|----|----|----|
| `build list` | [`od_query_builds()`](https://alexseymer.github.io/onedevR/reference/od_query_builds.md) | partial | no `project` argument |
| `build get` | [`od_get_build()`](https://alexseymer.github.io/onedevR/reference/od_get_build.md) | done |  |
| `build get-log` | [`od_get_build_log()`](https://alexseymer.github.io/onedevR/reference/od_get_build_log.md), [`od_stream_build_log()`](https://alexseymer.github.io/onedevR/reference/od_stream_build_log.md) | done |  |
| `build get-code-problems` | — | missing | tod `get-build-code-problems` |
| `build get-unit-test-report` | — | missing | tod `get-build-unit-test-report`; `--artifact` partly via [`od_download_build_artifact()`](https://alexseymer.github.io/onedevR/reference/od_download_build_artifact.md) |
| `build get-changes-since-success` | — | missing | tod `get-previous-successful-similar-build` + patch |
| `build run --branch/--tag` (`-p key=value`) | [`od_run_job()`](https://alexseymer.github.io/onedevR/reference/od_run_job.md) | done |  |
| `build run --local` | — | local |  |
| `build cancel` | [`od_cancel_job()`](https://alexseymer.github.io/onedevR/reference/od_cancel_job.md) | done |  |
| `build get-spec-schema` | — | missing | `/~api/build-spec-schema.yml` |
| `build check-spec` | — | missing | tod `check-build-spec` |
| `build get-query-description` | `od_get_query_description("build")` | done |  |

### `tod project`

| tod | onedevr | Status | Gap |
|----|----|----|----|
| `project list` | [`od_query_projects()`](https://alexseymer.github.io/onedevR/reference/od_query_projects.md) | done |  |
| `project get` | [`od_get_project()`](https://alexseymer.github.io/onedevR/reference/od_get_project.md) | done |  |
| `project get-query-description` | `od_get_query_description("project")` | done |  |
| `project current` | — | local |  |

### `tod config` and miscellaneous

| tod | onedevr | Status | Gap |
|----|----|----|----|
| `config set/get/path` | [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md), [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md), `.Renviron` | partial | no `trust-certs-file` (custom CA); only `insecure_ssl` |
| `get-login-name [--user]` | [`od_whoami()`](https://alexseymer.github.io/onedevR/reference/od_whoami.md), [`od_get_user()`](https://alexseymer.github.io/onedevR/reference/od_get_user.md) | done |  |
| `get-unix-timestamp` | — | missing | tod `get-unix-timestamp` |
| `get-valid-labels` | — | missing |  |
| `get-commit-message-requirement` | — | missing |  |
| `download` | [`od_download()`](https://alexseymer.github.io/onedevR/reference/od_download.md) | done |  |
| `remote`, `version` | — | local |  |
| `stack *` | — | excluded | maintainer decision 2026-12-10: local branch stacks never talk to OneDev |

## Scope

All tod features are in scope, including the local Git commands (phase
4), except `tod stack` (excluded by the maintainer on 2026-12-10).
`--*-file` flags need no counterpart: Markdown arguments are R strings.

## Feature list

Implementation plans live in the issues; the tracking issue is
[\#97](https://github.com/alexseymer/onedevR/issues/97).

| ID | Issue | Feature | tod | R | Depends on |
|----|----|----|----|----|----|
| F0 | [\#61](https://github.com/alexseymer/onedevR/issues/61) | **done** (PR \#98): number resolution could return an item from another project | all commands that take `<ref>` | [`od_resolve_issue_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_issue_id.md), [`od_resolve_build_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_build_id.md), [`od_resolve_pull_request_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_pull_request_id.md) | — |
| F1 | [\#62](https://github.com/alexseymer/onedevR/issues/62) | Reference parser: accept `n`, `#n`, `project#n`, `KEY-n` everywhere | `<ref>` of `issue`, `pr`, `build` commands | internal `.od_ref()`, `.od_ref_path()` | F0 |
| F2 | [\#63](https://github.com/alexseymer/onedevR/issues/63) | One list-query builder and a `project` argument for issue, PR and build lists | `issue list`, `pr list`, `build list` (`--project --query --offset --count`) | [`od_query_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_issues.md), [`od_query_pull_requests()`](https://alexseymer.github.io/onedevR/reference/od_query_pull_requests.md), [`od_query_builds()`](https://alexseymer.github.io/onedevR/reference/od_query_builds.md) gain `project = NULL` | F1 |
| F3 | [\#64](https://github.com/alexseymer/onedevR/issues/64) | Shared transport for `/~api/tod/*` and server compatibility check | `check-version`, `version` | internal `.od_tod()`; exported `od_get_server_version()` | — |
| F4 | [\#65](https://github.com/alexseymer/onedevR/issues/65) | One setter helper for single-value updates | used by `issue edit` and `pr edit` | internal `.od_post_value()` | F1 |
| F5 | [\#66](https://github.com/alexseymer/onedevR/issues/66) | Attachments (`--attach`) for descriptions, comments and notes | `--attach` on issue/PR create, edit, comments, code comments, resolve notes, approve/request-changes | argument `attachments = NULL` on the affected functions | F3 |
| F6 | [\#67](https://github.com/alexseymer/onedevR/issues/67) | Custom CA certificate file (`trust-certs-file`) | `config set trust-certs-file`, `ONEDEV_TRUST_CERTS_FILE` | `od_connection(ca_file = )`, [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md) | — |
| I1 | [\#68](https://github.com/alexseymer/onedevR/issues/68) | Issue create: project, confidential, estimated time | `issue create` | `od_create_issue(..., project = NULL, confidential = NULL, own_estimated_time = NULL)` | F1 |
| I2 | [\#69](https://github.com/alexseymer/onedevR/issues/69) | Issue edit: confidential, estimated time, set iterations | `issue edit` | `od_issue_set_confidential()`, `od_issue_set_own_estimated_time()`, `od_issue_set_iterations()` | F4 |
| I3 | [\#70](https://github.com/alexseymer/onedevR/issues/70) | Issue state change with comment and fields | `issue change-state` | `od_issue_transition_state(issue_number, state, comment = NULL, fields = NULL, conn = NULL)` | F1 |
| I4 | [\#71](https://github.com/alexseymer/onedevR/issues/71) | Issue links: link, unlink, list valid link names | `issue link`, `issue unlink`, `issue get-valid-links` | `od_link_issues(issue_number, link_name, target_number)`, `od_unlink_issues()`, `od_get_issue_link_names()` | F1, F3 |
| I5 | [\#72](https://github.com/alexseymer/onedevR/issues/72) | Edit issue and pull request comments | `issue edit-comment`, `pr edit-comment` | `od_edit_issue_comment(comment_id, content)`, `od_edit_pull_request_comment(comment_id, content)` | — |
| I6 | [\#73](https://github.com/alexseymer/onedevR/issues/73) | Log work on an issue | `issue log-work` | `od_log_issue_work(issue_number, hours, note = NULL)` | F3 |
| I7 | [\#74](https://github.com/alexseymer/onedevR/issues/74) | Create the issue branch on the server | `issue create-branch` | `od_ensure_issue_branch(issue_number)` -\> branch name | F3 |
| I8 | [\#75](https://github.com/alexseymer/onedevR/issues/75) | Catalogue of valid issue fields | `issue get-valid-fields` | `od_get_issue_field_specs(project = NULL)` | F3 |
| P1 | [\#76](https://github.com/alexseymer/onedevR/issues/76) | Approve / request changes: use the update id, add a review summary | `pr approve <update-id>`, `pr request-changes <update-id>` | [`od_approve_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_approve_pull_request.md), [`od_request_pull_request_changes()`](https://alexseymer.github.io/onedevR/reference/od_request_pull_request_changes.md) gain `summary = NULL` | F1, F3 |
| P2 | [\#77](https://github.com/alexseymer/onedevR/issues/77) | Merge commit message and discard comment | `pr merge --commit-message`, `pr discard --comment` | `od_merge_pull_request(..., commit_message = NULL)`, `od_discard_pull_request(..., comment = NULL)` | F1 |
| P3 | [\#80](https://github.com/alexseymer/onedevR/issues/80) | Pull request create: labels and merge strategy | `pr create` | `od_create_pull_request(..., labels = NULL, merge_strategy = NULL)` | P5 |
| P4 | [\#81](https://github.com/alexseymer/onedevR/issues/81) | Pull request edit: assignees and reviewers | `pr edit --assignee --add-reviewer --remove-reviewer` | `od_pull_request_add_assignee()`, `od_pull_request_remove_assignee()`, `od_pull_request_add_reviewer()`, `od_pull_request_remove_reviewer()` | F1 |
| P5 | [\#79](https://github.com/alexseymer/onedevR/issues/79) | Pull request edit: labels, merge strategy, auto-merge | `pr edit --label --merge-strategy --auto-merge --auto-merge-commit-message` | `od_pull_request_add_label()`, `od_pull_request_remove_label()`, `od_pull_request_set_merge_strategy()`, `od_pull_request_set_auto_merge()` | F4, M1 |
| P6 | [\#82](https://github.com/alexseymer/onedevR/issues/82) | Code comments: list and add on a pull request | `pr get-code-comments`, `pr add-code-comment` | `od_get_pull_request_code_comments()`, `od_add_pull_request_code_comment(pull_request_number, content, file, from_line, to_line = from_line)` | F3 |
| P7 | [\#83](https://github.com/alexseymer/onedevR/issues/83) | Code comments: reply, resolve, unresolve | `code-comment add-reply|resolve|unresolve` | `od_reply_code_comment()`, `od_resolve_code_comment(comment_id, note = NULL)`, `od_unresolve_code_comment()` | — |
| P8 | [\#84](https://github.com/alexseymer/onedevR/issues/84) | Builds of a pull request | `pr get-builds` | `od_get_pull_request_builds()` | F1 |
| P9 | [\#85](https://github.com/alexseymer/onedevR/issues/85) | Pull request patch | `pr get-patch [--for-code-review]` | `od_get_pull_request_patch(pull_request_number, for_code_review = FALSE)` | F3 |
| P10 | [\#86](https://github.com/alexseymer/onedevR/issues/86) | Title, description and commit message requirements | `pr get-title-and-description-requirement`, `pr get-commit-message-requirement`, `get-commit-message-requirement` | `od_get_pull_request_description_requirement()`, `od_get_pull_request_commit_requirement()`, `od_get_commit_message_requirement(branch)` | F3 |
| B1 | [\#87](https://github.com/alexseymer/onedevR/issues/87) | Code problems of a build | `build get-code-problems` | `od_get_build_code_problems(build_number, report_name, severity = c("CRITICAL","HIGH","MEDIUM","LOW"))` | F3 |
| B2 | [\#88](https://github.com/alexseymer/onedevR/issues/88) | Unit test report and its artifacts | `build get-unit-test-report [--artifact]` | `od_get_build_unit_test_report()`, `od_download_unit_test_artifact(build_number, report_name, artifact, path)` | F3 |
| B3 | [\#89](https://github.com/alexseymer/onedevR/issues/89) | Changes since the previous successful build | `build get-changes-since-success` | `od_get_build_changes_since_success(build_number)` | P9 |
| B4 | [\#90](https://github.com/alexseymer/onedevR/issues/90) | Build spec: schema and check | `build get-spec-schema`, `build check-spec` | `od_get_build_spec_schema()`, `od_check_build_spec(content, project = NULL, branch)` | F3 |
| M1 | [\#78](https://github.com/alexseymer/onedevR/issues/78) | Valid labels and timestamp conversion | `get-valid-labels`, `get-unix-timestamp` | `od_get_valid_labels()`, `od_get_unix_timestamp(description)` | F3 |
| L1 | [\#91](https://github.com/alexseymer/onedevR/issues/91) | Infer the current project and remote from a Git checkout | `project current`, `remote` | `od_get_current_project(dir = ".")`, `od_get_git_remote(dir = ".")` | F3 |
| L2 | [\#92](https://github.com/alexseymer/onedevR/issues/92) | Current issue and pull request number from the branch | `issue current-reference`, `pr current-reference` | `od_get_current_issue_number(dir)`, `od_get_current_pull_request_number(dir)` | L1, F2 |
| L3 | [\#93](https://github.com/alexseymer/onedevR/issues/93) | Check out an issue branch or pull request | `issue checkout`, `pr checkout` (`--for-write`) | `od_checkout_issue(issue_number, dir, for_write = FALSE)`, `od_checkout_pull_request()` | L1, I7 |
| L4 | [\#94](https://github.com/alexseymer/onedevR/issues/94) | Run a job against local changes | `build run --local` | `od_run_job_local(job_name, dir = ".", params = NULL)` | L1 |

## Shared helpers

Build these once and use them everywhere: `.od_ref()` / `.od_ref_id()` /
`.od_ref_path()` (F1), `.od_list_query()` (F2), `.od_tod()` (F3),
`.od_post_value()` (F4), `.od_markdown_post()` (F5), `.od_patch()` (P9),
`.od_git()` (L1).

## Order

Phase by phase. `F0` (unscoped number lookups) is done; `F1` builds on
it and comes next in phase 0. `P1` (#76) is a suspected bug and may be
taken early.
