# Review of the local git operations: ignored files, a remote re-pointed by a
# failed checkout, and credentials in messages. Reuses the world and server
# helpers of test-sprint-localgit.R without running its tests.

r2_localgit <- function() {
  env <- new.env(parent = environment())
  exprs <- parse(testthat::test_path("test-sprint-localgit.R"))
  for (expr in exprs) {
    if (is.call(expr) && identical(expr[[1]], as.name("<-"))) {
      eval(expr, env)
    }
  }
  env
}
lg <- r2_localgit()

# A server project with the submodule `lib`, cloned into the work tree. The
# branch issue-5-fix moves `lib` to a commit that tracks `secret.env`, while the
# user has an ignored file of that name in the submodule.
ignored_in_submodule <- function(env = parent.frame()) {
  world <- lg$local_git_world(env)
  lib <- world$new_project("group/lib")
  lg$git(world$work, "submodule", "add", "-q", paste0(lg$host, "/group/lib"), "lib")
  lg$git(world$work, "commit", "-q", "-m", "add submodule")
  lg$git(world$work, "push", "-q", world$bare, "main")

  other <- file.path(world$root, "libwork")
  lg$git(world$root, "clone", "-q", lib, other)
  lg$git(other, "checkout", "-q", "-b", "next")
  lib_next <- lg$commit_file(other, "secret.env", "from the server")
  lg$git(other, "push", "-q", "origin", "next")

  sup <- file.path(world$root, "supwork")
  lg$git(world$root, "clone", "-q", world$bare, sup)
  lg$git(sup, "checkout", "-q", "-b", "issue-5-fix")
  lg$git(sup, "update-index", "--cacheinfo", paste0("160000,", lib_next, ",lib"))
  lg$git(sup, "commit", "-q", "-m", "bump lib")
  lg$git(sup, "push", "-q", "origin", "issue-5-fix")

  sub_dir <- file.path(world$work, "lib")
  exclude <- lg$git(sub_dir, "rev-parse", "--git-path", "info/exclude")
  if (!startsWith(exclude, "/")) {
    exclude <- file.path(sub_dir, exclude)
  }
  cat("secret.env\n", file = exclude, append = TRUE)
  lg$write_file(sub_dir, "secret.env", "mine")

  c(world, list(sub_dir = sub_dir, lib_next = lib_next))
}

test_that("a checkout does not overwrite an ignored file in a submodule", {
  world <- ignored_in_submodule()
  lg$issue_server()

  expect_error(
    od_checkout_issue(5, world$work, conn = world$conn),
    "submodules could not be updated"
  )
  expect_equal(readLines(file.path(world$sub_dir, "secret.env")), "mine")
})

test_that("submodule.recurse does not let a checkout overwrite ignored files", {
  world <- ignored_in_submodule()
  lg$issue_server()
  lg$git(world$work, "config", "submodule.recurse", "true")
  # git itself only recurses if the submodule already has the new commit
  lg$git(world$sub_dir, "fetch", "-q", "origin")

  expect_error(od_checkout_issue(5, world$work, conn = world$conn))
  expect_equal(readLines(file.path(world$sub_dir, "secret.env")), "mine")
})

test_that("submodules without a conflict are still updated", {
  world <- ignored_in_submodule()
  lg$issue_server()
  unlink(file.path(world$sub_dir, "secret.env"))

  od_checkout_issue(5, world$work, conn = world$conn)
  expect_equal(lg$git(world$sub_dir, "rev-parse", "HEAD"), world$lib_next)
})

test_that("`submodule.<name>.update = none` is still respected", {
  world <- ignored_in_submodule()
  lg$issue_server()
  before <- lg$git(world$sub_dir, "rev-parse", "HEAD")
  lg$git(world$work, "config", "submodule.lib.update", "none")

  od_checkout_issue(5, world$work, conn = world$conn)
  expect_equal(lg$git(world$sub_dir, "rev-parse", "HEAD"), before)
  expect_equal(readLines(file.path(world$sub_dir, "secret.env")), "mine")
})

test_that("an ignored file in a nested submodule is not overwritten either", {
  world <- lg$local_git_world()
  inner <- world$new_project("group/inner")
  lib <- world$new_project("group/lib")
  clone <- function(from, name) {
    dir <- file.path(world$root, name)
    lg$git(world$root, "clone", "-q", "--recurse-submodules", from, dir)
    dir
  }
  push_all <- function(dir) lg$git(dir, "push", "-q", "origin", "HEAD")
  libwork <- clone(lib, "libwork")
  lg$git(libwork, "submodule", "add", "-q", paste0(lg$host, "/group/inner"), "inner")
  lg$git(libwork, "commit", "-q", "-m", "add inner")
  push_all(libwork)
  lg$git(world$work, "submodule", "add", "-q", paste0(lg$host, "/group/lib"), "lib")
  lg$git(world$work, "submodule", "update", "-q", "--init", "--recursive")
  lg$git(world$work, "commit", "-q", "-m", "add lib")
  lg$git(world$work, "push", "-q", world$bare, "main")

  innerwork <- clone(inner, "innerwork")
  lg$commit_file(innerwork, "secret.env", "from the server")
  push_all(innerwork)
  lg$git(file.path(libwork, "inner"), "pull", "-q", "origin", "main")
  lg$git(libwork, "commit", "-q", "-a", "-m", "bump inner")
  push_all(libwork)
  sup <- clone(world$bare, "supwork")
  lg$git(sup, "checkout", "-q", "-b", "issue-5-fix")
  lg$git(file.path(sup, "lib"), "pull", "-q", "origin", "main")
  lg$git(sup, "commit", "-q", "-a", "-m", "bump lib")
  push_all(sup)

  inner_dir <- file.path(world$work, "lib", "inner")
  exclude <- lg$git(inner_dir, "rev-parse", "--git-path", "info/exclude")
  if (!startsWith(exclude, "/")) {
    exclude <- file.path(inner_dir, exclude)
  }
  cat("secret.env\n", file = exclude, append = TRUE)
  lg$write_file(inner_dir, "secret.env", "mine")
  lg$issue_server()

  expect_error(
    od_checkout_issue(5, world$work, conn = world$conn),
    "submodules could not be updated"
  )
  expect_equal(readLines(file.path(inner_dir, "secret.env")), "mine")
})

test_that("a gitlink without a .gitmodules entry does not fail the checkout", {
  world <- lg$local_git_world()
  head <- lg$git(world$work, "rev-parse", "HEAD")
  lg$git(world$work, "update-index", "--add", "--cacheinfo", paste0("160000,", head, ",stray"))
  lg$git(world$work, "commit", "-q", "-m", "stray gitlink")
  lg$git(world$work, "push", "-q", world$bare, "main")
  dir.create(file.path(world$work, "stray"), showWarnings = FALSE)
  lg$git(world$work, "push", "-q", world$bare, "main:issue-5-fix")
  lg$issue_server()

  done <- od_checkout_issue(5, world$work, conn = world$conn)
  expect_equal(done$branch, "issue-5-fix")
})

test_that("a failed checkout of a fork leaves the remote where it was", {
  world <- lg$local_git_world()
  fork <- world$new_project("group/fork")
  other <- file.path(world$root, "forkwork")
  lg$git(world$root, "clone", "-q", fork, other)
  lg$git(other, "checkout", "-q", "-b", "feature")
  head <- lg$commit_file(other, "f.txt", "feature")
  lg$git(other, "push", "-q", "origin", "feature")
  lg$pr_server("OPEN", "group/fork", head)
  cat("f.txt\n", file = file.path(world$work, ".git/info/exclude"), append = TRUE)
  lg$write_file(world$work, "f.txt", "mine")
  url <- lg$git(world$work, "remote", "get-url", "origin")

  expect_error(od_checkout_pull_request(3, world$work, for_write = TRUE, conn = world$conn))
  expect_equal(readLines(file.path(world$work, "f.txt")), "mine")
  expect_equal(lg$git(world$work, "remote", "get-url", "origin"), url)
})

test_that("a password containing @ is removed from messages completely", {
  expect_equal(
    .od_git_scrub("fatal: 'http://bob:p@ssw0rd@host.test/a/b' not found"),
    "fatal: 'http://***@host.test/a/b' not found"
  )
  expect_equal(.od_git_scrub("http://host.test/a@b"), "http://host.test/a@b")
})

# --- follow-up items --------------------------------------------------------

# A clone of the server with a pull request from the fork group/fork
fork_world <- function(env = parent.frame()) {
  world <- lg$local_git_world(env)
  fork <- world$new_project("group/fork")
  other <- file.path(world$root, "forkwork")
  lg$git(world$root, "clone", "-q", fork, other)
  lg$git(other, "checkout", "-q", "-b", "feature")
  head <- lg$commit_file(other, "f.txt", "feature")
  lg$git(other, "push", "-q", "origin", "feature")
  lg$pr_server("OPEN", "group/fork", head, env = env)
  world
}

repo_state <- function(dir) {
  list(
    config = readLines(file.path(dir, ".git", "config")),
    refs = lg$git(dir, "for-each-ref"),
    head = lg$git(dir, "symbolic-ref", "HEAD"),
    fetched = file.exists(file.path(dir, ".git", "FETCH_HEAD"))
  )
}

test_that("a fork checkout does not re-point a remote of another host", {
  world <- fork_world()
  lg$git(world$work, "remote", "set-url", "origin", "https://github.example.test/group/proj.git")
  before <- repo_state(world$work)

  expect_error(
    od_checkout_pull_request(3, world$work, for_write = TRUE, conn = world$conn),
    "does not point to the configured OneDev server.*Nothing was changed"
  )
  expect_equal(repo_state(world$work), before)
})

test_that("a fork checkout does not re-point a pushurl of another host", {
  world <- fork_world()
  lg$git(world$work, "config", "remote.origin.pushurl", "git@github.example.test:group/proj.git")
  before <- repo_state(world$work)

  expect_error(
    od_checkout_pull_request(3, world$work, for_write = TRUE, conn = world$conn),
    "does not point to the configured OneDev server"
  )
  expect_equal(repo_state(world$work), before)

  server_url <- paste0(lg$ssh_root, "/group/proj")
  lg$git(world$work, "config", "remote.origin.pushurl", server_url)
  lg$git(world$work, "config", "--add", "remote.origin.pushurl", server_url)
  expect_error(
    od_checkout_pull_request(3, world$work, for_write = TRUE, conn = world$conn),
    "several push URLs"
  )
})

test_that("a fork checkout re-points pushurl together with the remote", {
  world <- fork_world()
  lg$git(world$work, "config", "remote.origin.pushurl", paste0(lg$ssh_root, "/group/proj"))

  suppressMessages(
    od_checkout_pull_request(3, world$work, for_write = TRUE, conn = world$conn)
  )
  expect_equal(
    lg$git(world$work, "config", "--get-all", "remote.origin.pushurl"),
    paste0(lg$ssh_root, "/group/fork")
  )
  expect_equal(
    lg$git(world$work, "remote", "get-url", "origin"),
    paste0(lg$ssh_root, "/group/fork.git")
  )
})

test_that("git is told to trust the CA file of the connection", {
  skip_if(!nzchar(Sys.which("git")), "git not available")
  withr::local_envvar(GIT_CONFIG_COUNT = NA, GIT_SSL_CAINFO = NA)
  dir <- withr::local_tempdir()
  writeLines("certificate", file.path(dir, "ca.pem"))
  conn <- list(host = lg$host, token = lg$token, ca_file = "ca.pem")
  repo <- withr::local_tempdir()

  withr::with_dir(dir, env <- .od_git_auth_env(conn))
  lookup <- function(url) {
    .od_git(
      c("config", "--get-urlmatch", "http.sslCAInfo", url), repo,
      env = env, check = FALSE
    )$out
  }
  lg$git(repo, "init", "-q")
  bundle <- lookup(paste0(lg$host, "/group/proj"))
  expect_equal(tail(readLines(bundle), 1), "certificate")
  expect_equal(lookup("https://elsewhere.example.test/x"), "")

  conn$ca_file <- file.path(dir, "missing.pem")
  expect_error(.od_git_auth_env(conn), "CA certificate file not found")
})

test_that("comment content must be a single string", {
  server <- local_fake_server()
  local_mocked_bindings(.od_comment_user_id = function(...) NULL)
  for (add in list(od_add_issue_comment, od_add_pull_request_comment)) {
    for (bad in list(c("a", "b"), NA, NA_character_, NULL, character())) {
      expect_error(add(5, bad, conn = list()), "`content` must be a single string")
    }
  }
  expect_length(server$calls, 0L)

  # As before, empty text is left to the server
  od_add_issue_comment(5, "", conn = list())
  od_add_pull_request_comment(5, "", conn = list())
  expect_equal(lapply(server$calls, function(x) x$body$content), list("", ""))
})

test_that("attachments must be regular files", {
  skip_on_os("windows")
  dir <- withr::local_tempdir()
  fifo <- file.path(dir, "pipe")
  skip_if(system2("mkfifo", shQuote(fifo)) != 0L, "mkfifo not available")
  file <- file.path(dir, "a b'.txt")
  writeLines("x", file)
  link <- file.path(dir, "link")
  file.symlink(file, link)

  expect_error(.od_attachment_files(fifo), "regular file")
  expect_error(.od_attachment_files("/dev/null"), "regular file")
  expect_equal(.od_attachment_files(c(file, link)), c(file, link))
})
