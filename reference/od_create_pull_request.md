# Create a pull request

Labels are added after the pull request is created, one request each. If
that fails, a warning names the pull request and the labels; do not
create it again, add them with
[`od_pull_request_add_label()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_add_label.md).

## Usage

``` r
od_create_pull_request(
  title,
  source_branch,
  target_branch = NULL,
  description = "",
  source_project = NULL,
  target_project = NULL,
  reviewer_ids = NULL,
  assignee_ids = NULL,
  conn = NULL,
  labels = NULL,
  merge_strategy = NULL,
  attachments = NULL
)
```

## Arguments

- title:

  character PR title.

- source_branch:

  character Source branch name.

- target_branch:

  character Target branch. Default: `NULL`, the default branch of the
  target project, as in `tod`.

- description:

  character Optional Markdown description. Default: `""`.

- source_project:

  character Optional source project path/id; defaults to the connection
  project. Default: `NULL`.

- target_project:

  character Optional target project path/id. Default: `NULL`, as in
  `tod`: the project `source_project` was forked from, or
  `source_project` itself if it is no fork. If that cannot be
  determined, nothing is created. A pull request from a fork is numbered
  in its target, so refer to it as `"parent/project#42"` from a fork
  connection.

- reviewer_ids:

  character\|numeric Reviewers: login names or user ids. Default:
  `NULL`.

- assignee_ids:

  character\|numeric Assignees: login names or user ids. Default:
  `NULL`.

- conn:

  list Connection list. Default: `NULL`.

- labels:

  character Optional label names (see
  [`od_get_valid_labels()`](https://alexseymer.github.io/onedevR/reference/od_get_valid_labels.md)).
  Default: `NULL`.

- merge_strategy:

  character Optional: `"CREATE_MERGE_COMMIT"`,
  `"CREATE_MERGE_COMMIT_IF_NECESSARY"`, `"SQUASH_SOURCE_BRANCH_COMMITS"`
  or `"REBASE_SOURCE_BRANCH_COMMITS"`. Default: `NULL`, the project's
  default.

- attachments:

  character Paths of local files to upload. Place a file with
  `[label](attachment:path)` or `![alt](attachment:path)`, using the
  path exactly as given here; files that are not referenced are
  appended. Default: `NULL`.

## Value

list The created pull request (`$number` is the UI number). If it was
created but fetching it failed, a warning is raised and the result is
`list(id = <internal id>)` without `number`; do not retry the creation.
`NULL` if the server returns an empty body. With `attachments`, a reply
that is neither an object nor an id is returned as `list(reply = ...)`.

## Details

With `attachments` the pull request is created, labels included, through
`/~api/tod/create-pull-request`. That takes project paths and login
names, so numeric project and user ids are looked up first. If such a
call fails, check on the server before retrying.

## See also

Other pull requests:
[`od_add_pull_request_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_pull_request_comment.md),
[`od_approve_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_approve_pull_request.md),
[`od_discard_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_discard_pull_request.md),
[`od_edit_pull_request_comment()`](https://alexseymer.github.io/onedevR/reference/od_edit_pull_request_comment.md),
[`od_get_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request.md),
[`od_get_pull_request_assignees()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_assignees.md),
[`od_get_pull_request_builds()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_builds.md),
[`od_get_pull_request_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_comments.md),
[`od_get_pull_request_description_requirement()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_description_requirement.md),
[`od_get_pull_request_issues()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_issues.md),
[`od_get_pull_request_labels()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_labels.md),
[`od_get_pull_request_patch()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_patch.md),
[`od_get_pull_request_reviews()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_reviews.md),
[`od_merge_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_merge_pull_request.md),
[`od_pull_request_add_assignee()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_add_assignee.md),
[`od_pull_request_add_label()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_add_label.md),
[`od_pull_request_set_assignees()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_set_assignees.md),
[`od_pull_request_set_auto_merge()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_set_auto_merge.md),
[`od_pull_request_set_description()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_set_description.md),
[`od_pull_request_set_labels()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_set_labels.md),
[`od_pull_request_set_merge_strategy()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_set_merge_strategy.md),
[`od_pull_request_set_title()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_set_title.md),
[`od_query_pull_requests()`](https://alexseymer.github.io/onedevR/reference/od_query_pull_requests.md),
[`od_request_pull_request_changes()`](https://alexseymer.github.io/onedevR/reference/od_request_pull_request_changes.md),
[`od_resolve_pull_request_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_pull_request_id.md)

## Examples

``` r
if (FALSE) { # \dontrun{
od_create_pull_request("Title", source_branch = "feature", target_branch = "main")
} # }
```
