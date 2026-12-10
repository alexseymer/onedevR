# tod parity

**Project goal (set 2026-12-10):** onedevr covers the full functionality of
[`tod`](https://github.com/theonedev/tod), the official OneDev CLI. Every `tod`
command that talks to a OneDev server has an `od_*` function (or a documented
combination of them) with the same options. This file is the tracking list;
agents keep it current with every change.

Baseline: tod **v4.6.1** (commit `959a554`, 2026-12-07), OneDev server
**17.2.11** (the verification instance; its `/~api/tod/check-version` requires
tod >= 4.6.1). Source of the command list: tod `cli.md` and `*_commands.go`.

## Rules for agents

1. **Status values:** `done` (all tod options covered and tested), `partial`
   (function exists, options missing; listed in the Gap column), `missing`,
   `local` (works on a local Git checkout; in scope, phase 4), `excluded`
   (decided against; do not add).
2. **Endpoint choice:** use the public REST API (`GET <host>/~api/help`) when it
   offers the operation. Use `/~api/tod/<operation>` only where REST has no
   equivalent (code problems, unit test reports, valid fields/links/labels,
   requirements, patch info, time parsing). tod endpoints are versioned with tod
   (`minRequiredTodVersion`), so name the tod endpoint in `@endpoint` and in
   `NEWS.md`, and add a live test.
3. **Definition of Done adds:** a change that closes or narrows a gap updates
   the row here in the same PR. A new tod release is checked against this file
   (`git log` of tod since the baseline commit) and the baseline line is bumped.
4. **Linux principle still applies:** one `od_*` function per OneDev operation.
   A tod command with several options may map to several functions (for
   example `tod pr edit` → one setter per property).
5. **Order:** follow the "Order" section below; one topic per branch.

## Matrix

### `tod issue`

| tod | onedevr | Status | Gap |
|---|---|---|---|
| `issue list` (`--project --query --offset --count`) | `od_query_issues()` | done | |
| `issue get <ref>` | `od_get_issue()` | done | |
| `issue get-comments` | `od_get_issue_comments()` | done | |
| `issue create` | `od_create_issue()` | done | attachments experimental, not verified live; `own_estimated_time` needs a OneDev subscription and is not verified live |
| `issue edit` | `od_issue_set_title()`, `od_issue_set_description()`, `od_issue_set_fields()`, `od_issue_set_confidential()`, `od_issue_set_own_estimated_time()`, `od_issue_set_iterations()` | done | attachments experimental, not verified live; estimated time needs a OneDev subscription and is not verified live |
| `issue change-state` | `od_issue_transition_state()` | done | |
| `issue link` / `unlink` | `od_link_issues()`, `od_unlink_issues()` | done | |
| `issue get-valid-links` | `od_get_issue_link_names()` | done | |
| `issue add-comment` | `od_add_issue_comment()` | done | attachments experimental, not verified live |
| `issue edit-comment` | `od_edit_issue_comment()` | done | attachments experimental, not verified live |
| `issue log-work` | `od_log_issue_work()` | done | time tracking needs a OneDev subscription and is not verified live |
| `issue create-branch` | `od_ensure_issue_branch()` | done | |
| `issue get-query-description` | `od_get_query_description("issue")` | done | |
| `issue get-valid-fields` | `od_get_issue_field_specs()` | done | |
| `issue checkout`, `issue current-reference` | `od_checkout_issue()`, `od_get_current_issue_number()` | done | |

### `tod pr`

| tod | onedevr | Status | Gap |
|---|---|---|---|
| `pr list` | `od_query_pull_requests()` | done | |
| `pr get` | `od_get_pull_request()` | done | |
| `pr get-comments` | `od_get_pull_request_comments()` | done | |
| `pr get-code-comments` | `od_get_pull_request_code_comments()` | done | |
| `pr get-builds` | `od_get_pull_request_builds()` | done | |
| `pr get-patch` (`--for-code-review`) | `od_get_pull_request_patch()` | done | |
| `pr create` | `od_create_pull_request()` | done | `labels`, `merge_strategy`, and attachments experimental, not verified live |
| `pr get-title-and-description-requirement` | `od_get_pull_request_description_requirement()` | done | |
| `pr get-commit-message-requirement` | `od_get_pull_request_commit_requirement()` | done | |
| `pr edit` | `od_pull_request_set_title()`, `od_pull_request_set_description()`, `od_pull_request_add_assignee()`, `od_pull_request_remove_assignee()`, `od_pull_request_add_reviewer()`, `od_pull_request_remove_reviewer()`, `od_pull_request_add_label()`, `od_pull_request_remove_label()`, `od_pull_request_set_merge_strategy()`, `od_pull_request_set_auto_merge()` | done | labels, merge strategy, auto-merge, and attachments experimental, not verified live |
| `pr approve <update-id>` | `od_approve_pull_request()` | done | attachments experimental, not verified live |
| `pr request-changes <update-id>` | `od_request_pull_request_changes()` | done | attachments experimental, not verified live |
| `pr merge` | `od_merge_pull_request()` | done | |
| `pr discard` | `od_discard_pull_request()` | done | |
| `pr add-comment` | `od_add_pull_request_comment()` | done | attachments experimental, not verified live |
| `pr edit-comment` | `od_edit_pull_request_comment()` | done | attachments experimental, not verified live |
| `pr add-code-comment` | `od_add_pull_request_code_comment()` | done | attachments experimental, not verified live |
| `pr get-query-description` | `od_get_query_description("pull_request")` | done | |
| `pr checkout`, `pr current-reference` | `od_checkout_pull_request()`, `od_get_current_pull_request_number()` | done | |

### `tod code-comment`

| tod | onedevr | Status | Gap |
|---|---|---|---|
| `code-comment add-reply` | `od_reply_code_comment()` | done | attachments experimental, not verified live |
| `code-comment resolve` / `unresolve` | `od_resolve_code_comment()`, `od_unresolve_code_comment()` | done | attachments experimental, not verified live |

### `tod build`

| tod | onedevr | Status | Gap |
|---|---|---|---|
| `build list` | `od_query_builds()` | done | |
| `build get` | `od_get_build()` | done | |
| `build get-log` | `od_get_build_log()`, `od_stream_build_log()` | done | |
| `build get-code-problems` | `od_get_build_code_problems()` | done | |
| `build get-unit-test-report` | `od_get_build_unit_test_report()`, `od_download_unit_test_artifact()` | done | |
| `build get-changes-since-success` | `od_get_build_changes_since_success()` | done | |
| `build run --branch/--tag` (`-p key=value`) | `od_run_job()` | done | |
| `build run --local` | `od_run_job_local()` | done | |
| `build cancel` | `od_cancel_job()` | done | |
| `build get-spec-schema` | `od_get_build_spec_schema()` | done | |
| `build check-spec` | `od_check_build_spec()` | done | |
| `build get-query-description` | `od_get_query_description("build")` | done | |

### `tod project`

| tod | onedevr | Status | Gap |
|---|---|---|---|
| `project list` | `od_query_projects()` | done | |
| `project get` | `od_get_project()` | done | |
| `project get-query-description` | `od_get_query_description("project")` | done | |
| `project current` | `od_get_current_project()` | done | |

### `tod config` and miscellaneous

| tod | onedevr | Status | Gap |
|---|---|---|---|
| `config set/get/path` | `od_connection()`, `od_get_config()`, `.Renviron` | done | |
| `get-login-name [--user]` | `od_whoami()`, `od_get_user()` | done | |
| `get-unix-timestamp` | `od_get_unix_timestamp()` | done | |
| `get-valid-labels` | `od_get_valid_labels()` | done | |
| `get-commit-message-requirement` | `od_get_commit_message_requirement()` | done | |
| `download` | `od_download()` | done | |
| `remote`, `version` | `od_get_git_remote()`, `od_get_server_version()` | done | |
| `stack *` | — | excluded | maintainer decision 2026-12-10: local branch stacks never talk to OneDev |

## Scope

All tod features are in scope, including the local Git commands (phase 4),
except `tod stack` (excluded by the maintainer on 2026-12-10).
`--*-file` flags need no counterpart: Markdown arguments are R strings.

## Feature list

Implementation plans live in the issues; the tracking issue is
[#97](https://github.com/alexseymer/onedevR/issues/97).

| ID | Issue | Feature | tod | R | Depends on |
|---|---|---|---|---|---|
| F0 | [#61](https://github.com/alexseymer/onedevR/issues/61) | **done** (PR #98): number resolution could return an item from another project | all commands that take `<ref>` | `od_resolve_issue_id()`, `od_resolve_build_id()`, `od_resolve_pull_request_id()` | — |
| F1 | [#62](https://github.com/alexseymer/onedevR/issues/62) | **done**: Reference parser: accept `n`, `#n`, `project#n`, `KEY-n` everywhere | `<ref>` of `issue`, `pr`, `build` commands | internal `.od_ref()`, `.od_ref_path()` | F0 |
| F2 | [#63](https://github.com/alexseymer/onedevR/issues/63) | **done**: One list-query builder and a `project` argument for issue, PR and build lists | `issue list`, `pr list`, `build list` (`--project --query --offset --count`) | `od_query_issues()`, `od_query_pull_requests()`, `od_query_builds()` gain `project = NULL` | F1 |
| F3 | [#64](https://github.com/alexseymer/onedevR/issues/64) | **done**: Shared transport for `/~api/tod/*` and server compatibility check | `check-version`, `version` | internal `.od_tod()`; exported `od_get_server_version()` | — |
| F4 | [#65](https://github.com/alexseymer/onedevR/issues/65) | **done**: One setter helper for single-value updates | used by `issue edit` and `pr edit` | internal `.od_post_value()` | F1 |
| F5 | [#66](https://github.com/alexseymer/onedevR/issues/66) | **done** (experimental, not verified live): Attachments (`--attach`) for descriptions, comments and notes | `--attach` on issue/PR create, edit, comments, code comments, resolve notes, approve/request-changes | argument `attachments = NULL` on the affected functions | F3 |
| F6 | [#67](https://github.com/alexseymer/onedevR/issues/67) | **done**: Custom CA certificate file (`trust-certs-file`) | `config set trust-certs-file`, `ONEDEV_TRUST_CERTS_FILE` | `od_connection(ca_file = )`, `od_get_config()` | — |
| I1 | [#68](https://github.com/alexseymer/onedevR/issues/68) | **done**: Issue create: project, confidential, estimated time (subscription required; not verified live) | `issue create` | `od_create_issue(..., project = NULL, confidential = NULL, own_estimated_time = NULL)` | F1 |
| I2 | [#69](https://github.com/alexseymer/onedevR/issues/69) | **done**: Issue edit: confidential, estimated time, set iterations (estimated time needs a subscription; not verified live) | `issue edit` | `od_issue_set_confidential()`, `od_issue_set_own_estimated_time()`, `od_issue_set_iterations()` | F4 |
| I3 | [#70](https://github.com/alexseymer/onedevR/issues/70) | **done**: Issue state change with comment and fields | `issue change-state` | `od_issue_transition_state(issue_number, state, comment = NULL, fields = NULL, conn = NULL)` | F1 |
| I4 | [#71](https://github.com/alexseymer/onedevR/issues/71) | **done**: Issue links: link, unlink, list valid link names | `issue link`, `issue unlink`, `issue get-valid-links` | `od_link_issues(issue_number, link_name, target_number)`, `od_unlink_issues()`, `od_get_issue_link_names()` | F1, F3 |
| I5 | [#72](https://github.com/alexseymer/onedevR/issues/72) | **done**: Edit issue and pull request comments | `issue edit-comment`, `pr edit-comment` | `od_edit_issue_comment(comment_id, content)`, `od_edit_pull_request_comment(comment_id, content)` | — |
| I6 | [#73](https://github.com/alexseymer/onedevR/issues/73) | **done**: Log work on an issue (needs a OneDev subscription; not verified live) | `issue log-work` | `od_log_issue_work(issue_number, hours, note = NULL)` | F3 |
| I7 | [#74](https://github.com/alexseymer/onedevR/issues/74) | **done**: Create the issue branch on the server | `issue create-branch` | `od_ensure_issue_branch(issue_number)` -> branch name | F3 |
| I8 | [#75](https://github.com/alexseymer/onedevR/issues/75) | **done**: Catalogue of valid issue fields | `issue get-valid-fields` | `od_get_issue_field_specs(project = NULL)` | F3 |
| P1 | [#76](https://github.com/alexseymer/onedevR/issues/76) | **done**: Approve / request changes: use the update id, add a review summary | `pr approve <update-id>`, `pr request-changes <update-id>` | `od_approve_pull_request()`, `od_request_pull_request_changes()` gain `summary = NULL` | F1, F3 |
| P2 | [#77](https://github.com/alexseymer/onedevR/issues/77) | **done**: Merge commit message and discard comment | `pr merge --commit-message`, `pr discard --comment` | `od_merge_pull_request(..., commit_message = NULL)`, `od_discard_pull_request(..., comment = NULL)` | F1 |
| P3 | [#80](https://github.com/alexseymer/onedevR/issues/80) | **done** (experimental, not verified live): Pull request create: labels and merge strategy | `pr create` | `od_create_pull_request(..., labels = NULL, merge_strategy = NULL)` | P5 |
| P4 | [#81](https://github.com/alexseymer/onedevR/issues/81) | **done**: Pull request edit: assignees and reviewers | `pr edit --assignee --add-reviewer --remove-reviewer` | `od_pull_request_add_assignee()`, `od_pull_request_remove_assignee()`, `od_pull_request_add_reviewer()`, `od_pull_request_remove_reviewer()` | F1 |
| P5 | [#79](https://github.com/alexseymer/onedevR/issues/79) | **done** (experimental, not verified live): Pull request edit: labels, merge strategy, auto-merge | `pr edit --label --merge-strategy --auto-merge --auto-merge-commit-message` | `od_pull_request_add_label()`, `od_pull_request_remove_label()`, `od_pull_request_set_merge_strategy()`, `od_pull_request_set_auto_merge()` | F4, M1 |
| P6 | [#82](https://github.com/alexseymer/onedevR/issues/82) | **done**: Code comments: list and add on a pull request | `pr get-code-comments`, `pr add-code-comment` | `od_get_pull_request_code_comments()`, `od_add_pull_request_code_comment(pull_request_number, content, file, from_line, to_line = from_line)` | F3 |
| P7 | [#83](https://github.com/alexseymer/onedevR/issues/83) | **done**: Code comments: reply, resolve, unresolve | `code-comment add-reply|resolve|unresolve` | `od_reply_code_comment()`, `od_resolve_code_comment(comment_id, note = NULL)`, `od_unresolve_code_comment()` | — |
| P8 | [#84](https://github.com/alexseymer/onedevR/issues/84) | **done**: Builds of a pull request | `pr get-builds` | `od_get_pull_request_builds()` | F1 |
| P9 | [#85](https://github.com/alexseymer/onedevR/issues/85) | **done**: Pull request patch | `pr get-patch [--for-code-review]` | `od_get_pull_request_patch(pull_request_number, for_code_review = FALSE)` | F3 |
| P10 | [#86](https://github.com/alexseymer/onedevR/issues/86) | **done**: Title, description and commit message requirements | `pr get-title-and-description-requirement`, `pr get-commit-message-requirement`, `get-commit-message-requirement` | `od_get_pull_request_description_requirement()`, `od_get_pull_request_commit_requirement()`, `od_get_commit_message_requirement(branch)` | F3 |
| B1 | [#87](https://github.com/alexseymer/onedevR/issues/87) | **done**: Code problems of a build | `build get-code-problems` | `od_get_build_code_problems(build_number, report_name, severity = c("CRITICAL","HIGH","MEDIUM","LOW"))` | F3 |
| B2 | [#88](https://github.com/alexseymer/onedevR/issues/88) | **done**: Unit test report and its artifacts | `build get-unit-test-report [--artifact]` | `od_get_build_unit_test_report()`, `od_download_unit_test_artifact(build_number, report_name, artifact, path)` | F3 |
| B3 | [#89](https://github.com/alexseymer/onedevR/issues/89) | **done**: Changes since the previous successful build | `build get-changes-since-success` | `od_get_build_changes_since_success(build_number)` | P9 |
| B4 | [#90](https://github.com/alexseymer/onedevR/issues/90) | **done**: Build spec: schema and check | `build get-spec-schema`, `build check-spec` | `od_get_build_spec_schema()`, `od_check_build_spec(content, project = NULL, branch)` | F3 |
| M1 | [#78](https://github.com/alexseymer/onedevR/issues/78) | **done**: Valid labels and timestamp conversion | `get-valid-labels`, `get-unix-timestamp` | `od_get_valid_labels()`, `od_get_unix_timestamp(description)` | F3 |
| L1 | [#91](https://github.com/alexseymer/onedevR/issues/91) | **done**: Infer the current project and remote from a Git checkout | `project current`, `remote` | `od_get_current_project(dir = ".")`, `od_get_git_remote(dir = ".")` | F3 |
| L2 | [#92](https://github.com/alexseymer/onedevR/issues/92) | **done**: Current issue and pull request number from the branch | `issue current-reference`, `pr current-reference` | `od_get_current_issue_number(dir)`, `od_get_current_pull_request_number(dir)` | L1, F2 |
| L3 | [#93](https://github.com/alexseymer/onedevR/issues/93) | **done**: Check out an issue branch or pull request | `issue checkout`, `pr checkout` (`--for-write`) | `od_checkout_issue(issue_number, dir, for_write = FALSE)`, `od_checkout_pull_request()` | L1, I7 |
| L4 | [#94](https://github.com/alexseymer/onedevR/issues/94) | **done**: Run a job against local changes | `build run --local` | `od_run_job_local(job_name, dir = ".", params = NULL)` | L1 |

## Shared helpers

Build these once and use them everywhere: `.od_ref()` / `.od_ref_id()` /
`.od_ref_path()` (F1), `.od_list_query()` (F2), `.od_tod()` (F3),
`.od_post_value()` (F4), `.od_markdown_post()` (F5), `.od_patch()` (P9),
`.od_git()` (L1).

## Order

Phase by phase. Done through local Git (`L1`–`L4`). Attachments (`F5`) and PR
label/merge/auto-merge (`P3`, `P5`) are experimental and not verified live;
time tracking still needs a OneDev subscription and is not verified live.
