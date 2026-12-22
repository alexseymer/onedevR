# Coming from tod

## Overview

This vignette is for users of [`tod`](https://github.com/theonedev/tod),
the OneDev command line client. It lists the onedevr call for each `tod`
command (compared with `tod` 4.6.1) and the places where the two behave
differently.

In the tables, short names such as `n`, `q` or `text` stand for your
values. `ref`, `src` and `tgt` are issue, pull request or build
references, and `id` is a comment id.

Instead of `tod config set`, create a connection once per session, or
put `ONEDEV_HOST` and `ONEDEV_API_TOKEN` in `.Renviron`:

``` r

library(onedevr)

conn <- od_connection(
  host = "https://onedev.example.com",
  token = Sys.getenv("MY_ONEDEV_TOKEN"),
  project_path = "group/app"
)
od_set_connection(conn)
```

## Command tables

### `tod issue`

| `tod issue ...` | Main flags | onedevr |
|----|----|----|
| `list` | `--project --query --offset --count` | `od_query_issues(project = p, query = q, offset = n, count = n)`; all projects: `all_projects = TRUE` |
| `get <ref>` |  | `od_get_issue(ref)` |
| `get-comments <ref>` |  | `od_get_issue_comments(ref)` |
| `create <title>` | `--description --project` | `od_create_issue(title, description = text, project = p)` |
|  | `--field --iteration` | `od_create_issue(title, fields = list(Priority = "Major"), iteration_ids = "Sprint 5")` |
|  | `--confidential --own-estimated-time` | `od_create_issue(title, confidential = TRUE, own_estimated_time = n)` |
| `edit <ref>` | `--title` | `od_issue_set_title(ref, title)` |
|  | `--description` | `od_issue_set_description(ref, text)` |
|  | `--field` | `od_issue_set_fields(ref, fields = list(Priority = "Major"))` |
|  | `--iteration` | `od_issue_set_iterations(ref, iteration_ids = "Sprint 5")` |
|  | `--confidential` | `od_issue_set_confidential(ref, TRUE)` |
|  | `--own-estimated-time` | `od_issue_set_own_estimated_time(ref, n)` |
| `change-state <ref> <state>` | `--comment --field` | `od_issue_transition_state(ref, state, comment = text, fields = list(name = value))` |
| `link` |  | `od_link_issues(src, link_name, tgt)` |
| `unlink` |  | `od_unlink_issues(src, link_name, tgt)` |
| `get-valid-links` |  | [`od_get_issue_link_names()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_link_names.md) |
| `add-comment <ref>` | content, `--attach` | `od_add_issue_comment(ref, text, attachments = files)` |
| `edit-comment <comment-id>` | content, `--attach` | `od_edit_issue_comment(id, text, attachments = files)` |
| `log-work <ref> <hours>` | `--comment` | `od_log_issue_work(ref, hours, note = text)` |
| `create-branch <ref>` |  | `od_ensure_issue_branch(ref)` |
| `checkout <ref>` | `--for-write --working-dir` | `od_checkout_issue(ref, for_write = TRUE, dir = path)` |
| `current-reference` | `--working-dir` | `od_get_current_issue_number(dir = path)` |
| `get-query-description` |  | `od_get_query_description("issue")` |
| `get-valid-fields` | `--project` | `od_get_issue_field_specs(project = p)` |

### `tod pr`

| `tod pr ...` | Main flags | onedevr |
|----|----|----|
| `list` | `--project --query --offset --count` | `od_query_pull_requests(project = p, query = q, offset = n, count = n)` |
| `get <ref>` |  | `od_get_pull_request(ref)` |
| `get-comments <ref>` |  | `od_get_pull_request_comments(ref)` |
| `get-code-comments <ref>` |  | `od_get_pull_request_code_comments(ref)` |
| `get-builds <ref>` |  | `od_get_pull_request_builds(ref)` |
| `get-patch <ref>` | `--for-code-review` | `od_get_pull_request_patch(ref, for_code_review = TRUE)` |
| `create <title>` | `--source-branch --target-branch --description` | `od_create_pull_request(title, source_branch = b, target_branch = b, description = text)` |
|  | `--source-project --target-project` | `od_create_pull_request(title, b, source_project = p, target_project = p)` |
|  | `--reviewer --assignee` | `od_create_pull_request(title, b, reviewer_ids = users, assignee_ids = users)` |
|  | `--label --merge-strategy --attach` | `od_create_pull_request(title, b, labels = x, merge_strategy = s, attachments = files)` |
| `get-title-and-description-requirement` | `--source-branch --target-branch --source-project --target-project` | `od_get_pull_request_description_requirement(source_branch = b, target_branch = b, source_project = p, target_project = p)` |
| `get-commit-message-requirement` | same flags | `od_get_pull_request_commit_requirement(source_branch = b, target_branch = b, source_project = p, target_project = p)` |
| `edit <ref>` | `--title` | `od_pull_request_set_title(ref, title)` |
|  | `--description` | `od_pull_request_set_description(ref, text)` |
|  | `--assignee` | `od_pull_request_set_assignees(ref, users)` |
|  | `--add-reviewer --remove-reviewer` | `od_pull_request_add_reviewer(ref, user)`, `od_pull_request_remove_reviewer(ref, user)` |
|  | `--label` | `od_pull_request_set_labels(ref, labels)` |
|  | `--merge-strategy` | `od_pull_request_set_merge_strategy(ref, merge_strategy)` |
|  | `--auto-merge --auto-merge-commit-message` | `od_pull_request_set_auto_merge(ref, enabled = TRUE, commit_message = text)` |
| `approve <update-id>` | `--summary` | `od_approve_pull_request(ref, summary = text, update_id = u)` |
| `request-changes <update-id>` | `--summary` | `od_request_pull_request_changes(ref, summary = text, update_id = u)` |
| `merge <ref>` | `--commit-message` | `od_merge_pull_request(ref, commit_message = text)` |
| `discard <ref>` | `--comment` | `od_discard_pull_request(ref, comment = text)` |
| `add-comment <ref>` | content, `--attach` | `od_add_pull_request_comment(ref, text, attachments = files)` |
| `edit-comment <comment-id>` | content, `--attach` | `od_edit_pull_request_comment(id, text, attachments = files)` |
| `add-code-comment <ref>` | `--on-file --from-line --to-line` | `od_add_pull_request_code_comment(ref, text, file = path, from_line = n, to_line = n)` |
| `checkout <ref>` | `--for-write --working-dir` | `od_checkout_pull_request(ref, for_write = TRUE, dir = path)` |
| `current-reference` | `--working-dir` | `od_get_current_pull_request_number(dir = path)` |
| `get-query-description` |  | `od_get_query_description("pull_request")` |

### `tod code-comment`

Take the ids from
[`od_get_pull_request_code_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_code_comments.md).

| `tod code-comment ...` | Main flags | onedevr |
|----|----|----|
| `add-reply <comment-id>` | content, `--attach` | `od_reply_code_comment(id, text, attachments = files)` |
| `resolve <comment-id>` | `--note --attach` | `od_set_code_comment_resolved(id, note = text, attachments = files)` |
| `unresolve <comment-id>` | `--note --attach` | `od_set_code_comment_resolved(id, resolved = FALSE, note = text, attachments = files)` |

### `tod build`

| `tod build ...` | Main flags | onedevr |
|----|----|----|
| `list` | `--project --query --offset --count` | `od_query_builds(project = p, query = q, offset = n, count = n)` |
| `get <ref>` |  | `od_get_build(ref)` |
| `get-log <ref>` |  | `od_get_build_log(ref)`, `od_stream_build_log(ref, callback = f)` |
| `get-code-problems <ref> <report> <severity>` |  | `od_get_build_code_problems(ref, report_name = r, severity = "HIGH")` |
| `get-unit-test-report <ref> <report>` |  | `od_get_build_unit_test_report(ref, report_name = r)` |
|  | `--artifact` | `od_download_unit_test_artifact(ref, report_name = r, artifact = a, path = path)` |
| `get-changes-since-success <ref>` |  | `od_get_build_changes_since_success(ref)` |
| `run <job-name>` | `--branch --project -p` | `od_run_job(job, branch = b, project = p, params = list(key = "value"))` |
|  | `--tag` | `od_run_job(job, tag = t)` |
|  | `--local --working-dir -p` | `od_run_job_local(job, dir = path, params = list(key = "value"))` |
| `cancel <ref>` |  | `od_cancel_job(ref)` |
| `get-spec-schema` |  | [`od_get_build_spec_schema()`](https://alexseymer.github.io/onedevR/reference/od_get_build_spec_schema.md) |
| `check-spec` |  | `od_check_build_spec(content = yaml, branch = b, project = p)` |
| `get-query-description` |  | `od_get_query_description("build")` |

### `tod project`

| `tod project ...` | Main flags | onedevr |
|----|----|----|
| `list` | `--query --offset --count` | `od_query_projects(query = q, offset = n, count = n)` |
| `get <project-path>` |  | `od_get_project(project = p)` |
| `current` | `--working-dir` | `od_get_current_project(dir = path)` |
| `get-query-description` |  | `od_get_query_description("project")` |

### `tod config` and other commands

| `tod ...` | Main flags | onedevr |
|----|----|----|
| `config set` | `server-url`, `access-token`, `trust-certs-file` | `od_connection(host = url, token = token, ca_file = path)`, then `od_set_connection(conn)` |
| `config get` |  | [`od_get_connection()`](https://alexseymer.github.io/onedevR/reference/od_get_connection.md), or [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md) for the variables and the config file |
| `config path` |  | none: [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md) only reads `tod`’s file |
| `get-login-name` |  | [`od_whoami()`](https://alexseymer.github.io/onedevR/reference/od_whoami.md) |
|  | `--user` | `od_get_user(user)` |
| `get-unix-timestamp <description>` |  | `od_get_unix_timestamp(description)` |
| `get-valid-labels` |  | [`od_get_valid_labels()`](https://alexseymer.github.io/onedevR/reference/od_get_valid_labels.md) |
| `get-commit-message-requirement` | `--branch` | `od_get_commit_message_requirement(branch = b, project = p)` |
| `download <url> <file>` |  | `od_download(resource_url = url, path = path)` |
| `remote` | `--working-dir` | `od_get_git_remote(dir = path)` |
| `version` |  | `packageVersion("onedevr")`; the server version is [`od_get_server_version()`](https://alexseymer.github.io/onedevR/reference/od_get_server_version.md) |

## Examples

### List and read issues

``` r

# tod issue list --project group/app --query '"State" is "Open"' --count 25
issues <- od_query_issues(
  project = "group/app",
  query = '"State" is "Open"',
  count = 25
)

# tod issue get group/app#145
od_get_issue("group/app#145")
```

### Create an issue from a Markdown file

``` r

# tod issue create 'Login fails' --description-file report.md \
#   --field Priority=Major --attach screenshot.png
report <- paste(readLines("report.md", encoding = "UTF-8"), collapse = "\n")

issue <- od_create_issue(
  "Login fails",
  description = report,
  fields = list(Priority = "Major"),
  attachments = "screenshot.png"
)
issue$number
```

### Review and merge a pull request

``` r

# tod pr get 42, tod pr get-patch 42 --for-code-review
pr <- od_get_pull_request(42)
reviewed <- pr$latestUpdateId  # record it before reading the patch
patch <- od_get_pull_request_patch(42, for_code_review = TRUE)
cat(patch)

# tod pr approve <update-id> --summary 'Looks good.'
od_approve_pull_request(42, summary = "Looks good.", update_id = reviewed)

# tod pr merge 42
od_merge_pull_request(42)
```

### Run a job and read its log

``` r

# tod build run CI --branch main -p environment=test
# tod follows the log; od_run_job() returns as soon as the job is submitted
build_id <- od_run_job("CI", branch = "main", params = list(environment = "test"))

build <- od_get_build(build_id, use_internal_id = TRUE)
# once the build has finished
writeLines(od_get_build_log(build$number))
```

## Differences

### Results

Functions return R objects instead of printing JSON. List functions
return a tibble by default. They ask for 100 results unless you set
`count` (`tod` asks for 25);
[`od_paginate()`](https://alexseymer.github.io/onedevR/reference/od_paginate.md)
fetches further pages.
[`od_query_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_issues.md)
also has a `state` argument, and
[`od_query_pull_requests()`](https://alexseymer.github.io/onedevR/reference/od_query_pull_requests.md)
and
[`od_query_builds()`](https://alexseymer.github.io/onedevR/reference/od_query_builds.md)
have a `status` argument. If you give
[`od_query_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_issues.md)
neither `query` nor `state`, it applies the default issue state of the
connection (`ONEDEV_ISSUE_STATE`), if there is one.

### References

As in `tod`, `145`, `"#145"`, `"group/app#145"` and `"PROJ-145"` all
work for issues, pull requests and builds. A bare number is looked up in
the project of the connection. The checkout functions take references in
the project of the checkout. Comment ids are plain ids, not references.

### The `project` argument

onedevr takes the current project from the connection (`project_id` or
`project_path`), not from your working directory, except in the
functions that take `dir`.

- [`od_query_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_issues.md),
  [`od_query_pull_requests()`](https://alexseymer.github.io/onedevR/reference/od_query_pull_requests.md)
  and
  [`od_query_builds()`](https://alexseymer.github.io/onedevR/reference/od_query_builds.md)
  list the connection project, or `project` when given.
  `all_projects = TRUE` lists everything you can access, as `tod` does
  outside a checkout.
- Where an item is created or looked up, such as in
  [`od_create_issue()`](https://alexseymer.github.io/onedevR/reference/od_create_issue.md)
  and
  [`od_run_job()`](https://alexseymer.github.io/onedevR/reference/od_run_job.md),
  `project = NULL` means the project of the connection.

To use the project of a checkout instead:

``` r

project <- od_get_current_project(".")
od_query_issues(project = project)
```

### Markdown and `--*-file` flags

Descriptions, comments, notes and summaries are ordinary R strings, so
there are no counterparts of `--description-file`, `--comment-file`,
`--note-file`, `--summary-file` or `--file`. Read a file with
[`readLines()`](https://rdrr.io/r/base/readLines.html) as in the example
above.

### Attachments

`--attach` becomes `attachments`, a character vector of local file
paths. As in `tod`, refer to a file in the Markdown with
`![alt](attachment:path)` or `[label](attachment:path)`; files that are
not referenced are appended. With `attachments`,
[`od_add_issue_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_comment.md)
and
[`od_add_pull_request_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_pull_request_comment.md)
do not accept `user`, and
[`od_create_issue()`](https://alexseymer.github.io/onedevR/reference/od_create_issue.md)
accepts only whole hours for `own_estimated_time`.

### Pull requests

- [`od_approve_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_approve_pull_request.md)
  and
  [`od_request_pull_request_changes()`](https://alexseymer.github.io/onedevR/reference/od_request_pull_request_changes.md)
  take the pull request, not the update id. Without `update_id` they
  review the latest update, including commits pushed after you last
  looked.
- [`od_create_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_create_pull_request.md)
  needs `source_branch`; it is not read from Git (use
  [`od_get_current_project()`](https://alexseymer.github.io/onedevR/reference/od_get_current_project.md)
  and Git yourself). As in `tod`, `target_branch` defaults to the
  default branch of the target project, and reviewers and assignees may
  be login names. From a fork the target is the parent project unless
  `target_project` is given.
- [`od_pull_request_set_assignees()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_set_assignees.md)
  sets the complete list, like `tod pr edit --assignee`.
  [`od_pull_request_set_labels()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_set_labels.md)
  does the same for labels, like `tod pr edit --label`. Reviewers are
  added and removed one at a time.

### Where behaviour still differs

- [`od_run_job()`](https://alexseymer.github.io/onedevR/reference/od_run_job.md)
  and
  [`od_run_job_local()`](https://alexseymer.github.io/onedevR/reference/od_run_job_local.md)
  return once the build is queued. `tod` streams the log; pass the
  result to
  [`od_wait_for_build()`](https://alexseymer.github.io/onedevR/reference/od_wait_for_build.md)
  to follow it. Interrupting it does not cancel the build.
- `tod issue get` includes the custom fields; here call
  [`od_get_issue_fields()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_fields.md).
  `tod pr get` includes assignees and labels of a pull request; here
  they are read separately.
- Editing with `attachments` and no text appends the files, as `tod`
  does. A description given as `""` is emptied first; a comment keeps
  its text.
- onedevr also reads `tod`’s config file and its `ONEDEV_SERVER_URL` and
  `ONEDEV_ACCESS_TOKEN`, after `ONEDEV_HOST`. Unlike `tod`, it never
  combines the server of one of these with the token of another (see
  [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)).

### Experimental parts

These have not been verified against a live OneDev server, so their
behaviour may change:

- Pull request labels, auto-merge, adding and removing reviewers, and
  the merge commit message.
- A successful approval or request for changes.
- Code problem and unit test reports.
- `attachments` when creating a pull request, editing a comment,
  approving or requesting changes, replying to a code comment, and
  resolving or unresolving one.

### Subscription features

Time tracking needs a OneDev subscription: `own_estimated_time`,
[`od_issue_set_own_estimated_time()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_own_estimated_time.md)
and
[`od_log_issue_work()`](https://alexseymer.github.io/onedevR/reference/od_log_issue_work.md).
Without one the server answers HTTP 406, and these have not been
verified live.

Estimates are given in hours, as in `tod`; with `attachments` on create
only whole hours.
[`od_log_issue_work()`](https://alexseymer.github.io/onedevR/reference/od_log_issue_work.md)
takes whole hours, as `tod` does.

### Not covered

`tod stack` manages local branch stacks without talking to OneDev, and
onedevr has no counterpart. For endpoints without a function of their
own, use
[`od_request()`](https://alexseymer.github.io/onedevR/reference/od_request.md).
