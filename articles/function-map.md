# Function Relationship Map & API Navigation Guide

## Overview

The onedevR package provides **more than 100 functions** organized
across multiple OneDev resource types. This guide maps those functions
to their relationships, workflows, and parameter patterns—helping you
discover the right function for your task and understand how functions
work together.

**Who is this for?** - **LLMs and AI systems** generating onedevR code
or explaining API patterns - **API users** exploring what functions are
available - **Package contributors** understanding the function
organization

### Navigation Quick Start

**If you know your resource type:** - Issues? → See [Issues
Functions](#issues-functions) - Pull Requests? → See [Pull Requests
Functions](#pull-requests-functions) - Builds? → See [Builds
Functions](#builds-functions) - Projects? → See [Projects
Functions](#projects-functions) - Users/Groups? → See [User & Group
Functions](#user--group-functions) - Repository? → See [Repository
Functions](#repository-functions)

**If you know your task:** the workflow vignettes walk through complete
examples:
[`vignette("issues-workflow")`](https://alexseymer.github.io/onedevR/articles/issues-workflow.md),
[`vignette("pull-requests-workflow")`](https://alexseymer.github.io/onedevR/articles/pull-requests-workflow.md)
and
[`vignette("builds-workflow")`](https://alexseymer.github.io/onedevR/articles/builds-workflow.md).

Functions marked **Experimental** in their help page (batch linking,
webhooks, SSH keys, adding and removing group members) are not verified
against a live server, or have no endpoint on the instance used for
verification. The “parallel” helpers are deprecated: they never ran in
parallel.

------------------------------------------------------------------------

## Conceptual Overview: Resource Hierarchy

### ASCII Diagram: OneDev API Structure

                                    OneDev Server
                                         |
                        _________________|_______________
                       |                 |               |
                  PROJECTS         USERS & GROUPS    WEBHOOKS
                       |                 |
            ___________|___________      |______
           |          |          |             |
        ISSUES   PULL-REQS   BUILDS      REPOSITORY
           |          |          |
       _____|____  ___|___    ___|___
      |   |   |  | |   |  | |   |   |
     Comments Reviews Jobs Logs Artifacts
      Fields  Links     Params  Statuses


    Resource Access Patterns:
      Query/List → (optional filtering)
      Get        → (get details for ID)
      Create     → (if supported)
      Update     → (if supported)
      Transition → (state changes)
      Link       → (connect resources)

### Typical Workflow Patterns

All onedevR functions follow these patterns:

    1. QUERY/LIST pattern:
       od_query_*(query, state, count, offset, as_tibble, conn)
       └─→ Returns list of matching items (as tibble by default)

    2. GET pattern:
       od_get_*(id_or_number, conn, use_internal_id)
       └─→ Returns single item details

    3. CREATE pattern:
       od_create_*(title/name, description, fields, conn)
       └─→ Returns created item

    4. UPDATE/TRANSITION pattern:
       od_*_set_*(id_or_number, new_value, conn)
       └─→ Returns updated item

    5. LINK/RELATE pattern:
       od_link_*_to_*(source_id, target_id, conn)
       └─→ Connects two resources

------------------------------------------------------------------------

## Issues Functions

Issues are the core task/bug tracking resource in OneDev.

### Query/List Functions

- **od_query_issues()** — Find issues with query DSL
  - `query`: Raw OneDev query string (e.g., `'"Priority" is "High"'`)
  - `state`: Filter by state (e.g., `"Open"`, `"Closed"`)
  - `count`: Max results (default 100)
  - `offset`: For pagination
  - `as_tibble`: Return tibble (default) or list
  - Returns: tibble/list of issues
- **od_list_iterations()** — List available iterations/sprints
  - Returns: tibble/list of iterations
- **od_get_iteration()** — Get one iteration by id or name
  - `iteration`: Iteration id or name
  - Returns: iteration list (`id`, `name`, …)
- **od_resolve_iteration_ids()** — Map names and/or ids to integer ids
  - `iterations`: Character names and/or numeric ids
  - Returns: integer vector; unknown names raise an error listing
    available iterations

### Get/Retrieve Functions

- **od_get_issue()** — Get single issue by UI number
  - `issue_number`: UI number like `145` or `"#145"`
  - `use_internal_id`: If TRUE, treat as internal ID (debugging)
  - Returns: Full issue object
- **od_get_issue_fields()** — Get custom fields for an issue
  - `issue_number`: UI number
  - Returns: Named list of field name → value
- **od_get_issue_comments()** — Get all comments on an issue
  - `issue_number`: UI number
  - `as_tibble`: Return format (default tibble)
  - Returns: tibble/list of comments
- **od_get_issue_pull_requests()** — Get PRs linked to an issue
  - `issue_number`: UI number
  - `as_tibble`: Return format
  - Returns: tibble/list of linked PRs

### Create Functions

- **od_create_issue()** — Create a new issue
  - `title`: Issue title (required)
  - `description`: Markdown description (default `""`)
  - `fields`: Named list of custom fields
  - `iteration_ids`: Optional iteration IDs or names
  - Returns: Created issue object

### Update Functions

- **od_issue_set_title()** — Change issue title
  - `issue_number`: UI number
  - `title`: New title
  - Returns: Updated issue
- **od_issue_set_description()** — Change issue description
  - `issue_number`: UI number
  - `description`: New description
  - Returns: Updated issue
- **od_issue_set_fields()** — Set custom fields
  - `issue_number`: UI number
  - `fields`: Named list of field values
  - Returns: Updated issue
- **od_issue_transition_state()** — Change issue state
  - `issue_number`: UI number
  - `state`: New state (e.g., `"Closed"`, `"In Progress"`)
  - Returns: Updated issue

### Add/Comment Functions

- **od_add_issue_comment()** — Add a comment to an issue
  - `issue_number`: UI number
  - `content`: Comment text (Markdown)
  - `user`: Optional author (login name or id), sent as `userId`; use it
    when HTTP 500 and a 403 on `/users/me` point to a token without a
    user identity
  - Sends `issueId` + `content` (+ `userId`); check
    [`od_get_issue_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_comments.md)
    before retrying after an error
  - Returns: Created comment object
- **od_add_issue_iterations()** — Add iterations to an issue
  - `issue_number`: UI number
  - `iteration_ids`: Iteration IDs or names
  - Returns: Updated issue

### Link/Connect Functions

- **od_link_issue_to_pull_request()** — Link issue to PR
  - `issue_number`: UI number
  - `pull_request_number`: PR UI number
  - Returns: Link confirmation
- **od_unlink_issue_from_pull_request()** — Remove issue-PR link
  - `issue_number`: UI number
  - `pull_request_number`: PR UI number
  - Returns: Unlink confirmation

------------------------------------------------------------------------

## Pull Requests Functions

Pull Requests (PRs) are code review and merge requests.

### Query/List Functions

- **od_query_pull_requests()** — Find PRs with query DSL
  - `query`: Raw query string
  - `state`: Filter by state (e.g., `"Open"`, `"Merged"`)
  - `count`: Max results
  - `offset`: Pagination
  - `as_tibble`: Return format
  - Returns: tibble/list of PRs

### Get/Retrieve Functions

- **od_get_pull_request()** — Get single PR by UI number
  - `pull_request_number`: UI number
  - `use_internal_id`: Debugging flag
  - Returns: Full PR object
- **od_get_pull_request_comments()** — Get all PR comments
  - `pull_request_number`: UI number
  - `as_tibble`: Return format
  - Returns: tibble/list of comments
- **od_get_pull_request_reviews()** — Get PR reviews
  - `pull_request_number`: UI number
  - `as_tibble`: Return format
  - Returns: tibble/list of reviews
- **od_get_pull_request_issues()** — Get the issues a PR fixes
  - `pull_request_number`: UI number
  - `as_tibble`: Return format
  - Returns: tibble with the column `id` (internal issue ids), or a list

### Create Functions

- **od_create_pull_request()** — Create a new PR
  - `target_branch`: Target branch (e.g., `"main"`)
  - `source_branch`: Source branch
  - `title`: PR title
  - `description`: PR description
  - Returns: Created PR object

### Update/State Functions

- **od_approve_pull_request()** — Approve a PR
  - `pull_request_number`: UI number
  - Returns: Updated PR
- **od_request_pull_request_changes()** — Request changes on PR
  - `pull_request_number`: UI number
  - Returns: Updated PR
- **od_merge_pull_request()** — Merge a PR
  - `pull_request_number`: UI number
  - Returns: Merged PR object
- **od_discard_pull_request()** — Close/discard a PR
  - `pull_request_number`: UI number
  - Returns: Discarded PR object

### Add/Comment Functions

- **od_add_pull_request_comment()** — Add comment to PR
  - `pull_request_number`: UI number
  - `content`: Comment text
  - Returns: Created comment object

------------------------------------------------------------------------

## Builds Functions

Builds are CI/CD pipeline executions.

### Query/List Functions

- **od_query_builds()** — Find builds with query DSL
  - `query`: Raw query string
  - `count`: Max results
  - `offset`: Pagination
  - `as_tibble`: Return format
  - Returns: tibble/list of builds

### Get/Retrieve Functions

- **od_get_build()** — Get single build by number
  - `build_number`: Build number
  - `use_internal_id`: Debugging flag
  - Returns: Full build object
- **od_get_build_params()** — Get build parameters
  - `build_number`: Build number
  - `use_internal_id`: Debugging flag
  - Returns: Named list of parameters
- **od_get_build_log()** — Get build log
  - `build_number`: Build number
  - `job_name`: Optional job name filter
  - `tail`: Show last N lines
  - `use_internal_id`: Debugging flag
  - Returns: Log content (character)

### Job Management

- **od_run_job()** — Trigger a build job
  - `build_number`: Build number
  - `job_name`: Job name to run
  - `use_internal_id`: Debugging flag
  - Returns: Job execution result
- **od_rebuild_job()** — Rebuild a failed job
  - `build_number`: Build number
  - `job_name`: Job to rebuild
  - `use_internal_id`: Debugging flag
  - Returns: Rebuild result
- **od_cancel_job()** — Cancel a running job
  - `build_number`: Build number
  - `use_internal_id`: Debugging flag
  - Returns: Cancellation result

### Artifacts

- **od_list_build_artifacts()** — List build artifacts
  - `build_number`: Build number
  - `as_tibble`: Return format
  - `use_internal_id`: Debugging flag
  - Returns: tibble/list of artifacts
- **od_download_build_artifact()** — Download artifact
  - `build_number`: Build number
  - `artifact_path`: Path within artifact
  - `path`: Local save path
  - `use_internal_id`: Debugging flag
  - Returns: Downloaded file path

### Promotion

- **od_promote_build()** — Promote build (release/deploy)
  - `build_number`: Build number
  - `status`: Target promotion status name (e.g. `"staging"`,
    `"production"`)
  - `use_internal_id`: Debugging flag
  - Returns: Promotion result

------------------------------------------------------------------------

## Projects Functions

Projects are the top-level organizational unit.

### Query/List Functions

- **od_query_projects()** — Find projects by criteria
  - `query`: Raw query string
  - `count`: Max results
  - `offset`: Pagination
  - `as_tibble`: Return format
  - Returns: tibble/list of projects
- **od_list_projects()** — List all projects
  - `count`: Max results
  - `offset`: Pagination
  - `as_tibble`: Return format
  - Returns: tibble/list of projects

### Get/Retrieve Functions

- **od_get_project()** — Get single project details
  - `project`: Project path or ID
  - Returns: Full project object
- **od_get_project_clone_url()** — Get git clone URL
  - `project`: Project path or ID
  - Returns: Clone URL (character)

### Webhooks

- **od_list_webhooks()** — List project webhooks
  - `project`: Project path or ID
  - `as_tibble`: Return format
  - Returns: tibble/list of webhooks
- **od_get_webhook()** — Get single webhook
  - `webhook_id`: Webhook ID
  - `project`: Project path or ID
  - Returns: Webhook object
- **od_create_webhook()** — Create new webhook
  - `url`: Webhook URL (where OneDev posts events)
  - `events`: List of event types (e.g., `c("issues", "pr")`)
  - `project`: Project path or ID
  - Returns: Created webhook object
- **od_delete_webhook()** — Delete a webhook
  - `webhook_id`: Webhook ID
  - `project`: Project path or ID
  - Returns: Deletion confirmation

------------------------------------------------------------------------

## Repository Functions

Repository functions access git information: branches, tags, commits,
files.

### Branches

- **od_list_branches()** — List all branches
  - `project`: Project path or ID
  - Returns: Character vector of branch names
- **od_get_default_branch()** — Get default branch
  - `project`: Project path or ID
  - Returns: Branch name (character)
- **od_get_branch()** — Get branch details
  - `branch`: Branch name
  - `project`: Project path or ID
  - Returns: Branch object

### Tags

- **od_list_tags()** — List all tags
  - `project`: Project path or ID
  - Returns: Character vector of tag names
- **od_get_tag()** — Get tag details
  - `tag`: Tag name
  - `project`: Project path or ID
  - Returns: Tag object

### Commits

- **od_query_commits()** — Find commits by criteria
  - `query`: Raw query string
  - `count`: Max results
  - `offset`: Pagination
  - `as_tibble`: Return format
  - `project`: Project path or ID
  - Returns: tibble/list of commits
- **od_get_commit()** — Get commit details
  - `revision`: Commit SHA or reference
  - `project`: Project path or ID
  - Returns: Commit object
- **od_set_commit_status()** — Set commit build status
  - `revision`: Commit SHA
  - `status`: Status (e.g., `"success"`, `"failure"`, `"pending"`)
  - `description`: Optional status description
  - `target_url`: Optional link
  - `project`: Project path or ID
  - Returns: Status object
- **od_get_commit_statuses()** — Get commit statuses
  - `revision`: Commit SHA
  - `project`: Project path or ID
  - Returns: List of statuses

### Files

- **od_get_file()** — Get file metadata
  - `revision`: Branch/tag/commit
  - `path`: File path in repo
  - `project`: Project path or ID
  - Returns: File object
- **od_get_file_text()** — Get file content as text
  - `revision`: Branch/tag/commit
  - `path`: File path in repo
  - `project`: Project path or ID
  - Returns: File content (character)

------------------------------------------------------------------------

## User & Group Functions

User and group functions manage authentication, permissions, and
identities.

### User Management

- **od_get_me()** — Get current authenticated user
- **od_whoami()** — Login name of the current user; falls back to the
  configured `username` when `GET /users/me` is refused (HTTP
  401/403/404)
  - Returns: Current user object
- **od_get_user()** — Get user details by login
  - `user`: Login name or ID
  - `use_internal_id`: Debugging flag
  - Returns: User object
- **od_query_users()** — Find users by criteria
  - `query`: Raw query string
  - `count`: Max results
  - `offset`: Pagination
  - `as_tibble`: Return format
  - Returns: tibble/list of users

### User Authentication

- **od_get_user_emails()** — List user emails
  - `user`: Optional user (default: current user)
  - `as_tibble`: Return format
  - Returns: tibble/list of emails
- **od_list_user_ssh_keys()** — List SSH keys
  - `user`: Optional user (default: current user)
  - `as_tibble`: Return format
  - Returns: tibble/list of SSH keys
- **od_add_user_ssh_key()** — Add SSH key to user
  - `content`: SSH public key content
  - `name`: Optional key label
  - `user`: Optional user (default: current user)
  - Returns: Created key object
- **od_delete_user_ssh_key()** — Remove SSH key
  - `ssh_key_id`: Key ID (global)
  - Returns: Deletion confirmation

### Group Management

- **od_query_groups()** — Find groups by criteria
  - `query`: Raw query string
  - `count`: Max results
  - `offset`: Pagination
  - `as_tibble`: Return format
  - Returns: tibble/list of groups
- **od_get_group()** — Get group details
  - `name`: Group name or numeric id
  - Returns: Group object
- **od_list_group_members()** — List group memberships
  - `group_name`: Group name or numeric id
  - `as_tibble`: Return format
  - Returns: tibble/list of memberships (`id`, `userId`, `groupId`)
- **od_add_group_member()** — Add user to group
  - `group_name`: Group name
  - `user`: User login or ID
  - Returns: Id of the membership
- **od_remove_group_member()** — Remove user from group
  - `group_name`: Group name
  - `user`: User login or ID
  - Returns: Updated group

------------------------------------------------------------------------

## Packages Functions

Package functions access package/release artifacts.

### Query/List Functions

- **od_query_packages()** — Find packages by criteria
  - `query`: Raw query string
  - `count`: Max results
  - `offset`: Pagination
  - `as_tibble`: Return format
  - Returns: tibble/list of packages

### Get/Retrieve Functions

- **od_get_package()** — Get package details
  - `package_id`: Package ID
  - Returns: Package object
- **od_get_package_blobs()** — List package files
  - `package_id`: Package ID
  - `as_tibble`: Return format
  - Returns: tibble/list of blobs/files
- **od_get_package_labels()** — List package labels
  - `package_id`: Package ID
  - `as_tibble`: Return format
  - Returns: tibble/list of labels

------------------------------------------------------------------------

## Resolution Functions (ID Converters)

OneDev has two ID systems: **UI numbers** (what you see in web UI) and
**internal REST IDs**. Resolution functions convert between them.

### Why Resolution Matters

    UI Numbers → User-friendly but context-specific
      Issue #145 (in project context)
      PR !42 (in project context)
      Build 789 (in project context)

    Internal IDs → Unique across API
      Issue ID 1234 (globally unique)
      PR ID 5678
      Build ID 9012

Most functions automatically handle this conversion. Use these when you
have an ID and need the other form.

### Resolution Functions

- **od_resolve_issue_id()** — Convert UI number to internal ID
  - `issue_number`: UI number like `145` or `"#145"`
  - Returns: Internal ID (integer)
- **od_resolve_pull_request_id()** — Convert PR number to internal ID
  - `pull_request_number`: UI number like `42` or `"!42"`
  - Returns: Internal ID (integer)
- **od_resolve_build_id()** — Convert build number to internal ID
  - `build_number`: Build number
  - Returns: Internal ID (integer)
- **od_resolve_user_id()** — Convert username to internal ID
  - `user`: Login name
  - Returns: Internal ID (integer)
- **od_resolve_project_id()** — Convert project path to ID
  - `project`: Project path like `"group/project"`
  - Returns: Internal ID (integer)
- **od_resolve_project_path()** — Get current project path
  - Returns: Project path from connection

### When to Use `use_internal_id = TRUE`

Most `od_get_*()` and similar functions have a `use_internal_id`
parameter. Use `TRUE` only when: - You’re debugging API responses - You
have an internal ID and want to skip resolution - You’re working with
raw API responses

Default is `FALSE`—always use UI numbers.

------------------------------------------------------------------------

## Parameter Patterns Table

Common parameters across onedevR functions:

| Pattern | Meaning | Used In | Example |
|----|----|----|----|
| `conn = NULL` | Connection object or NULL to auto-resolve | All functions | `conn = od_connection(...)` |
| `as_tibble = NULL` | Return tibble (TRUE) or list (FALSE); NULL uses default | Query/list functions | `od_query_issues(as_tibble = FALSE)` |
| `project = NULL` | Project path/ID or NULL for default | Project-scoped functions | `project = "group/my-project"` |
| `use_internal_id = FALSE` | Treat input as internal ID (debugging) | Getter functions | `od_get_issue(999, use_internal_id = TRUE)` |
| `issue_number` | UI number like `145` or `"#145"` | Issue functions | `od_get_issue(145)` |
| `pull_request_number` | UI number like `42` or `"!42"` | PR functions | `od_get_pull_request(42)` |
| `build_number` | Build number | Build functions | `od_get_build(123)` |
| `query` | Raw OneDev query DSL string | Query functions | `query = '"Priority" is "High"'` |
| `state` | State filter (e.g., “Open”, “Closed”) | Query functions | `state = "Open"` |
| `count` | Maximum results to return | Pagination | `count = 50` |
| `offset` | Starting position for results | Pagination | `offset = 100` |
| `content` | Text content (Markdown) | Comments, webhooks | `content = "Great work!"` |
| `title` | Item title | Create/update | `title = "New Issue"` |
| `description` | Item description (Markdown) | Create/update | `description = "Full details"` |
| `fields` | Named list of custom fields | Issues, create | `fields = list(priority = "High")` |
| `url` | Web URL (for webhooks, file paths) | Webhooks, download | `url = "https://example.com/webhook"` |

------------------------------------------------------------------------

## Low-Level Escape Hatch: od_request()

When no high-level function fits your use case, use the low-level
**od_request()** function to make custom API calls.

### Basic Syntax

``` r

od_request(
  method = "GET",
  endpoint = "/issues",
  query = list(count = 10),
  body = NULL,
  conn = NULL
)
```

### Parameters

- **method** — HTTP method: `"GET"`, `"POST"`, `"PUT"`, `"DELETE"`
- **endpoint** — API path (e.g., `"/issues"`, `"/issues/123"`)
- **query** — List of query parameters (converted to URL query string)
- **body** — Request body (list, auto-JSON encoded)
- **conn** — Connection object

### When to Use od_request()

- Creating resources not in high-level functions
- Custom query filters not in high-level functions
- Bulk operations
- API endpoints added after package release

### Examples

``` r

# GET request
issues <- od_request(
  "GET",
  "/issues",
  query = list(query = '"Priority" is "High"', count = 20),
  conn = conn
)

# POST request (create resource)
new_comment <- od_request(
  "POST",
  "/issue-comments",
  body = list(issueId = 123L, content = "Hello"),
  conn = conn
)

# PUT request (update resource)
od_request(
  "PUT",
  "/issues/123",
  body = list(title = "New title"),
  conn = conn
)

# DELETE request
od_request(
  "DELETE",
  "/memberships/456",
  conn = conn
)
```

### Response Handling

[`od_request()`](https://alexseymer.github.io/onedevR/reference/od_request.md)
returns the parsed JSON response as an R list. For list/array endpoints,
results are automatically wrapped:

``` r

# Query endpoints return wrapped response
response <- od_request("GET", "/issues", ...)
issues <- response$data  # or response$items (endpoint-specific)

# Single-item endpoints return the item directly
issue <- od_request("GET", "/issues/123", ...)
```

Check OneDev’s API documentation (or `od_request("GET", "/doc")`) for
exact response shapes.

------------------------------------------------------------------------

## Summary & Quick Reference

    THREE WAYS TO GET HELP:

    1. Know the resource? → See §2-8 (Issues, PRs, Builds, etc.)
       Example: "I need to work with issues" → Section 2

    2. Know the operation? → See Parameter Patterns Table
       Example: "How do I search?" → Use od_query_*()

    3. Know nothing? → See the workflow vignettes listed under "See Also"
       Example: "How do I merge a PR?" → vignette("pull-requests-workflow")

    REMEMBER:
    - All functions use UI numbers (#145, !42, not internal IDs)
    - Query/list functions return tibbles by default
    - Workflows typically: Query → Get → Update → Transition
    - Use od_request() only when no high-level function exists
    - Connection is auto-resolved from environment or explicit object

------------------------------------------------------------------------

## See Also

For detailed workflows and examples:

- [`vignette("getting-started")`](https://alexseymer.github.io/onedevR/articles/getting-started.md)
  — Basic setup and first steps
- [`vignette("issues-workflow")`](https://alexseymer.github.io/onedevR/articles/issues-workflow.md)
  — Issue management workflows
- [`vignette("pull-requests-workflow")`](https://alexseymer.github.io/onedevR/articles/pull-requests-workflow.md)
  — PR review and merge workflows
- [`vignette("builds-workflow")`](https://alexseymer.github.io/onedevR/articles/builds-workflow.md)
  — Build querying and promotion workflows

For API reference: - `?od_query_issues()` and related function docs -
OneDev REST API documentation: <https://docs.onedev.io/restful-api> (per
instance: `https://<host>/~help/api`)
