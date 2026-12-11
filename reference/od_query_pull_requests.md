# Query OneDev pull requests

Limited to the connection project unless `project` or `all_projects`
says otherwise, as `tod` lists the current project. An `order by ...`
suffix in `query` stays outside any parentheses added for filters.

## Usage

``` r
od_query_pull_requests(
  query = NULL,
  status = NULL,
  count = 100L,
  offset = 0L,
  as_tibble = NULL,
  conn = NULL,
  project = NULL,
  all_projects = FALSE
)
```

## Arguments

- query:

  character Raw OneDev pull-request query string (see
  [`od_get_query_description()`](https://alexseymer.github.io/onedevR/reference/od_get_query_description.md)
  with `kind = "pull_request"`). Default: `NULL`.

- status:

  character Optional status keyword: `"open"`, `"merged"`, or
  `"discarded"` (case-insensitive). Combined with `query` via `and`.
  Default: `NULL`.

- count:

  integer Maximum number of results (default `100`). OneDev returns at
  most 100 per request; larger values are fetched in several requests.

- offset:

  integer Result offset (default `0`).

- as_tibble:

  logical If `TRUE` (default via `options(onedevr.as_tibble)`), return a
  tibble via
  [`od_as_tibble()`](https://alexseymer.github.io/onedevR/reference/od_as_tibble.md).
  Default: `NULL`.

- conn:

  list Connection list from
  [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)
  /
  [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md).
  Default: `NULL`.

- project:

  character\|numeric Project path or id. Default: `NULL`, the connection
  project; with no project in the connection, the whole instance.

- all_projects:

  logical `TRUE` lists the whole instance that the token may see; issue
  numbers are then not unique. Default: `FALSE`.

## Value

tibble\|list A tibble of pull requests (default), or a list when
`as_tibble = FALSE`.

## See also

Other pull requests:
[`od_add_pull_request_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_pull_request_comment.md),
[`od_approve_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_approve_pull_request.md),
[`od_create_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_create_pull_request.md),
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
[`od_request_pull_request_changes()`](https://alexseymer.github.io/onedevR/reference/od_request_pull_request_changes.md),
[`od_resolve_pull_request_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_pull_request_id.md)

## Examples

``` r
if (FALSE) { # \dontrun{
od_query_pull_requests(status = "open", count = 10L)
od_query_pull_requests(project = "group/my-project", status = "open")
} # }
```
