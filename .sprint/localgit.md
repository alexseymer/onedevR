# Sprint: local Git commands (#91 to #94)

## NEWS bullets

* `od_get_current_project()` and `od_get_git_remote()` infer the OneDev project
  and remote from a Git checkout, like `tod project current` and `tod remote`
  (`GET /~api/tod/get-clone-roots`) (#91).
* `od_get_current_issue_number()` and `od_get_current_pull_request_number()`
  read the current issue or pull request from the checked-out branch (#92).
* `od_checkout_issue()` and `od_checkout_pull_request()` check out an issue
  branch or pull request without overwriting local work
  (`/~api/tod/get-issue`, `ensure-issue-branch`, `get-pull-request`) (#93).
* `od_run_job_local()` runs a job against uncommitted changes, like
  `tod build run --local` (`POST /~api/tod/run-job`) (#94).

## Exported names (for `_pkgdown.yml`, NAMESPACE, man/)

`od_get_current_project`, `od_get_git_remote`, `od_get_current_issue_number`,
`od_get_current_pull_request_number`, `od_checkout_issue`,
`od_checkout_pull_request`, `od_run_job_local`

New roxygen family: `git`. `NAMESPACE` and `man/` are not regenerated; run
`devtools::document()`.

## Status per feature

All server calls are **unverified**: tested only against the fake server, with
real temporary git repositories. No live tests were added.

| Issue | Status | Notes |
|---|---|---|
| #91 | done, unverified | Only `http://`, `https://`, `ssh://` remotes, as tod. A single remote is accepted without comparing it to the server, as tod. |
| #92 | done; PR number unverified | PR number uses REST `GET /pulls` with `"Target Project" is ... and open and "Source Branch" is ...` (tod uses `/tod/query-pull-requests`). The `"Source Branch"` criterion is taken from tod and not verified on REST. |
| #93 | done, unverified | Assumed fields: `Project` (get-issue); `status`, `sourceProject`, `targetProject`, `sourceBranch`, `headCommitHash` (get-pull-request). Needs git 2.31+. Fetch by commit hash must be allowed by the server. No custom CA file (F6). |
| #94 | done, unverified | Uses `/tod/run-job`, not `od_run_job()`: equivalence of REST `/job-runs` for `refs/onedev/tod` could not be checked. |

## Differences from tod

* Checkout checks for uncommitted changes before the branch is created on the
  server, refuses a diverged local branch before switching, never overwrites
  ignored files, and sets upstream through `git config`.
* The auth header is scoped to the connection host (`http.<host>/.extraHeader`).
* A remote re-pointed to a fork loses URL credentials that equal the token.
* `ensure-issue-branch` is called through `.od_tod()` with the project of the
  checkout, so it does not depend on `od_ensure_issue_branch()` (#74).
* `.od_current_project()` and `.od_ref_path()` are not used: these commands take
  the project from the checkout, and the tod operations take the reference as is.

## Open points for integration

* `TOD-PARITY.md`: rows `issue checkout, issue current-reference`,
  `pr checkout, pr current-reference`, `build run --local`, `project current`,
  `remote` move from `local` to `done` (unverified).
* `.sprint/` is not in `.Rbuildignore`; remove or ignore it before a check.
* With `od_enable_cache()` on, checkout could read a cached pull request and
  check out an older head commit.
* If a `for_write` checkout of a fork fails after the remote was re-pointed (for
  example on an ignored file), the remote stays re-pointed.
