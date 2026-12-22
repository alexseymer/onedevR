# Package index

## Connection

Configure how onedevr talks to your OneDev instance (env, explicit
connection, Basic Auth or Bearer).

- [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md)
  [`print(`*`<od_connection>`*`)`](https://alexseymer.github.io/onedevR/reference/od_connection.md)
  [`str(`*`<od_connection>`*`)`](https://alexseymer.github.io/onedevR/reference/od_connection.md)
  : Build an explicit OneDev connection
- [`od_set_connection()`](https://alexseymer.github.io/onedevR/reference/od_set_connection.md)
  : Set or clear the package-default OneDev connection
- [`od_get_connection()`](https://alexseymer.github.io/onedevR/reference/od_get_connection.md)
  : Get the package-default OneDev connection
- [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)
  : Read OneDev connection settings from the environment

## Issues

Query and mutate issues, fields, comments, boards, and iterations.
Attachment uploads (`attachments`) on create, description and comments
are experimental and not verified live.

- [`od_query_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_issues.md)
  : Query OneDev issues
- [`od_get_issue()`](https://alexseymer.github.io/onedevR/reference/od_get_issue.md)
  : Get a single issue by UI number
- [`od_get_issue_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_comments.md)
  : Get comments on an issue
- [`od_get_issue_field_specs()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_field_specs.md)
  : Issue fields a project accepts
- [`od_get_issue_fields()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_fields.md)
  : Get custom fields for an issue
- [`od_get_issue_link_names()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_link_names.md)
  : Names of the issue links the server offers
- [`od_get_issue_pull_requests()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_pull_requests.md)
  : Get pull requests linked to an issue
- [`od_create_issue()`](https://alexseymer.github.io/onedevR/reference/od_create_issue.md)
  : Create a OneDev issue
- [`od_add_issue_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_comment.md)
  : Add a comment to an issue
- [`od_add_issue_iterations()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_iterations.md)
  : Add iterations to an issue
- [`od_issue_set_confidential()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_confidential.md)
  : Make an issue confidential or public
- [`od_issue_set_description()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_description.md)
  : Set an issue description
- [`od_issue_set_fields()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_fields.md)
  : Set custom issue fields
- [`od_issue_set_iterations()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_iterations.md)
  : Set the iterations of an issue
- [`od_issue_set_own_estimated_time()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_own_estimated_time.md)
  : Set the estimated time of an issue
- [`od_issue_set_title()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_title.md)
  : Set an issue title
- [`od_issue_transition_state()`](https://alexseymer.github.io/onedevR/reference/od_issue_transition_state.md)
  : Transition an issue to a new state
- [`od_resolve_issue_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_issue_id.md)
  : Resolve a UI issue number to the internal REST id
- [`od_link_issues()`](https://alexseymer.github.io/onedevR/reference/od_link_issues.md)
  : Link two issues
- [`od_unlink_issues()`](https://alexseymer.github.io/onedevR/reference/od_unlink_issues.md)
  : Remove a link between two issues
- [`od_edit_issue_comment()`](https://alexseymer.github.io/onedevR/reference/od_edit_issue_comment.md)
  : Edit an issue comment
- [`od_log_issue_work()`](https://alexseymer.github.io/onedevR/reference/od_log_issue_work.md)
  : Log time spent on an issue
- [`od_ensure_issue_branch()`](https://alexseymer.github.io/onedevR/reference/od_ensure_issue_branch.md)
  : Create the branch of an issue on the server
- [`od_list_boards()`](https://alexseymer.github.io/onedevR/reference/od_list_boards.md)
  : List issue boards for a OneDev project
- [`od_get_board()`](https://alexseymer.github.io/onedevR/reference/od_get_board.md)
  : Get a single issue board by name
- [`od_query_board_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_board_issues.md)
  : Query issues visible on a board
- [`od_list_iterations()`](https://alexseymer.github.io/onedevR/reference/od_list_iterations.md)
  : List iterations for a OneDev project
- [`od_resolve_iteration_ids()`](https://alexseymer.github.io/onedevR/reference/od_resolve_iteration_ids.md)
  : Resolve iteration names to ids
- [`od_get_iteration()`](https://alexseymer.github.io/onedevR/reference/od_get_iteration.md)
  : Get a single iteration by id or name

## Builds and jobs

Query builds, logs, artifacts, and run/rebuild/cancel jobs.

- [`od_query_builds()`](https://alexseymer.github.io/onedevR/reference/od_query_builds.md)
  : Query OneDev builds
- [`od_get_build()`](https://alexseymer.github.io/onedevR/reference/od_get_build.md)
  : Get a single build by UI number
- [`od_get_build_params()`](https://alexseymer.github.io/onedevR/reference/od_get_build_params.md)
  : Get parameters for a build
- [`od_get_build_log()`](https://alexseymer.github.io/onedevR/reference/od_get_build_log.md)
  : Get build log lines
- [`od_wait_for_build()`](https://alexseymer.github.io/onedevR/reference/od_wait_for_build.md)
  : Wait for a build to finish, following its log
- [`od_get_build_code_problems()`](https://alexseymer.github.io/onedevR/reference/od_get_build_code_problems.md)
  : Get code problems reported in a build
- [`od_get_build_unit_test_report()`](https://alexseymer.github.io/onedevR/reference/od_get_build_unit_test_report.md)
  : Get a unit test report from a build
- [`od_download_unit_test_artifact()`](https://alexseymer.github.io/onedevR/reference/od_download_unit_test_artifact.md)
  : Download a unit test report artifact from a build
- [`od_get_build_changes_since_success()`](https://alexseymer.github.io/onedevR/reference/od_get_build_changes_since_success.md)
  : Get file changes since the previous successful similar build
- [`od_get_build_spec_schema()`](https://alexseymer.github.io/onedevR/reference/od_get_build_spec_schema.md)
  : Get the OneDev build-spec YAML schema
- [`od_check_build_spec()`](https://alexseymer.github.io/onedevR/reference/od_check_build_spec.md)
  : Validate and upgrade a build-spec YAML document
- [`od_list_build_artifacts()`](https://alexseymer.github.io/onedevR/reference/od_list_build_artifacts.md)
  : List build artifact metadata
- [`od_download_build_artifact()`](https://alexseymer.github.io/onedevR/reference/od_download_build_artifact.md)
  : Download a build artifact to a local file
- [`od_resolve_build_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_build_id.md)
  : Resolve a UI build number to the internal REST id
- [`od_run_job()`](https://alexseymer.github.io/onedevR/reference/od_run_job.md)
  : Run a CI/CD job
- [`od_rebuild_job()`](https://alexseymer.github.io/onedevR/reference/od_rebuild_job.md)
  : Rebuild (resubmit) a finished or existing build
- [`od_cancel_job()`](https://alexseymer.github.io/onedevR/reference/od_cancel_job.md)
  : Cancel a running build

## Pull requests

List, review, and write pull requests. Attachment uploads
(`attachments`) on create, description, comments, reviews and code
comments are experimental and not verified live.

- [`od_query_pull_requests()`](https://alexseymer.github.io/onedevR/reference/od_query_pull_requests.md)
  : Query OneDev pull requests
- [`od_get_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request.md)
  : Get a single pull request by UI number
- [`od_get_pull_request_assignees()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_assignees.md)
  : Get the assignees of a pull request
- [`od_get_pull_request_builds()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_builds.md)
  : Get the builds of a pull request
- [`od_get_pull_request_code_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_code_comments.md)
  : Get the code comments of a pull request
- [`od_get_pull_request_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_comments.md)
  : Get comments on a pull request
- [`od_get_pull_request_description_requirement()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_description_requirement.md)
  [`od_get_pull_request_commit_requirement()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_description_requirement.md)
  : Get the requirements for pull request texts
- [`od_get_pull_request_issues()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_issues.md)
  : Get the issues a pull request fixes
- [`od_get_pull_request_labels()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_labels.md)
  : Get the labels of a pull request
- [`od_get_pull_request_patch()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_patch.md)
  : Get the patch for a pull request
- [`od_get_pull_request_reviews()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_reviews.md)
  : Get reviews on a pull request
- [`od_create_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_create_pull_request.md)
  : Create a pull request
- [`od_add_pull_request_code_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_pull_request_code_comment.md)
  : Add a code comment to a pull request
- [`od_add_pull_request_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_pull_request_comment.md)
  : Add a comment to a pull request
- [`od_approve_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_approve_pull_request.md)
  : Approve a pull request
- [`od_request_pull_request_changes()`](https://alexseymer.github.io/onedevR/reference/od_request_pull_request_changes.md)
  : Request changes on a pull request
- [`od_merge_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_merge_pull_request.md)
  : Merge a pull request
- [`od_discard_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_discard_pull_request.md)
  : Discard a pull request
- [`od_pull_request_set_assignees()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_set_assignees.md)
  : Set the assignees of a pull request
- [`od_pull_request_set_auto_merge()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_set_auto_merge.md)
  : Enable or disable auto-merge of a pull request
- [`od_pull_request_set_description()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_set_description.md)
  : Set a pull request description
- [`od_pull_request_set_labels()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_set_labels.md)
  : Set the labels of a pull request
- [`od_pull_request_set_merge_strategy()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_set_merge_strategy.md)
  : Set the merge strategy of a pull request
- [`od_pull_request_set_title()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_set_title.md)
  : Set a pull request title
- [`od_pull_request_add_assignee()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_add_assignee.md)
  [`od_pull_request_remove_assignee()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_add_assignee.md)
  [`od_pull_request_add_reviewer()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_add_assignee.md)
  [`od_pull_request_remove_reviewer()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_add_assignee.md)
  : Add or remove pull request assignees and reviewers
- [`od_pull_request_add_label()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_add_label.md)
  [`od_pull_request_remove_label()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_add_label.md)
  : Add or remove a pull request label
- [`od_edit_pull_request_comment()`](https://alexseymer.github.io/onedevR/reference/od_edit_pull_request_comment.md)
  : Edit a pull request comment
- [`od_reply_code_comment()`](https://alexseymer.github.io/onedevR/reference/od_reply_code_comment.md)
  : Reply to a code comment
- [`od_set_code_comment_resolved()`](https://alexseymer.github.io/onedevR/reference/od_set_code_comment_resolved.md)
  : Set a code comment as resolved or unresolved
- [`od_resolve_pull_request_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_pull_request_id.md)
  : Resolve a UI pull request number to the internal REST id

## Local Git checkouts

Infer the OneDev project, issue or pull request from a checkout, check
out branches, and run a job against local changes.

- [`od_get_current_project()`](https://alexseymer.github.io/onedevR/reference/od_get_current_project.md)
  : Get the OneDev project of a local Git checkout
- [`od_get_git_remote()`](https://alexseymer.github.io/onedevR/reference/od_get_git_remote.md)
  : Get the git remote that points at the OneDev project
- [`od_get_current_branch()`](https://alexseymer.github.io/onedevR/reference/od_get_current_branch.md)
  : Get the branch of a local Git checkout
- [`od_get_current_issue_number()`](https://alexseymer.github.io/onedevR/reference/od_get_current_issue_number.md)
  : Get the issue number of the current branch
- [`od_get_current_pull_request_number()`](https://alexseymer.github.io/onedevR/reference/od_get_current_pull_request_number.md)
  : Get the pull request number of the current branch
- [`od_checkout_issue()`](https://alexseymer.github.io/onedevR/reference/od_checkout_issue.md)
  : Check out the branch of an issue
- [`od_checkout_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_checkout_pull_request.md)
  : Check out a pull request
- [`od_run_job_local()`](https://alexseymer.github.io/onedevR/reference/od_run_job_local.md)
  : Run a job against local changes

## Projects

Resolve and inspect OneDev projects.

- [`od_query_projects()`](https://alexseymer.github.io/onedevR/reference/od_query_projects.md)
  [`od_list_projects()`](https://alexseymer.github.io/onedevR/reference/od_query_projects.md)
  : Query OneDev projects
- [`od_get_project()`](https://alexseymer.github.io/onedevR/reference/od_get_project.md)
  : Get a single project
- [`od_get_project_setting()`](https://alexseymer.github.io/onedevR/reference/od_get_project_setting.md)
  : Get project settings
- [`od_get_project_clone_url()`](https://alexseymer.github.io/onedevR/reference/od_get_project_clone_url.md)
  : Get clone URLs for a project
- [`od_resolve_project_path()`](https://alexseymer.github.io/onedevR/reference/od_resolve_project_path.md)
  : Resolve the OneDev project path for a connection
- [`od_resolve_project_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_project_id.md)
  : Resolve a OneDev project path to its numeric project id

## Users

- [`od_query_users()`](https://alexseymer.github.io/onedevR/reference/od_query_users.md)
  : Query OneDev users

- [`od_get_user()`](https://alexseymer.github.io/onedevR/reference/od_get_user.md)
  : Get a single user

- [`od_get_me()`](https://alexseymer.github.io/onedevR/reference/od_get_me.md)
  :

  Get the authenticated user (`/users/me`)

- [`od_whoami()`](https://alexseymer.github.io/onedevR/reference/od_whoami.md)
  : Login name of the current user

- [`od_resolve_user_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_user_id.md)
  : Resolve a OneDev login name to its numeric user id

- [`od_get_user_emails()`](https://alexseymer.github.io/onedevR/reference/od_get_user_emails.md)
  : Get email addresses for a user

## Packages

- [`od_query_packages()`](https://alexseymer.github.io/onedevR/reference/od_query_packages.md)
  : Query OneDev packages
- [`od_get_package()`](https://alexseymer.github.io/onedevR/reference/od_get_package.md)
  : Get a package by id
- [`od_get_package_blobs()`](https://alexseymer.github.io/onedevR/reference/od_get_package_blobs.md)
  : Get blobs for a package
- [`od_get_package_labels()`](https://alexseymer.github.io/onedevR/reference/od_get_package_labels.md)
  : Get labels for a package

## Deprecated

Old names that still work and will be removed in 0.13.0. See the NEWS
entry “Upgrading”.

- [`od_get_pack()`](https://alexseymer.github.io/onedevR/reference/od_get_pack.md)
  [`od_get_pack_blobs()`](https://alexseymer.github.io/onedevR/reference/od_get_pack.md)
  [`od_get_pack_labels()`](https://alexseymer.github.io/onedevR/reference/od_get_pack.md)
  : Deprecated package functions
- [`od_resolve_code_comment()`](https://alexseymer.github.io/onedevR/reference/od_resolve_code_comment.md)
  [`od_unresolve_code_comment()`](https://alexseymer.github.io/onedevR/reference/od_resolve_code_comment.md)
  : Deprecated code comment functions

## Repository

Branches, tags, commits, and file contents.

- [`od_list_branches()`](https://alexseymer.github.io/onedevR/reference/od_list_branches.md)
  : List branches in a project
- [`od_get_branch()`](https://alexseymer.github.io/onedevR/reference/od_get_branch.md)
  : Get branch tip metadata
- [`od_get_default_branch()`](https://alexseymer.github.io/onedevR/reference/od_get_default_branch.md)
  : Get the default branch name
- [`od_list_tags()`](https://alexseymer.github.io/onedevR/reference/od_list_tags.md)
  : List tags in a project
- [`od_get_tag()`](https://alexseymer.github.io/onedevR/reference/od_get_tag.md)
  : Get tag tip metadata
- [`od_query_commits()`](https://alexseymer.github.io/onedevR/reference/od_query_commits.md)
  : Query repository commits
- [`od_get_commit()`](https://alexseymer.github.io/onedevR/reference/od_get_commit.md)
  : Get a single commit
- [`od_get_commit_message_requirement()`](https://alexseymer.github.io/onedevR/reference/od_get_commit_message_requirement.md)
  : Get the commit message requirement of a branch
- [`od_get_file()`](https://alexseymer.github.io/onedevR/reference/od_get_file.md)
  : Get a file at a revision
- [`od_get_file_text()`](https://alexseymer.github.io/onedevR/reference/od_get_file_text.md)
  : Read a repository file as text

## Utilities

Tibbles, pagination, query DSL help, downloads, and the low-level HTTP
escape hatch.

- [`od_as_tibble()`](https://alexseymer.github.io/onedevR/reference/od_as_tibble.md)
  : Convert a OneDev collection payload to a tibble
- [`od_paginate()`](https://alexseymer.github.io/onedevR/reference/od_paginate.md)
  : Paginate a list/query helper until exhausted
- [`od_get_query_description()`](https://alexseymer.github.io/onedevR/reference/od_get_query_description.md)
  : Fetch OneDev query DSL description text
- [`od_get_server_version()`](https://alexseymer.github.io/onedevR/reference/od_get_server_version.md)
  : Get the OneDev server version
- [`od_get_valid_labels()`](https://alexseymer.github.io/onedevR/reference/od_get_valid_labels.md)
  : List valid label names on this OneDev server
- [`od_get_unix_timestamp()`](https://alexseymer.github.io/onedevR/reference/od_get_unix_timestamp.md)
  : Convert a natural-language datetime to Unix milliseconds
- [`od_download()`](https://alexseymer.github.io/onedevR/reference/od_download.md)
  : Download a markdown-referenced resource with OneDev auth
- [`od_request()`](https://alexseymer.github.io/onedevR/reference/od_request.md)
  : Low-level OneDev REST request

## Groups

- [`od_query_groups()`](https://alexseymer.github.io/onedevR/reference/od_query_groups.md)
  : Query user groups
- [`od_get_group()`](https://alexseymer.github.io/onedevR/reference/od_get_group.md)
  : Get a user group by name
- [`od_list_group_members()`](https://alexseymer.github.io/onedevR/reference/od_list_group_members.md)
  : List group memberships
- [`od_add_group_member()`](https://alexseymer.github.io/onedevR/reference/od_add_group_member.md)
  : Add a user to a group
- [`od_remove_group_member()`](https://alexseymer.github.io/onedevR/reference/od_remove_group_member.md)
  : Remove a user from a group

## Experimental: webhooks and SSH keys

Not yet verified against a live OneDev server; interface and behaviour
may change.

- [`od_list_webhooks()`](https://alexseymer.github.io/onedevR/reference/od_list_webhooks.md)
  : List webhooks for a project
- [`od_get_webhook()`](https://alexseymer.github.io/onedevR/reference/od_get_webhook.md)
  : Get a webhook by ID
- [`od_create_webhook()`](https://alexseymer.github.io/onedevR/reference/od_create_webhook.md)
  : Create a webhook for a project
- [`od_delete_webhook()`](https://alexseymer.github.io/onedevR/reference/od_delete_webhook.md)
  : Delete a webhook
- [`od_list_user_ssh_keys()`](https://alexseymer.github.io/onedevR/reference/od_list_user_ssh_keys.md)
  : List SSH keys for a user
- [`od_add_user_ssh_key()`](https://alexseymer.github.io/onedevR/reference/od_add_user_ssh_key.md)
  : Add an SSH key to a user account
- [`od_delete_user_ssh_key()`](https://alexseymer.github.io/onedevR/reference/od_delete_user_ssh_key.md)
  : Delete an SSH key

## Commit statuses, build promotion, and issue/PR links

The instance used for verification has no endpoint for these; a failure
carries a hint.

- [`od_get_commit_statuses()`](https://alexseymer.github.io/onedevR/reference/od_get_commit_statuses.md)
  : Get commit statuses
- [`od_set_commit_status()`](https://alexseymer.github.io/onedevR/reference/od_set_commit_status.md)
  : Set or update a commit status
- [`od_promote_build()`](https://alexseymer.github.io/onedevR/reference/od_promote_build.md)
  : Promote a build to a new status/environment
- [`od_link_issue_to_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_link_issue_to_pull_request.md)
  : Link an issue to a pull request
- [`od_unlink_issue_from_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_unlink_issue_from_pull_request.md)
  : Remove a link between an issue and a pull request
- [`od_batch_link_issues_prs()`](https://alexseymer.github.io/onedevR/reference/od_batch_link_issues_prs.md)
  : Link multiple issue-PR pairs

## Batch operations and streaming

Bulk issue operations (one after the other, no rollback), and paging or
build logs with a callback. Verified against a live OneDev server.

- [`od_batch_create_issues()`](https://alexseymer.github.io/onedevR/reference/od_batch_create_issues.md)
  : Create multiple issues efficiently
- [`od_batch_update_issues()`](https://alexseymer.github.io/onedevR/reference/od_batch_update_issues.md)
  : Update multiple issues
- [`od_batch_transition_issues()`](https://alexseymer.github.io/onedevR/reference/od_batch_transition_issues.md)
  : Transition multiple issues to a new state
- [`od_chunked_foreach()`](https://alexseymer.github.io/onedevR/reference/od_chunked_foreach.md)
  : Process results in fixed-size chunks
- [`od_stream_query_results()`](https://alexseymer.github.io/onedevR/reference/od_stream_query_results.md)
  : Stream large query results with chunking
- [`od_stream_build_log()`](https://alexseymer.github.io/onedevR/reference/od_stream_build_log.md)
  : Stream build log output with callback processing
- [`od_write_log_file()`](https://alexseymer.github.io/onedevR/reference/od_write_log_file.md)
  : Write build log to a file

## Deprecated: parallel helpers

These never ran in parallel (every item was processed one after the
other). Use lapply().

- [`od_map_parallel()`](https://alexseymer.github.io/onedevR/reference/od_map_parallel.md)
  : Apply a function to items
- [`od_parallel_query()`](https://alexseymer.github.io/onedevR/reference/od_parallel_query.md)
  : Run multiple queries
- [`od_concurrent_stream()`](https://alexseymer.github.io/onedevR/reference/od_concurrent_stream.md)
  : Process a list of items

## Caching

Opt-in response cache, partitioned by credentials. Verified against a
live OneDev server.

- [`od_enable_cache()`](https://alexseymer.github.io/onedevR/reference/od_enable_cache.md)
  : Enable caching globally for all API requests
- [`od_disable_cache()`](https://alexseymer.github.io/onedevR/reference/od_disable_cache.md)
  : Disable caching globally
- [`od_clear_cache()`](https://alexseymer.github.io/onedevR/reference/od_clear_cache.md)
  : Clear cached data
- [`od_get_cache_stats()`](https://alexseymer.github.io/onedevR/reference/od_get_cache_stats.md)
  : Get cache statistics
- [`od_with_cache()`](https://alexseymer.github.io/onedevR/reference/od_with_cache.md)
  : Execute code within a cache context
