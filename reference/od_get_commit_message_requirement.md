# Get the commit message requirement of a branch

Get the commit message requirement of a branch

## Usage

``` r
od_get_commit_message_requirement(branch, project = NULL, conn = NULL)
```

## Arguments

- branch:

  character Branch name.

- project:

  character Optional project path; defaults to the connection project.
  Default: `NULL`.

- conn:

  list Connection list. Default: `NULL`.

## Value

character The requirement text, `""` if there is none.

## See also

Other repository:
[`od_get_branch()`](https://alexseymer.github.io/onedevR/reference/od_get_branch.md),
[`od_get_commit()`](https://alexseymer.github.io/onedevR/reference/od_get_commit.md),
[`od_get_commit_statuses()`](https://alexseymer.github.io/onedevR/reference/od_get_commit_statuses.md),
[`od_get_default_branch()`](https://alexseymer.github.io/onedevR/reference/od_get_default_branch.md),
[`od_get_file()`](https://alexseymer.github.io/onedevR/reference/od_get_file.md),
[`od_get_file_text()`](https://alexseymer.github.io/onedevR/reference/od_get_file_text.md),
[`od_get_tag()`](https://alexseymer.github.io/onedevR/reference/od_get_tag.md),
[`od_list_branches()`](https://alexseymer.github.io/onedevR/reference/od_list_branches.md),
[`od_list_tags()`](https://alexseymer.github.io/onedevR/reference/od_list_tags.md),
[`od_query_commits()`](https://alexseymer.github.io/onedevR/reference/od_query_commits.md),
[`od_set_commit_status()`](https://alexseymer.github.io/onedevR/reference/od_set_commit_status.md)

## Examples

``` r
if (FALSE) { # \dontrun{
od_get_commit_message_requirement("main")
} # }
```
