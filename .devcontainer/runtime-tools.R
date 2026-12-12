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
root <- Sys.getenv("RENVVV_TOOL_DIR")
stopifnot(nzchar(root))
# This upstream revision and its pak cache fix were checked when pinned.
# Use its exact archive instead of resolving mutable main through the
# rate-limited GitHub compare API in every build.
url <- paste0("https://codeload.github.com/rstudio/renv/tar.gz/", ref)
bundle <- tempfile(fileext = ".tar.gz")
download.file(url, bundle, mode = "wb")
stopifnot(unname(tools::sha256sum(bundle)) ==
            "f09bb38279a3e4c5a45233c378235442654975ecc9abbc622960d097fd2ca8f1")
platform <- paste(R.version$platform, R.version$major, sub("[.].*", "", R.version$minor), sep = "-")
store <- file.path(root, platform)
dir.create(store, recursive = TRUE, showWarnings = FALSE)
stage <- tempfile(tmpdir = store)
stopifnot(dir.create(stage))
install.packages(bundle, lib = stage, repos = NULL, type = "source")
# The pinned build tool owns the generation format. Probe it in a fresh
# process, then verify the completed store through the public offline API.
stamp <- list(version = "1.3.1.9000", ref = ref, commit = ref, source = url,
              pak_cache = TRUE, pak_checked = TRUE)
stopifnot(renvvv:::.provision_r(renvvv:::.provision_probe,
                               list(c(stamp, list(library = stage)))))
renvvv:::.provision_publish(stage, store, stamp)
engine <- renvvv::renvvv_provisioner(root, ref = ref, backend = "pak", offline = TRUE)
stopifnot(identical(engine$commit, ref), identical(engine$pak_version, "0.11.2"))
