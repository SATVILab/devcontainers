# Only used when a build explicitly opts in to a release catalogue.
# Keep the provisioning library separate from project and image-tool pins.
options(repos = c(CRAN = "https://cloud.r-project.org"), timeout = 300)
for (p in c("cli", "jsonlite", "renv")) {
  if (!requireNamespace(p, quietly = TRUE) || (p == "renv" && packageVersion(p) < "1.3.1")) {
    install.packages(p, lib = Sys.getenv("R_LIBS_USER"))
  }
}
url <- "https://codeload.github.com/MiguelRodo/renvvv/tar.gz/1a748b797e9a45a6e734a58c793432e29ac82ae3"
archive <- tempfile(fileext = ".tar.gz")
download.file(url, archive, mode = "wb")
stopifnot(unname(tools::sha256sum(archive)) == "e2e6b189e16c6e625dc7fa25bed64680ea3d0b52f3012998c122bb736f858697")
install.packages(archive, repos = NULL, type = "source", lib = Sys.getenv("R_LIBS_USER"))
stopifnot("renvvv_prewarm_github_release_binaries" %in% getNamespaceExports("renvvv"))
