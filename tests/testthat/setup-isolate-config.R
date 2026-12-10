# od_get_config() falls back to the config file of `tod`. Tests must neither
# read the one of the developer nor the developer's tod variables.
local({
  home <- tempfile("onedevr-home-")
  dir.create(home)
  withr::local_envvar(
    c(
      HOME = home, USERPROFILE = home, XDG_CONFIG_HOME = NA,
      ONEDEV_SERVER_URL = NA, ONEDEV_ACCESS_TOKEN = NA
    ),
    .local_envir = testthat::teardown_env()
  )
})
