# Check out the branch of an issue

Works like `tod issue checkout`: creates the issue branch on the server
if needed, fetches it from the project of the checkout and creates or
fast-forwards the local branch, then updates retrieved submodules.

## Usage

``` r
od_checkout_issue(issue_number, dir = ".", for_write = FALSE, conn = NULL)
```

## Arguments

- issue_number:

  character\|numeric Issue reference (`145`, `"#145"` or `"PROJ-145"`)
  in the project of the checkout.

- dir:

  character Directory inside the checkout. Default: `"."`.

- for_write:

  logical Ask the server to check that you may write to the issue
  branch. Default: `FALSE`.

- conn:

  list Connection list from
  [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)
  /
  [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md).
  Default: `NULL`.

## Value

list Invisibly, `project`, `remote`, `branch` and `commit`.

## Details

Nothing is done if the working tree has uncommitted or untracked files,
or if the local branch has diverged. The access token is handed to git
through `GIT_CONFIG_*` environment variables (git 2.31 or later); it is
not put on a command line or stored in the repository. git also gets
`conn$ca_file`.

**Experimental:** not verified against a live server.

## See also

Other git:
[`od_checkout_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_checkout_pull_request.md),
[`od_get_current_branch()`](https://alexseymer.github.io/onedevR/reference/od_get_current_branch.md),
[`od_get_current_issue_number()`](https://alexseymer.github.io/onedevR/reference/od_get_current_issue_number.md),
[`od_get_current_project()`](https://alexseymer.github.io/onedevR/reference/od_get_current_project.md),
[`od_get_current_pull_request_number()`](https://alexseymer.github.io/onedevR/reference/od_get_current_pull_request_number.md),
[`od_get_git_remote()`](https://alexseymer.github.io/onedevR/reference/od_get_git_remote.md)

## Examples

``` r
if (FALSE) { # \dontrun{
od_checkout_issue(145)
} # }
```
