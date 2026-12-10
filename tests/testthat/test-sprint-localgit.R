# Local Git commands (issues #91 to #94), run against real temporary
# repositories. The "server" is a directory of bare repositories: a git
# insteadOf rule rewrites the connection host to it, and the REST and tod
# calls go to local_fake_server().

host <- "https://onedev.example.test"
ssh_root <- "ssh://git@onedev.example.test:6611"
token <- "SECRET-TOKEN-0123456789"

git <- function(dir, ...) {
  out <- suppressWarnings(
    system2("git", shQuote(c("-C", dir, ...)), stdout = TRUE, stderr = TRUE)
  )
  if (!is.null(attr(out, "status"))) {
    stop("test git failed: ", paste(c(..., out), collapse = " "))
  }
  as.character(out)
}

write_file <- function(dir, name, text) writeLines(text, file.path(dir, name))

commit_file <- function(dir, name, text) {
  write_file(dir, name, text)
  git(dir, "add", "--", name)
  git(dir, "commit", "-q", "-m", paste("add", name))
  git(dir, "rev-parse", "HEAD")
}

# Isolated git configuration, a server with project group/proj, and a clone
local_git_world <- function(env = parent.frame()) {
  skip_on_os("windows")
  skip_if(!nzchar(Sys.which("git")), "git not available")
  root <- withr::local_tempdir(.local_envir = env)
  server <- file.path(root, "server")
  dir.create(server)
  config <- file.path(root, "gitconfig")
  writeLines(c(
    "[user]", "name = Tester", "email = tester@example.test",
    "[init]", "defaultBranch = main",
    "[protocol \"file\"]", "allow = always",
    paste0("[url \"file://", server, "/\"]"), paste0("insteadOf = ", host, "/")
  ), config)
  withr::local_envvar(
    c(
      GIT_CONFIG_GLOBAL = config, GIT_CONFIG_NOSYSTEM = "1",
      GIT_CONFIG_COUNT = NA, GIT_DIR = NA, GIT_WORK_TREE = NA, GIT_INDEX_FILE = NA
    ),
    .local_envir = env
  )

  seed <- file.path(root, "seed")
  dir.create(seed)
  git(seed, "init", "-q")
  commit_file(seed, "a.txt", "one")
  new_project <- function(path, from = seed) {
    bare <- file.path(server, path)
    dir.create(dirname(bare), recursive = TRUE, showWarnings = FALSE)
    git(root, "clone", "-q", "--bare", from, bare)
    bare
  }
  bare <- new_project("group/proj")
  work <- file.path(root, "work")
  git(root, "clone", "-q", bare, work)
  git(work, "remote", "set-url", "origin", paste0(ssh_root, "/group/proj.git"))

  list(
    root = root, server = server, seed = seed, bare = bare, work = work,
    new_project = new_project,
    conn = list(host = host, token = token)
  )
}

# Commit on a server branch, as another user would
server_commit <- function(world, branch, name, text) {
  other <- tempfile("other-", tmpdir = world$root)
  git(world$root, "clone", "-q", world$bare, other)
  exists <- length(git(other, "branch", "-r", "--list", paste0("origin/", branch))) > 0
  if (exists) {
    git(other, "checkout", "-q", branch)
  } else {
    git(other, "checkout", "-q", "-b", branch)
  }
  hash <- commit_file(other, name, text)
  git(other, "push", "-q", "origin", branch)
  hash
}

onedev_replies <- function(...) {
  replies <- c(
    list(`/tod/get-clone-roots` = list(http = host, ssh = ssh_root)),
    list(...)
  )
  function(method, endpoint, query, body) replies[[endpoint]]
}

endpoints <- function(server) vapply(server$calls, `[[`, "", "endpoint")

# A `git` on the PATH that logs its command line, the command line of the shell
# that ran it and the injected configuration. With `leak = TRUE`, network
# commands fail and print the header, as a careless hook or helper might.
local_git_spy <- function(world, leak = FALSE, env = parent.frame()) {
  skip_if(!file.exists("/proc/self/cmdline"), "needs /proc")
  bin <- file.path(world$root, "bin")
  dir.create(bin)
  argv <- file.path(world$root, "argv.log")
  injected <- file.path(world$root, "env.log")
  writeLines(c(
    "#!/bin/sh",
    paste0("{ printf '%s\\n' \"$*\"; tr '\\0' ' ' < /proc/$PPID/cmdline; echo; } >> '", argv, "'"),
    paste0(
      "printf '%s|%s|%s\\n' \"$3\" \"$GIT_CONFIG_KEY_0\" \"$GIT_CONFIG_VALUE_0\" >> '",
      injected, "'"
    ),
    if (leak) {
      c(
        "case \"$3\" in fetch|push)",
        "  echo \"fatal: $GIT_CONFIG_VALUE_0 rejected\" >&2; exit 128;;",
        "esac"
      )
    },
    paste0("exec '", Sys.which("git"), "' \"$@\"")
  ), file.path(bin, "git"))
  Sys.chmod(file.path(bin, "git"), "755")
  withr::local_path(bin, .local_envir = env)
  list(argv = function() readLines(argv), env = function() readLines(injected))
}

# --- #91 current project and remote -----------------------------------------

test_that("the project comes from the single remote without a request", {
  world <- local_git_world()
  server <- local_fake_server(onedev_replies())

  expect_equal(od_get_current_project(world$work, conn = world$conn), "group/proj")
  expect_equal(od_get_git_remote(world$work, conn = world$conn), "origin")
  expect_length(server$calls, 0L)

  git(world$work, "remote", "set-url", "origin", "http://bob:pw@elsewhere.test:8080/a/b/c.git/")
  expect_equal(od_get_current_project(world$work, conn = world$conn), "a/b/c")
})

test_that("among several remotes the one on the OneDev server is used", {
  world <- local_git_world()
  server <- local_fake_server(onedev_replies())
  git(world$work, "remote", "add", "aaa", "https://github.example.test/x/y.git")
  dir.create(file.path(world$work, "sub"))

  sub_dir <- file.path(world$work, "sub")
  expect_equal(od_get_git_remote(sub_dir, conn = world$conn), "origin")
  expect_equal(od_get_current_project(sub_dir, conn = world$conn), "group/proj")
  expect_equal(unique(endpoints(server)), "/tod/get-clone-roots")

  git(world$work, "remote", "set-url", "origin", "https://other.example.test/group/proj")
  expect_error(od_get_current_project(world$work, conn = world$conn), "points to a OneDev project")
})

test_that("unusable checkouts are errors", {
  world <- local_git_world()
  local_fake_server(onedev_replies())
  plain <- withr::local_tempdir()
  withr::local_envvar(GIT_CEILING_DIRECTORIES = dirname(plain))

  expect_error(od_get_current_project(plain, conn = world$conn), "not inside a Git repository")
  expect_error(od_get_current_project(file.path(plain, "no"), conn = world$conn), "existing directory")
  expect_error(od_get_git_remote(world$seed, conn = world$conn), "No git remotes")
  git(world$work, "remote", "set-url", "origin", "git@onedev.example.test:group/proj.git")
  expect_error(od_get_current_project(world$work, conn = world$conn), "ssh://")
})

# --- #92 current references --------------------------------------------------

test_that("the issue number is read from the branch name", {
  world <- local_git_world()
  server <- local_fake_server()
  numbers <- c(
    "issue-5" = 5L, "issue-12-fix-it" = 12L, "alice/issue-7" = 7L,
    "a/b/issue-100000-x_y" = 100000L
  )
  for (branch in names(numbers)) {
    git(world$work, "checkout", "-q", "-B", branch)
    expect_identical(od_get_current_issue_number(world$work), numbers[[branch]], info = branch)
  }
  for (branch in c("main-2", "myissue-5", "issue-", "issue-5x", "issue-9/more")) {
    git(world$work, "checkout", "-q", "-B", branch)
    expect_error(
      od_get_current_issue_number(world$work), "Could not infer an issue number",
      info = branch
    )
    git(world$work, "checkout", "-q", "main")
    git(world$work, "branch", "-q", "-D", branch)
  }
  git(world$work, "checkout", "-q", "--detach")
  expect_error(od_get_current_issue_number(world$work), "detached HEAD")
  expect_length(server$calls, 0L)
})

test_that("the pull request number needs exactly one open match", {
  world <- local_git_world()
  found <- list(list(id = 900, number = 42))
  server <- local_fake_server(function(method, endpoint, query, body) found)
  git(world$work, "checkout", "-q", "-b", "feature/x")

  expect_identical(od_get_current_pull_request_number(world$work, conn = world$conn), 42L)
  expect_equal(server$calls[[1]]$endpoint, "/pulls")
  expect_equal(
    server$calls[[1]]$query$query,
    '"Target Project" is "group/proj" and open and "Source Branch" is "feature/x"'
  )

  found <- list()
  expect_error(od_get_current_pull_request_number(world$work, conn = world$conn), "found 0")
  found <- list(list(number = 1), list(number = 2))
  expect_error(od_get_current_pull_request_number(world$work, conn = world$conn), "found several")
  git(world$work, "checkout", "-q", "--detach")
  expect_error(od_get_current_pull_request_number(world$work, conn = world$conn), "detached HEAD")
})

# --- #93 checkout ------------------------------------------------------------

issue_server <- function(project = "group/proj", env = parent.frame()) {
  local_fake_server(
    onedev_replies(
      `/tod/get-issue` = list(Project = project),
      `/tod/ensure-issue-branch` = "issue-5-fix"
    ),
    env = env
  )
}

test_that("od_checkout_issue creates, tracks and later fast-forwards the branch", {
  world <- local_git_world()
  server <- issue_server()
  first <- server_commit(world, "issue-5-fix", "b.txt", "two")

  done <- od_checkout_issue(5, world$work, conn = world$conn)
  expect_equal(
    done,
    list(project = "group/proj", remote = "origin", branch = "issue-5-fix", commit = first)
  )
  expect_equal(git(world$work, "symbolic-ref", "--short", "HEAD"), "issue-5-fix")
  expect_equal(git(world$work, "rev-parse", "HEAD"), first)
  expect_equal(git(world$work, "rev-parse", "--abbrev-ref", "@{upstream}"), "origin/issue-5-fix")

  expect_equal(
    endpoints(server),
    c("/tod/get-issue", "/tod/ensure-issue-branch")
  )
  expect_equal(
    server$calls[[1]]$query,
    list(currentProject = "group/proj", reference = "5", forWrite = "false")
  )
  expect_equal(server$calls[[2]]$method, "POST")
  expect_equal(
    server$calls[[2]]$query,
    list(currentProject = "group/proj", reference = "5")
  )

  git(world$work, "checkout", "-q", "main")
  second <- server_commit(world, "issue-5-fix", "c.txt", "three")
  od_checkout_issue("#5", world$work, for_write = TRUE, conn = world$conn)
  expect_equal(git(world$work, "rev-parse", "HEAD"), second)
  expect_equal(server$calls[[3]]$query$forWrite, "true")
})

test_that("uncommitted work stops a checkout before the server is changed", {
  world <- local_git_world()
  server <- issue_server()
  server_commit(world, "issue-5-fix", "b.txt", "two")

  git(world$work, "config", "status.showUntrackedFiles", "no")
  write_file(world$work, "new.txt", "untracked")
  expect_error(od_checkout_issue(5, world$work, conn = world$conn), "uncommitted changes")
  unlink(file.path(world$work, "new.txt"))
  write_file(world$work, "a.txt", "changed")
  expect_error(od_checkout_issue(5, world$work, conn = world$conn), "uncommitted changes")
  expect_error(od_checkout_pull_request(1, world$work, conn = world$conn), "uncommitted changes")

  expect_length(server$calls, 0L)
  expect_equal(readLines(file.path(world$work, "a.txt")), "changed")
  expect_equal(git(world$work, "symbolic-ref", "--short", "HEAD"), "main")
})

test_that("a checkout does not overwrite ignored files", {
  world <- local_git_world()
  issue_server()
  server_commit(world, "issue-5-fix", "local.cfg", "from server")
  writeLines("local.cfg", file.path(world$work, ".git", "info", "exclude"))
  write_file(world$work, "local.cfg", "mine")

  expect_error(od_checkout_issue(5, world$work, conn = world$conn), "checkout")
  expect_equal(readLines(file.path(world$work, "local.cfg")), "mine")
  expect_equal(git(world$work, "symbolic-ref", "--short", "HEAD"), "main")
})

test_that("a diverged branch and a foreign issue are refused", {
  world <- local_git_world()
  issue_server()
  server_commit(world, "issue-5-fix", "b.txt", "two")
  git(world$work, "checkout", "-q", "-b", "issue-5-fix")
  mine <- commit_file(world$work, "mine.txt", "local")
  git(world$work, "checkout", "-q", "main")

  expect_error(od_checkout_issue(5, world$work, conn = world$conn), "diverged")
  expect_equal(git(world$work, "symbolic-ref", "--short", "HEAD"), "main")
  expect_equal(git(world$work, "rev-parse", "issue-5-fix"), mine)

  server <- issue_server(project = "group/other")
  expect_error(od_checkout_issue(5, world$work, conn = world$conn), "belongs to project")
  expect_equal(endpoints(server), "/tod/get-issue")
})

test_that("the token reaches git through the environment only", {
  world <- local_git_world()
  issue_server()
  server_commit(world, "issue-5-fix", "b.txt", "two")
  spy <- local_git_spy(world)

  messages <- capture.output(
    done <- od_checkout_issue(5, world$work, conn = world$conn),
    type = "message"
  )
  expect_false(any(grepl(token, c(spy$argv(), messages, unlist(done)), fixed = TRUE)))
  expect_true(any(grepl(" fetch ", spy$argv(), fixed = TRUE)))
  expect_true(
    paste0(
      "fetch|http.", host, "/.extraHeader|Authorization: Bearer ", token
    ) %in% spy$env()
  )
  # Not left behind in the repository or in the R session
  expect_false(any(grepl(token, readLines(file.path(world$work, ".git", "config")), fixed = TRUE)))
  expect_identical(Sys.getenv("GIT_CONFIG_VALUE_0", NA), NA_character_)
  expect_identical(Sys.getenv("GIT_CONFIG_COUNT", NA), NA_character_)
})

test_that("git errors never show the token", {
  world <- local_git_world()
  issue_server()
  local_git_spy(world, leak = TRUE)

  for (conn in list(
    world$conn,
    list(host = host, auth = "basic", username = "bob", password = token)
  )) {
    error <- expect_error(od_checkout_issue(5, world$work, conn = conn), "git fetch")
    basic <- jsonlite::base64_enc(charToRaw(paste0("bob:", token)))
    expect_false(grepl(token, conditionMessage(error), fixed = TRUE))
    expect_false(grepl(basic, conditionMessage(error), fixed = TRUE))
    expect_match(conditionMessage(error), "***", fixed = TRUE)
  }
})

pr_server <- function(status, source, commit, env = parent.frame()) {
  local_fake_server(
    onedev_replies(`/tod/get-pull-request` = list(
      status = status, sourceProject = source, targetProject = "group/proj",
      sourceBranch = "feature", headCommitHash = commit
    )),
    env = env
  )
}

test_that("od_checkout_pull_request checks out the branch of an open pull request", {
  world <- local_git_world()
  head <- server_commit(world, "feature", "f.txt", "feature")
  server <- pr_server("OPEN", "group/proj", head)

  done <- od_checkout_pull_request("#3", world$work, conn = world$conn)
  expect_equal(done$branch, "feature")
  expect_equal(git(world$work, "symbolic-ref", "--short", "HEAD"), "feature")
  expect_equal(git(world$work, "rev-parse", "HEAD"), head)
  expect_equal(server$calls[[1]]$query, list(currentProject = "group/proj", reference = "3"))
})

test_that("a closed pull request is checked out detached", {
  world <- local_git_world()
  head <- server_commit(world, "feature", "f.txt", "feature")
  pr_server("MERGED", "group/proj", head)

  done <- od_checkout_pull_request(3, world$work, conn = world$conn)
  expect_identical(done$branch, NA_character_)
  expect_equal(git(world$work, "rev-parse", "HEAD"), head)
  expect_error(git(world$work, "symbolic-ref", "--quiet", "HEAD"))
})

test_that("for_write on a fork re-points the remote to the source project", {
  world <- local_git_world()
  fork <- world$new_project("group/fork")
  other <- file.path(world$root, "forkwork")
  git(world$root, "clone", "-q", fork, other)
  git(other, "checkout", "-q", "-b", "feature")
  head <- commit_file(other, "f.txt", "feature")
  git(other, "push", "-q", "origin", "feature")
  server <- pr_server("OPEN", "group/fork", head)

  expect_message(
    done <- od_checkout_pull_request(3, world$work, for_write = TRUE, conn = world$conn),
    "group/fork"
  )
  expect_equal(done$project, "group/fork")
  expect_equal(git(world$work, "remote", "get-url", "origin"), paste0(ssh_root, "/group/fork.git"))
  expect_equal(git(world$work, "rev-parse", "HEAD"), head)
  expect_equal(server$calls[[1]]$query$forWrite, "true")
})

test_that("a re-pointed remote URL does not carry the token", {
  world <- local_git_world()
  url <- paste0("http://bob:", token, "@onedev.example.test/group/proj.git")
  git(world$work, "remote", "set-url", "origin", url)
  spy <- local_git_spy(world)

  suppressMessages(.od_git_switch_remote(world$work, "origin", url, "group/fork", world$conn))
  expect_equal(
    git(world$work, "remote", "get-url", "origin"),
    "http://onedev.example.test/group/fork.git"
  )
  expect_false(any(grepl(token, spy$argv(), fixed = TRUE)))
})

# --- #94 run a job against local changes ------------------------------------

run_server <- function(env = parent.frame()) {
  local_fake_server(
    onedev_replies(`/tod/run-job` = list(id = 7, number = 3)),
    env = env
  )
}

state_of <- function(dir) {
  list(
    head = git(dir, "rev-parse", "HEAD"),
    branch = git(dir, "symbolic-ref", "--short", "HEAD"),
    index = git(dir, "ls-files", "--stage"),
    status = git(dir, "status", "--porcelain"),
    stashes = git(dir, "stash", "list"),
    files = tools::md5sum(list.files(dir, recursive = TRUE, full.names = TRUE))
  )
}

test_that("od_run_job_local pushes a snapshot and leaves the checkout alone", {
  world <- local_git_world()
  server <- run_server()
  commit_file(world$work, "b.txt", "committed")
  write_file(world$work, "a.txt", "two")
  write_file(world$work, "staged.txt", "staged")
  git(world$work, "add", "staged.txt")
  write_file(world$work, "untracked.txt", "untracked")
  write_file(world$work, ".onedev-buildspec.yml", "version: 1")
  before <- state_of(world$work)
  spy <- local_git_spy(world)

  expect_message(
    build <- od_run_job_local(
      "CI", world$work, params = list(env = "test"), conn = world$conn
    ),
    "Sending local changes"
  )
  expect_equal(build$number, 3)
  expect_equal(state_of(world$work), before)

  call <- server$calls[[length(server$calls)]]
  expect_equal(call$method, "POST")
  expect_equal(call$endpoint, "/tod/run-job")
  expect_equal(call$query, list(currentProject = "group/proj"))
  expect_equal(call$body$jobName, "CI")
  expect_equal(call$body$refName, "refs/onedev/tod")
  expect_equal(
    as.character(jsonlite::toJSON(call$body$params, auto_unbox = TRUE)),
    '{"env":["test"]}'
  )

  commit <- call$body$commitHash
  expect_equal(git(world$bare, "rev-parse", "refs/onedev/tod"), commit)
  expect_setequal(
    git(world$bare, "ls-tree", "--name-only", commit),
    c(".onedev-buildspec.yml", "a.txt", "b.txt", "staged.txt")
  )
  expect_equal(git(world$bare, "show", paste0(commit, ":a.txt")), "two")

  expect_false(any(grepl(token, spy$argv(), fixed = TRUE)))
  expect_true(any(grepl("^push\\|.*Bearer", spy$env())))
})

test_that("a clean checkout is run at HEAD", {
  world <- local_git_world()
  server <- run_server()
  head <- commit_file(world$work, ".onedev-buildspec.yml", "version: 1")

  suppressMessages(od_run_job_local("CI", world$work, conn = world$conn))
  body <- server$calls[[length(server$calls)]]$body
  expect_equal(body$commitHash, head)
  expect_equal(as.character(jsonlite::toJSON(body$params)), "{}")
})

test_that("od_run_job_local needs a build spec and hides the token on failure", {
  world <- local_git_world()
  server <- run_server()
  expect_error(od_run_job_local("CI", world$work, conn = world$conn), "Build spec")

  write_file(world$work, ".onedev-buildspec.yml", "version: 1")
  local_git_spy(world, leak = TRUE)
  error <- expect_error(
    suppressMessages(od_run_job_local("CI", world$work, conn = world$conn)),
    "Failed to push"
  )
  expect_false(grepl(token, conditionMessage(error), fixed = TRUE))
  expect_false("/tod/run-job" %in% endpoints(server))
})

test_that("submodule changes are snapshot, pushed and recorded", {
  world <- local_git_world()
  server <- run_server()
  lib <- world$new_project("group/lib")
  git(world$work, "submodule", "add", "-q", lib, "lib")
  write_file(world$work, ".onedev-buildspec.yml", "version: 1")
  git(world$work, "add", ".")
  git(world$work, "commit", "-q", "-m", "add submodule")
  sub_dir <- file.path(world$work, "lib")
  git(sub_dir, "remote", "set-url", "origin", paste0(ssh_root, "/group/lib.git"))
  write_file(sub_dir, "a.txt", "changed in submodule")
  before <- state_of(world$work)

  # Started inside the submodule without `dir`: the superproject is built
  withr::with_dir(sub_dir, {
    suppressMessages(od_run_job_local("CI", conn = world$conn))
  })
  expect_equal(state_of(world$work), before)

  commit <- server$calls[[length(server$calls)]]$body$commitHash
  child <- git(lib, "rev-parse", "refs/onedev/tod")
  expect_equal(git(world$bare, "rev-parse", paste0(commit, ":lib")), child)
  expect_equal(git(lib, "show", paste0(child, ":a.txt")), "changed in submodule")
  expect_equal(git(world$bare, "log", "-1", "--format=%s", commit), "Submitted via onedevr")
})
