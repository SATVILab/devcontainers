# Runtime support for pak-enabled operations. The provisioning engine stays
# outside the site and project libraries. Reuse compatible existing tools.
options(repos = c(CRAN = "https://cloud.r-project.org"), timeout = 300)
site <- .Library.site[dir.exists(.Library.site) & file.access(.Library.site, 2L) == 0L][1L]
if (is.na(site)) stop("Missing writable R site library.")
required <- c("callr", "fs", "cli", "jsonlite", "renv")
missing <- required[!vapply(required, requireNamespace, logical(1L), quietly = TRUE)]
if (length(missing)) install.packages(missing, lib = site)
stopifnot(all(vapply(required, requireNamespace, logical(1L), quietly = TRUE)))

# The main image is pinned to Linux x86-64 R 4.6. Use the official binary.
if (!length(find.package("pak", quiet = TRUE)) || packageVersion("pak") != "0.11.2") {
  stopifnot(R.version$platform == "x86_64-pc-linux-gnu", getRversion() == "4.6.2")
  binary <- "pak_0.11.2_R-4-6_x86_64-linux-gnu.tar.gz"
  url <- paste0("https://r-lib.github.io/p/pak/stable/linux-gnu/x86_64/", binary)
  dest <- file.path(tempdir(), binary)
  download.file(url, dest, mode = "wb")
  stopifnot(unname(tools::sha256sum(dest)) ==
              "21db0b9bc1e7592ea57eee7b3c82161f8e9b38c504f6b34b62b921983dfd2d41")
  install.packages(dest, repos = NULL, type = "source", lib = site)
}
stopifnot(packageVersion("pak") == "0.11.2")
# Only the build-time copy of renvvv is temporary. The existing Feature
# remains responsible for its own runtime version.
source("/inputs/install-tools.R")
ref <- "1ca554e79ff7d075de9742ad777ce3f698098f6e"
engine <- renvvv::renvvv_provisioner(Sys.getenv("RENVVV_TOOL_DIR"), ref = ref, backend = "pak")
stopifnot(identical(engine$commit, ref), identical(engine$pak_version, "0.11.2"))
