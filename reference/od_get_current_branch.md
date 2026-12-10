# Get the branch of a local Git checkout

The branch that `tod` uses by default for pull requests. No other `od_*`
function reads the branch from a checkout implicitly, so pass the result
on. A detached HEAD is an error. No server call is made.

## Usage

``` r
od_get_current_branch(dir = ".", conn = NULL)
```

## Arguments

- dir:

  character Directory inside the checkout. Default: `"."`.

- conn:

  list Not used, as no server call is made. Default: `NULL`.

## Value

character Branch name, e.g. `"main"`.

## See also

Other git:
[`od_checkout_issue()`](https://alexseymer.github.io/onedevR/reference/od_checkout_issue.md),
[`od_checkout_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_checkout_pull_request.md),
[`od_get_current_issue_number()`](https://alexseymer.github.io/onedevR/reference/od_get_current_issue_number.md),
[`od_get_current_project()`](https://alexseymer.github.io/onedevR/reference/od_get_current_project.md),
[`od_get_current_pull_request_number()`](https://alexseymer.github.io/onedevR/reference/od_get_current_pull_request_number.md),
[`od_get_git_remote()`](https://alexseymer.github.io/onedevR/reference/od_get_git_remote.md)

## Examples

``` r
if (FALSE) { # \dontrun{
od_create_pull_request("My change", od_get_current_branch())
} # }
```
