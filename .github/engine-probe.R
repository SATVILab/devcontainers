# Offline integration test in a disposable project, using the site's renvvv
# 0.9.0 from the legacy Feature with explicit support for the pinned engine.
ref <- "1ca554e79ff7d075de9742ad777ce3f698098f6e"
store <- Sys.getenv("RENVVV_TOOL_DIR")
stopifnot(length(Sys.glob(file.path(store, "*", "engine-*", "engine.rds"))) == 1L)
engine <- renvvv::renvvv_provisioner(store, ref = ref, backend = "pak", offline = TRUE)
stopifnot(identical(engine$pak_version, "0.11.2"), identical(engine$commit, ref),
          file.access(engine$library, 2L) != 0L)
candidate <- identical(commandArgs(TRUE), "candidate")
if (candidate) {
  stopifnot(startsWith(find.package("renvvv"), "/opt/test-renvvv/"))
} else {
  options(renvvv.pak_renv_ref = ref, renvvv.provision_renv = TRUE)
}
root <- tempfile()
dir.create(root)
setwd(root)
Sys.setenv(RENV_PATHS_ROOT = file.path(root, "state"),
           RENV_PATHS_CACHE = file.path(root, "cache"),
           PKG_CACHE_DIR = file.path(root, "pak"), R_PKG_CACHE_DIR = file.path(root, "pak"))
dir.create("repo/src/contrib", recursive = TRUE)
dir.create("engineProbe/R", recursive = TRUE)
writeLines(c("Package: engineProbe", "Version: 1.0.0", "Title: Test Only",
             "Description: Check the isolated pak backend.", "Author: Test",
             "Maintainer: Test <test@example.org>", "License: CC0"), "engineProbe/DESCRIPTION")
writeLines("export(answer)", "engineProbe/NAMESPACE")
writeLines("answer <- function() 42L", "engineProbe/R/test.R")
utils::tar("repo/src/contrib/engineProbe_1.0.0.tar.gz", "engineProbe", compression = "gzip")
tools::write_PACKAGES("repo/src/contrib")
lock <- list(R = list(Version = as.character(getRversion()),
                      Repositories = list(CRAN = paste0("file://", root, "/repo"))),
             Packages = list(engineProbe = list(Package = "engineProbe", Version = "1.0.0",
                                                 Source = "Repository", Repository = "CRAN")))
renv::lockfile_write(lock, "renv.lock")
before <- tools::md5sum("renv.lock")
lib <- file.path(root, "library")
dir.create(lib)
args <- list(details = TRUE, prefer_binaries = FALSE,
             args_restore = list(project = root, library = lib))
if (!candidate) args$backend <- "auto"
result <- do.call(renvvv::renvvv_restore, args)
print(result[c("status", "selected_backend", "effective_backends")])
stopifnot(identical(result$status, "complete"), identical(result$provisioner$commit, ref),
          identical(result$selected_backend, "pak"), "pak" %in% result$effective_backends,
          identical(before, tools::md5sum("renv.lock")), !dir.exists(file.path(lib, "renv")),
          startsWith(normalizePath(file.path(lib, "engineProbe")), paste0(root, "/cache/")),
          !dir.exists(file.path(lib, "pak")), loadNamespace("engineProbe", lib.loc = lib)$answer() == 42L)
