# Standalone public test producer. No calls to a release service.
root <- tempfile()
dir.create(root)
setwd(root)
dir.create("tinyindex/R", recursive = TRUE)
dir.create("tinyindex/src")
writeLines(c(
  "Package: tinyindex", "Version: 1.0-0", "Title: Disposable Test",
  "Description: Exercise a test binary catalogue.", "Author: Test",
  "Maintainer: Test <test@example.org>", "License: CC0", "NeedsCompilation: yes"
), "tinyindex/DESCRIPTION")
writeLines(c("useDynLib(tinyindex)", "export(double_it)"), "tinyindex/NAMESPACE")
writeLines('double_it <- function(x) .Call("twice", as.double(x), PACKAGE = "tinyindex")',
           "tinyindex/R/test.R")
writeLines(c("#include <Rinternals.h>", "SEXP twice(SEXP x) {return ScalarReal(2 * REAL(x)[0]);}"),
           "tinyindex/src/twice.c")
source <- "tinyindex_1.0-0.tar.gz"
utils::tar(source, "tinyindex", compression = "gzip", tar = "internal")
hash <- unname(tools::sha256sum(source))
dir.create("build")
stopifnot(system2("R", c("CMD", "INSTALL", "--library=build", source)) == 0)
.libPaths(c("build", .libPaths()))
stopifnot(tinyindex::double_it(3) == 6)
setwd("build")
cat("X-Binary-Source: CRAN\nX-Binary-Revision: 1.0-0\nX-Binary-Source-SHA256: ", hash,
    "\n", file = "tinyindex/DESCRIPTION", append = TRUE, sep = "")
distro <- sub("VERSION_CODENAME=", "", grep("^VERSION_CODENAME=", readLines("/etc/os-release"), value = TRUE))
version <- as.character(getRversion())
name <- sprintf("tinyindex_1.0-0-linux-%s-x86_64-R%s-plain.tar.gz", distro, version)
asset <- file.path("/review", name)
utils::tar(asset, "tinyindex", compression = "gzip", tar = "internal")
record <- list(
  package = "tinyindex", version = "1.0-0", source = "CRAN", revision = "1.0-0",
  source_url = paste0("https://example.org/src/contrib/", source), source_sha256 = hash,
  os = "linux", distro = distro, arch = "x86_64", r_patch = version, bioc = NULL,
  authors = "Test", license = "CC0", patch_authors = list(), reviewer = "fixture",
  builder = "fixture", checked = list(), redistribution_approved = TRUE,
  redistribution_terms = "CC0", justification = "Disposable offline test only",
  fixture = TRUE, utc = format(Sys.time(), tz = "UTC", usetz = TRUE),
  os_release = Sys.info()[["release"]], outcome = "tested",
  sha256 = unname(tools::sha256sum(asset)), bytes = file.size(asset),
  path = paste0("src/contrib/", source),
  url = paste0("https://github.com/example/fixture/releases/download/tinyindex-1.0-0/", name),
  status = "published"
)
jsonlite::write_json(list(schema = 1L, assets = list(record)), "/review/releases.json",
                     auto_unbox = TRUE, null = "null", pretty = TRUE)
