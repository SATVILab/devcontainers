# The storage Feature leaves runtime tools and local lockfiles to the image.
stopifnot(getRversion() == "4.6.2")
site <- .Library.site[dir.exists(.Library.site) & file.access(.Library.site, 2L) == 0L][1L]
stopifnot(!is.na(site))
install_tool <- function(package, version, url, checksum, archive = NULL) {
  dest <- tempfile(fileext = ".tar.gz")
  tryCatch(download.file(url, dest, mode = "wb"), error = function(e) {
    if (is.null(archive)) stop(e)
    download.file(archive, dest, mode = "wb")
  })
  stopifnot(unname(tools::sha256sum(dest)) == checksum)
  install.packages(dest, repos = NULL, type = "source", lib = site)
  stopifnot(packageVersion(package, lib.loc = site) == version)
}
install_tool("renv", "1.3.1",
             "https://cloud.r-project.org/src/contrib/renv_1.3.1.tar.gz",
             "e16281908ddf0ed6f8f6f8ad3f2cc4788af6de04c1ab223517aa1cc9acb30731",
             "https://cloud.r-project.org/src/contrib/Archive/renv/renv_1.3.1.tar.gz")
install_tool("renvvv", "0.16.0",
             "https://codeload.github.com/MiguelRodo/renvvv/tar.gz/8a335af199525d2a2720c43bdd2e261b31cd6bd0",
             "f15c984279932a956090fccaa574f5b67fc10fd2d8e2c9d7095707a1104daa4f")

setwd(tempdir())
Sys.setenv(RENV_PATHS_CACHE = "/renv/cache", RENV_PATHS_ROOT = tempdir())
renv::restore(lockfile = "/usr/local/share/restore-smoke/renv.lock",
              library = file.path(tempdir(), "library"), prompt = FALSE)
