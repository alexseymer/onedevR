# Check out a pull request

Works like `tod pr checkout`. Without `for_write`, the head commit is
fetched from the target project; the source branch is checked out if the
pull request is open and the checkout is of the source project,
otherwise HEAD is detached at that commit. With `for_write`, the source
branch is checked out, and for a pull request from a fork the git remote
is re-pointed to the source project (reported with a message) so that
`git push` updates the pull request. A configured `pushurl` is
re-pointed too. This is refused, with nothing changed, unless the URLs
of the remote point to the OneDev server (connection host or clone
roots).

## Usage

``` r
od_checkout_pull_request(
  pull_request_number,
  dir = ".",
  for_write = FALSE,
  conn = NULL
)
```

## Arguments

- pull_request_number:

  character\|numeric Pull request reference (`42`, `"#42"`,
  `"group/project#42"` or `"PROJ-42"`).

- dir:

  character Directory inside the checkout. Default: `"."`.

- for_write:

  logical Check out the source branch to push to it; the server checks
  that you may. Default: `FALSE`.

- conn:

  list Connection list from
  [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)
  /
  [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md).
  Default: `NULL`.

## Value

list Invisibly, `project`, `remote`, `branch` (`NA` if HEAD is detached)
and `commit`.

## Details

Safety and authentication are as for
[`od_checkout_issue()`](https://alexseymer.github.io/onedevR/reference/od_checkout_issue.md).

**Experimental:** not verified against a live server.

## See also

Other git:
[`od_checkout_issue()`](https://alexseymer.github.io/onedevR/reference/od_checkout_issue.md),
[`od_get_current_branch()`](https://alexseymer.github.io/onedevR/reference/od_get_current_branch.md),
[`od_get_current_issue_number()`](https://alexseymer.github.io/onedevR/reference/od_get_current_issue_number.md),
[`od_get_current_project()`](https://alexseymer.github.io/onedevR/reference/od_get_current_project.md),
[`od_get_current_pull_request_number()`](https://alexseymer.github.io/onedevR/reference/od_get_current_pull_request_number.md),
[`od_get_git_remote()`](https://alexseymer.github.io/onedevR/reference/od_get_git_remote.md)

## Examples

``` r
if (FALSE) { # \dontrun{
od_checkout_pull_request(42)
} # }
```
