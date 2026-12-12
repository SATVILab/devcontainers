# Bootstrap the image engine and optional prewarming in a temporary library.
# Keep the provisioning library separate from project and image-tool pins.
options(repos = c(CRAN = "https://cloud.r-project.org"), timeout = 300)
for (p in c("cli", "jsonlite", "renv")) {
  if (!requireNamespace(p, quietly = TRUE) || (p == "renv" && packageVersion(p) < "1.3.1")) {
    install.packages(p, lib = Sys.getenv("R_LIBS_USER"))
  }
}
url <- "https://codeload.github.com/MiguelRodo/renvvv/tar.gz/3898ae719b3d669ed3d8ed512eddade40c18a2ae"
archive <- tempfile(fileext = ".tar.gz")
download.file(url, archive, mode = "wb")
stopifnot(unname(tools::sha256sum(archive)) == "44caccf1163cdc34ebbea4c5184914f2777a22ccab4075bb401469d499c0a5cb")
install.packages(archive, repos = NULL, type = "source", lib = Sys.getenv("R_LIBS_USER"))
stopifnot("renvvv_prewarm_github_release_binaries" %in% getNamespaceExports("renvvv"))
