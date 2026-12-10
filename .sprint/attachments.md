# F5 attachments (#66): wiring plan

Done: `.od_markdown_post()` and `.od_attachment_files()` in `R/attachments.R`,
tests in `tests/testthat/test-sprint-attachments.R`. Nothing calls them yet.
Nothing was run against a OneDev server. Source: tod `attachments.go`,
`issue_commands.go`, `pr_commands.go`, `code_comment_commands.go`
(baseline v4.6.1 behaviour, read from the default branch on 2026-12-10).

## Rules for every function

- Add `attachments = NULL` as the **last** argument, so positional calls keep
  working.
- Without attachments keep the current request. Go through
  `.od_markdown_post()` only when `length(attachments) > 0`. For functions that
  have no REST path (the new ones below) call it always: without attachments it
  sends tod's plain request itself.
- Call `files <- .od_attachment_files(attachments)` first, before resolving
  references, so that a bad path fails before any request.
- References: validate with `.od_ref(x, label)`, send `reference =
  .od_strip_hash(x)`. Send `currentProject = .od_current_project(conn)` only
  when the reference has neither `path` nor `key`. No REST id lookup is needed.
- Comment text may be empty when there are attachments (tod allows it). Existing
  non-empty checks must not reject that.
- `content_or_data`: a string for comments, notes and summaries (sent as
  `{"content": ...}`, or `{}` when empty); a named list for create and edit.
- List values must stay JSON arrays: wrap with `as.list()`, or one label or
  reviewer is sent as a scalar. Leave a key out instead of sending `NA`.
- The tod reply may differ in shape from the REST reply of the same function.
  This is unverified; check it live and document it. Never retry a failed POST
  automatically.

Roxygen text to reuse:

> `attachments` {character} Paths of local files to upload. Place a file with
> `[label](attachment:path)` or `![alt](attachment:path)`, using the path
> exactly as given here; files that are not referenced are appended. Default:
> `NULL`.

## Existing functions

| Function | tod operation | Query | Payload |
|---|---|---|---|
| `od_add_issue_comment()` | `add-issue-comment` | `currentProject`, `reference` | `content` |
| `od_add_pull_request_comment()` | `add-pull-request-comment` | `currentProject`, `reference` | `content` |
| `od_issue_set_description()` | `edit-issue` | `currentProject`, `reference` | `description` (keep it even if `""`) |
| `od_pull_request_set_description()` | `edit-pull-request` | `currentProject`, `reference` | `description` (keep it even if `""`) |
| `od_create_issue()` | `create-issue` | `project`, `currentProject` | `title`, `description`, each custom field as a top-level key, `iterations`, `ownEstimatedTime`, `confidential` |
| `od_create_pull_request()` | `create-pull-request` | `sourceProject`, `targetProject`, `currentProject` | `title`, `sourceBranch`, `targetBranch`, `description`, `mergeStrategy`, `assignees`, `reviewers`, `labels` |
| `od_approve_pull_request()` | `approve-pull-request` | `updateId` | `content` (the `summary`) |
| `od_request_pull_request_changes()` | `request-changes-on-pull-request` | `updateId` | `content` (the `summary`) |

Details:

- **Comments:** `user` cannot be sent to tod. Stop with an error if both `user`
  and `attachments` are given, and skip `.od_comment_user_id()` on this path.
- **`od_create_issue()`:**
  - Omit `description` when it is `""` (tod does when no description is given).
  - `iterations` takes names, not ids. Map numeric `iteration_ids` back to names
    with `od_list_iterations()`; error on an unknown id.
  - Error if a custom field is named like one of the other payload keys.
  - `project`, `ownEstimatedTime`, `confidential` apply once #68 adds the
    arguments. Without `project`, `currentProject` is the connection project.
  - Keep the "fetch the created issue, warn instead of retry" behaviour, adapted
    to whatever `create-issue` replies.
  - Do not use `.od_request_with_variants()` on this path.
- **`od_create_pull_request()`:**
  - tod wants project paths. `source_project` / `target_project` may be ids, so
    read the path from `GET /projects/{id}`. Send `targetProject` = source path
    when `target_project` is `NULL`, as the REST path does.
  - tod wants login names. Map `reviewer_ids` / `assignee_ids` with
    `GET /users/{id}` (`od_get_user()`); check the field name live.
  - `mergeStrategy` and `labels` apply once #80 adds the arguments.
  - Omit `description` when it is `""`.
- **Approve / request changes:** needs #76 (P1) first, which introduces the
  update id and `summary = NULL`. tod takes only `updateId` here, no reference.
  Do not pick the latest update silently; follow what #76 decides.

## Functions still to be added by other items

| Function | Item | tod operation | Query | Payload |
|---|---|---|---|---|
| `od_edit_issue_comment()` | #72 | `edit-issue-comment` | `commentId` | `content` |
| `od_edit_pull_request_comment()` | #72 | `edit-pull-request-comment` | `commentId` | `content` |
| `od_add_pull_request_code_comment()` | #82 | `add-pull-request-code-comment` | `currentProject`, `reference`, `filePath`, `fromLineNumber`, `toLineNumber` | `content` |
| `od_reply_code_comment()` | #83 | `add-code-comment-reply` | `commentId` | `content` |
| `od_resolve_code_comment()` | #83 | `resolve-code-comment` | `commentId` | `content` (the `note`) |
| `od_unresolve_code_comment()` | #83 | `unresolve-code-comment` | `commentId` | `content` (the `note`) |

Also pass-through, if wanted: `od_batch_create_issues()` can hand
`spec$attachments` to `od_create_issue()` (tod has no batch command).

## No attachments (tod has no `--attach` there)

Titles, `change-state` comment (#70), `merge`, `discard` comment (#77),
`log-work`.

## NEWS bullets (add when the functions are wired)

* Issue and pull request descriptions and comments take `attachments`, local
  files that are uploaded with the text, like `tod --attach` (#66). Place a file
  with `[label](attachment:path)` or `![alt](attachment:path)`; unreferenced
  files are appended.
* With `attachments`, requests go to `/~api/tod/*` instead of the REST API:
  comment functions then do not accept `user`, and the reply may have another
  shape.

Trim to the functions actually wired, and name them.

## Also on wiring

- Add `@endpoint POST /tod/<operation>` to each roxygen block, run
  `devtools::document()`.
- Add a live test: one scratch issue with an image.
- Update the `attachments` notes and the F5 row in `TOD-PARITY.md`.
- `.sprint/` is not in `.Rbuildignore`; delete it before merging to `main`.
