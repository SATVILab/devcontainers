# Only used when a build explicitly opts in to a release catalogue.
# Keep the provisioning library separate from project and image-tool pins.
options(repos = c(CRAN = "https://cloud.r-project.org"), timeout = 300)
for (p in c("cli", "jsonlite", "renv")) {
  if (!requireNamespace(p, quietly = TRUE) || (p == "renv" && packageVersion(p) < "1.3.1")) {
    install.packages(p, lib = Sys.getenv("R_LIBS_USER"))
  }
}
url <- "https://codeload.github.com/MiguelRodo/renvvv/tar.gz/5313c225f1ef89a9e5c2e4562d4e974669b6c0a9"
archive <- tempfile(fileext = ".tar.gz")
download.file(url, archive, mode = "wb")
stopifnot(unname(tools::sha256sum(archive)) == "d3d4d5aa2bc9c5fbbf2a9dac523836c6265e9b864eb0ba95a261d78053342951")
install.packages(archive, repos = NULL, type = "source", lib = Sys.getenv("R_LIBS_USER"))
stopifnot("renvvv_prewarm_github_release_binaries" %in% getNamespaceExports("renvvv"))
