# Run a job against local changes

Works like `tod build run --local`: the local state is committed through
a temporary index (the working tree, index and branch stay as they are),
pushed to the temporary ref `refs/onedev/tod` of the project of the
checkout, and the job is run on that commit. Tracked changes and staged
files are included; untracked files are not, except
`.onedev-buildspec.yml`, which must exist. Initialized submodules are
included, and their changes are pushed to their own projects.

## Usage

``` r
od_run_job_local(
  job_name,
  dir = ".",
  params = NULL,
  reason = "Submitted via onedevr",
  conn = NULL
)
```

## Arguments

- job_name:

  character Job name from the build spec.

- dir:

  character Directory inside the checkout. Default: `"."`.

- params:

  list Named list of job parameters (values are character scalars or
  vectors). Default: `NULL`.

- reason:

  character Reason recorded on the build. Default:
  `"Submitted via onedevr"`.

- conn:

  list Connection list from
  [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)
  /
  [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md).
  Default: `NULL`.

## Value

list The build as returned by the server, with `id` and `number`.

## Details

If `dir` is not given and the current directory is inside a submodule,
the outermost superproject is built. The access token is handed to git
as for
[`od_checkout_issue()`](https://alexseymer.github.io/onedevR/reference/od_checkout_issue.md).

**Experimental:** not verified against a live server.

## See also

Other builds:
[`od_cancel_job()`](https://alexseymer.github.io/onedevR/reference/od_cancel_job.md),
[`od_check_build_spec()`](https://alexseymer.github.io/onedevR/reference/od_check_build_spec.md),
[`od_download_build_artifact()`](https://alexseymer.github.io/onedevR/reference/od_download_build_artifact.md),
[`od_download_unit_test_artifact()`](https://alexseymer.github.io/onedevR/reference/od_download_unit_test_artifact.md),
[`od_get_build()`](https://alexseymer.github.io/onedevR/reference/od_get_build.md),
[`od_get_build_changes_since_success()`](https://alexseymer.github.io/onedevR/reference/od_get_build_changes_since_success.md),
[`od_get_build_code_problems()`](https://alexseymer.github.io/onedevR/reference/od_get_build_code_problems.md),
[`od_get_build_log()`](https://alexseymer.github.io/onedevR/reference/od_get_build_log.md),
[`od_get_build_params()`](https://alexseymer.github.io/onedevR/reference/od_get_build_params.md),
[`od_get_build_spec_schema()`](https://alexseymer.github.io/onedevR/reference/od_get_build_spec_schema.md),
[`od_get_build_unit_test_report()`](https://alexseymer.github.io/onedevR/reference/od_get_build_unit_test_report.md),
[`od_list_build_artifacts()`](https://alexseymer.github.io/onedevR/reference/od_list_build_artifacts.md),
[`od_promote_build()`](https://alexseymer.github.io/onedevR/reference/od_promote_build.md),
[`od_query_builds()`](https://alexseymer.github.io/onedevR/reference/od_query_builds.md),
[`od_rebuild_job()`](https://alexseymer.github.io/onedevR/reference/od_rebuild_job.md),
[`od_resolve_build_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_build_id.md),
[`od_run_job()`](https://alexseymer.github.io/onedevR/reference/od_run_job.md)

## Examples

``` r
if (FALSE) { # \dontrun{
build <- od_run_job_local("CI")
od_wait_for_build(build, callback = message)
} # }
```
