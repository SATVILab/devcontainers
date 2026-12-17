# Bootstrap the image engine and optional prewarming in a temporary library.
# Keep the provisioning library separate from project and image-tool pins.
options(repos = c(CRAN = "https://cloud.r-project.org"), timeout = 300)
for (p in c("cli", "jsonlite", "renv")) {
  if (!requireNamespace(p, quietly = TRUE) || (p == "renv" && packageVersion(p) < "1.3.1")) {
    install.packages(p, lib = Sys.getenv("R_LIBS_USER"))
  }
}
url <- "https://github.com/MiguelRodo/renvvv/releases/download/v0.17.0/renvvv_0.17.0.tar.gz"
archive <- tempfile(fileext = ".tar.gz")
download.file(url, archive, mode = "wb")
stopifnot(unname(tools::sha256sum(archive)) == "e8c65556318c8a4c86a2c9e8a24621f618d28e9386752d846eeb9811fe7eccad")
install.packages(archive, repos = NULL, type = "source", lib = Sys.getenv("R_LIBS_USER"))
stopifnot(packageVersion("renvvv") == "0.17.0",
          "renvvv_prewarm_github_release_binaries" %in% getNamespaceExports("renvvv"))
