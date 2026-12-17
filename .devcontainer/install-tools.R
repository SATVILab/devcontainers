# Bootstrap the image engine and optional prewarming in a temporary library.
# Keep the provisioning library separate from project and image-tool pins.
options(repos = c(CRAN = "https://cloud.r-project.org"), timeout = 300)
for (p in c("cli", "jsonlite", "renv")) {
  if (!requireNamespace(p, quietly = TRUE) || (p == "renv" && packageVersion(p) < "1.3.1")) {
    install.packages(p, lib = Sys.getenv("R_LIBS_USER"))
  }
}
url <- "https://codeload.github.com/MiguelRodo/renvvv/tar.gz/8a335af199525d2a2720c43bdd2e261b31cd6bd0"
archive <- tempfile(fileext = ".tar.gz")
download.file(url, archive, mode = "wb")
stopifnot(unname(tools::sha256sum(archive)) == "f15c984279932a956090fccaa574f5b67fc10fd2d8e2c9d7095707a1104daa4f")
install.packages(archive, repos = NULL, type = "source", lib = Sys.getenv("R_LIBS_USER"))
stopifnot(packageVersion("renvvv") == "0.16.0",
          "renvvv_prewarm_github_release_binaries" %in% getNamespaceExports("renvvv"))
