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
