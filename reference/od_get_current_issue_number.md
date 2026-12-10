# Get the issue number of the current branch

Reads the number from a branch named
`[<prefix>/]issue-<number>[-<suffix>]`, as `tod issue current-reference`
does. No server call is made.

## Usage

``` r
od_get_current_issue_number(dir = ".", conn = NULL)
```

## Arguments

- dir:

  character Directory inside the checkout. Default: `"."`.

- conn:

  list Not used, as the branch name is enough. Default: `NULL`.

## Value

integer UI issue number.

## See also

Other git:
[`od_checkout_issue()`](https://alexseymer.github.io/onedevR/reference/od_checkout_issue.md),
[`od_checkout_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_checkout_pull_request.md),
[`od_get_current_branch()`](https://alexseymer.github.io/onedevR/reference/od_get_current_branch.md),
[`od_get_current_project()`](https://alexseymer.github.io/onedevR/reference/od_get_current_project.md),
[`od_get_current_pull_request_number()`](https://alexseymer.github.io/onedevR/reference/od_get_current_pull_request_number.md),
[`od_get_git_remote()`](https://alexseymer.github.io/onedevR/reference/od_get_git_remote.md)

## Examples

``` r
if (FALSE) { # \dontrun{
od_get_issue(od_get_current_issue_number("."))
} # }
```
