# Create a OneDev issue

Posts the documented `POST /issues` body with `projectId`. Options left
at `NULL` are not sent, so the server applies its defaults. All input is
checked before the first request.

## Usage

``` r
od_create_issue(
  title,
  description = "",
  fields = list(),
  iteration_ids = NULL,
  conn = NULL,
  project = NULL,
  confidential = NULL,
  own_estimated_time = NULL,
  attachments = NULL
)
```

## Arguments

- title:

  character Issue title.

- description:

  character Issue description (Markdown). Default: `""`.

- fields:

  list Named list of custom fields (installation-specific, see
  [`od_get_issue_field_specs()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_field_specs.md)).
  Give a multi-value field with a single value as `list("value")` so
  that it is sent as an array. Default:
  [`list()`](https://rdrr.io/r/base/list.html).

- iteration_ids:

  numeric\|character Optional iteration ids or names (see
  [`od_resolve_iteration_ids()`](https://alexseymer.github.io/onedevR/reference/od_resolve_iteration_ids.md));
  names are looked up in the project the issue is created in. Sent as
  `iterationIds`. Default: `NULL`.

- conn:

  list Connection list from
  [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)
  /
  [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md).
  Default: `NULL`.

- project:

  character Optional project path or numeric id to create the issue in.
  Default: `NULL`, the connection project.

- confidential:

  logical Optional; `TRUE` creates a confidential issue. Default:
  `NULL`.

- own_estimated_time:

  numeric Optional estimated time of this issue only, a non-negative
  whole number; see
  [`od_issue_set_own_estimated_time()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_own_estimated_time.md)
  for the unit. Default: `NULL`.

- attachments:

  character Paths of local files to upload. Place a file with
  `[label](attachment:path)` or `![alt](attachment:path)`, using the
  path exactly as given here; files that are not referenced are
  appended. Default: `NULL`.

## Value

list Parsed created issue. If the issue was created but fetching it
failed, a warning is raised and the result is `list(id = <internal id>)`
without `number`; do not retry the creation in that case.

## Details

Pass UTF-8 strings from R. On Windows, `cmd.exe` / legacy codepages may
corrupt non-ASCII characters in CLI wrappers; prefer calling from R
directly or stick to ASCII in shell-driven scripts.

Time tracking needs a OneDev subscription; without one the server
answers HTTP 406 (so this part is not verified live).

With `attachments` the issue is created through
`/~api/tod/create-issue`, which takes project paths and iteration names
(ids are mapped back to names). The reply is returned as the server
sends it and is not necessarily the issue object; a reply that is not an
object is returned as `list(reply = ...)`. `own_estimated_time` cannot
be combined with `attachments`, because `tod` counts it in another unit.
If such a call fails, check on the server before retrying, to avoid a
duplicate.

## See also

Other issues:
[`od_add_issue_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_comment.md),
[`od_add_issue_iterations()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_iterations.md),
[`od_edit_issue_comment()`](https://alexseymer.github.io/onedevR/reference/od_edit_issue_comment.md),
[`od_ensure_issue_branch()`](https://alexseymer.github.io/onedevR/reference/od_ensure_issue_branch.md),
[`od_get_board()`](https://alexseymer.github.io/onedevR/reference/od_get_board.md),
[`od_get_issue()`](https://alexseymer.github.io/onedevR/reference/od_get_issue.md),
[`od_get_issue_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_comments.md),
[`od_get_issue_field_specs()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_field_specs.md),
[`od_get_issue_fields()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_fields.md),
[`od_get_issue_link_names()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_link_names.md),
[`od_get_issue_pull_requests()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_pull_requests.md),
[`od_get_iteration()`](https://alexseymer.github.io/onedevR/reference/od_get_iteration.md),
[`od_issue_set_confidential()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_confidential.md),
[`od_issue_set_description()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_description.md),
[`od_issue_set_fields()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_fields.md),
[`od_issue_set_iterations()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_iterations.md),
[`od_issue_set_own_estimated_time()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_own_estimated_time.md),
[`od_issue_set_title()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_title.md),
[`od_issue_transition_state()`](https://alexseymer.github.io/onedevR/reference/od_issue_transition_state.md),
[`od_link_issue_to_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_link_issue_to_pull_request.md),
[`od_link_issues()`](https://alexseymer.github.io/onedevR/reference/od_link_issues.md),
[`od_list_boards()`](https://alexseymer.github.io/onedevR/reference/od_list_boards.md),
[`od_list_iterations()`](https://alexseymer.github.io/onedevR/reference/od_list_iterations.md),
[`od_log_issue_work()`](https://alexseymer.github.io/onedevR/reference/od_log_issue_work.md),
[`od_query_board_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_board_issues.md),
[`od_query_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_issues.md),
[`od_resolve_issue_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_issue_id.md),
[`od_resolve_iteration_ids()`](https://alexseymer.github.io/onedevR/reference/od_resolve_iteration_ids.md),
[`od_unlink_issue_from_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_unlink_issue_from_pull_request.md),
[`od_unlink_issues()`](https://alexseymer.github.io/onedevR/reference/od_unlink_issues.md)

## Examples

``` r
if (FALSE) { # \dontrun{
od_create_issue(title = "API test", description = "From R")
od_create_issue("Rotate the key", project = "group/ops", confidential = TRUE)
} # }
```
