# Get a file at a revision

Calls `GET /repositories/{projectId}/files` with the query parameters
`revision` and `file`.

## Usage

``` r
od_get_file(revision, path, project = NULL, conn = NULL)
```

## Arguments

- revision:

  Branch, tag, or commit.

- path:

  File path within the repository.

- project:

  Project path or id; defaults to the connection project.

- conn:

  Connection list from
  [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)
  /
  [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md).

## Value

Parsed file payload (list; includes `base64Content`).

## See also

Other repository:
[`od_get_branch()`](https://alexseymer.github.io/onedevR/reference/od_get_branch.md),
[`od_get_commit()`](https://alexseymer.github.io/onedevR/reference/od_get_commit.md),
[`od_get_commit_message_requirement()`](https://alexseymer.github.io/onedevR/reference/od_get_commit_message_requirement.md),
[`od_get_commit_statuses()`](https://alexseymer.github.io/onedevR/reference/od_get_commit_statuses.md),
[`od_get_default_branch()`](https://alexseymer.github.io/onedevR/reference/od_get_default_branch.md),
[`od_get_file_text()`](https://alexseymer.github.io/onedevR/reference/od_get_file_text.md),
[`od_get_tag()`](https://alexseymer.github.io/onedevR/reference/od_get_tag.md),
[`od_list_branches()`](https://alexseymer.github.io/onedevR/reference/od_list_branches.md),
[`od_list_tags()`](https://alexseymer.github.io/onedevR/reference/od_list_tags.md),
[`od_query_commits()`](https://alexseymer.github.io/onedevR/reference/od_query_commits.md),
[`od_set_commit_status()`](https://alexseymer.github.io/onedevR/reference/od_set_commit_status.md)

## Examples

``` r
if (FALSE) { # \dontrun{
od_get_file("main", "README.md")
} # }
```
