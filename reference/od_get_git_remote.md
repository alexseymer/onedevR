# Get the git remote that points at the OneDev project

The remote that
[`od_get_current_project()`](https://alexseymer.github.io/onedevR/reference/od_get_current_project.md)
takes the project from, as `tod remote` prints it.

## Usage

``` r
od_get_git_remote(dir = ".", conn = NULL)
```

## Arguments

- dir:

  character Directory inside the checkout. Default: `"."`.

- conn:

  list Connection list from
  [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)
  /
  [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md).
  Default: `NULL`.

## Value

character Remote name, e.g. `"origin"`.

## Details

**Experimental:** not verified against a live server.

## See also

Other git:
[`od_checkout_issue()`](https://alexseymer.github.io/onedevR/reference/od_checkout_issue.md),
[`od_checkout_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_checkout_pull_request.md),
[`od_get_current_branch()`](https://alexseymer.github.io/onedevR/reference/od_get_current_branch.md),
[`od_get_current_issue_number()`](https://alexseymer.github.io/onedevR/reference/od_get_current_issue_number.md),
[`od_get_current_project()`](https://alexseymer.github.io/onedevR/reference/od_get_current_project.md),
[`od_get_current_pull_request_number()`](https://alexseymer.github.io/onedevR/reference/od_get_current_pull_request_number.md)

## Examples

``` r
if (FALSE) { # \dontrun{
od_get_git_remote(".")
} # }
```
