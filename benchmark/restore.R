# One fresh process and library per measurement. Only the installed-package
# cache is shared between cold and warm runs.
args <- commandArgs(TRUE)
stopifnot(length(args) >= 4L)
lock <- normalizePath(args[1], mustWork = TRUE)
cache <- normalizePath(args[2], mustWork = TRUE)
policy <- match.arg(args[3], c("exact", "exact_or_newer"))
phase <- match.arg(args[4], c("cold", "warm", "retry"))
root <- tempfile("restore-")
dir.create(root)
library <- file.path(root, "library")
dir.create(library)
if (phase == "cold") stopifnot(!length(list.files(cache, all.files = TRUE, no.. = TRUE)))
Sys.setenv(RENV_PATHS_ROOT = file.path(root, "renv"), RENV_PATHS_CACHE = cache,
           RENV_CONFIG_AUTOLOADER_ENABLED = "FALSE", RENV_CONFIG_CONSENT = "TRUE")
if (phase == "warm") {
  Sys.setenv(http_proxy = "http://127.0.0.1:1", https_proxy = "http://127.0.0.1:1",
             HTTP_PROXY = "http://127.0.0.1:1", HTTPS_PROXY = "http://127.0.0.1:1",
             NO_PROXY = "", no_proxy = "")
}
cat(R.version.string, "renv", as.character(packageVersion("renv")), "renvvv",
    as.character(packageVersion("renvvv")), "policy", policy, "phase", phase, "\n")
before <- tools::md5sum(lock)
stopifnot(file.copy(lock, file.path(root, "renv.lock")))
script <- normalizePath("benchmark/archive.R")
setwd(root)
locked <- renv::lockfile_read(lock)
records <- locked$Packages
pkgs <- if (length(args) > 4L) args[-(1:4)] else setdiff(names(records), "renv")
if (identical(pkgs, "COMPASS") || length(args) == 4L) {
  # These historical CRAN snapshots retain builds absent from latest.
  # Expose only exact package/version pairs on the matching system. Git and
  # Bioconductor pins stay bound to their original providers.
  if (phase != "warm") options(renvvv.providers = function() {
    repos <- unlist(locked$R$Repositories)
    bioc <- locked$Bioconductor$Version
    date <- switch(bioc, "3.16" = c("jammy/2024-12-03", "jammy/2023-01-01"), "3.20" = "noble/2025-08-15")
    url <- paste0("https://packagemanager.posit.co/cran/__linux__/", date)
    found <- renvvv::renvvv_providers(c(repos, setNames(url, paste0("snapshot", seq_along(url)))), bioc, profile = "none")
    for (i in which(found$providers$url %in% url & found$providers$selected)) {
      name <- found$providers$name[i]
      db <- found$indexes[[name]]
      keep <- vapply(pkgs, function(p) {
        r <- records[[p]]
        isTRUE(r$Source == "Repository" && r$Repository %in% c("RSPM", "PPM", "CRAN") &&
                 p %in% rownames(db) && db[p, "Version"] == r$Version)
      }, FALSE)
      found$indexes[[name]] <- db[pkgs[keep], , drop = FALSE]
      found$providers$origin[i] <- repos[["CRAN"]]
      cat("Exact CRAN snapshot candidates", pkgs[keep], "\n")
    }
    found
  })
}
if (identical(pkgs, "COMPASS")) {
  # Full lockfile records store dependencies as vectors, including R constraints.
  repeat {
    hard <- unlist(lapply(records[pkgs], function(x)
      x[c("Depends", "Imports", "LinkingTo", "Requirements")]), use.names = FALSE)
    deps <- sub("[ (].*$", "", trimws(unlist(strsplit(hard, ",", fixed = TRUE))))
    missing <- setdiff(deps, c(pkgs, "R", rownames(installed.packages(priority = "base"))))
    if (!length(missing)) break
    stopifnot(all(missing %in% names(records)))
    pkgs <- c(pkgs, missing)
  }
}
stopifnot(all(pkgs %in% names(records)))
if (length(args) == 4L) {
  # Like the Feature, bootstrap the project pin separately from the worker.
  version <- records$renv$Version
  path <- file.path(dirname(cache), sprintf("renv_%s.tar.gz", version))
  if (phase == "cold") download.file(
    paste0("https://cloud.r-project.org/src/contrib/Archive/renv/", basename(path)),
    path, mode = "wb")
  utils::install.packages(path, repos = NULL, lib = library, type = "source")
  stopifnot(as.character(packageVersion("renv", lib.loc = library)) == version)
}
if (Sys.getenv("VERIFY_ARCHIVE") == "1") {
  source(script)
  quit(status = 0L)
}
elapsed <- system.time({
  result <- tryCatch(renvvv::renvvv_restore(
    backend = "native", binary_policy = policy, details = TRUE,
    skip = setdiff(names(records), pkgs),
    args_restore = list(project = root, library = library)
  ), finally = stopifnot(all(tools::md5sum(c(lock, "renv.lock")) == unname(before))))
})[["elapsed"]]
rows <- Filter(function(x) x$package %in% pkgs, result$packages)
stopifnot(length(rows) == length(pkgs))
report <- do.call(rbind, lapply(rows, function(x) {
  path <- file.path(library, x$package)
  loaded <- identical(x$usability$loadability, "loadable")
  if (loaded) {
    stopifnot(file.exists(file.path(path, "DESCRIPTION")),
              read.dcf(file.path(path, "DESCRIPTION"), "Version")[1, 1] == x$actual_version)
    if (nzchar(Sys.readlink(path))) stopifnot(
      startsWith(normalizePath(path), paste0(cache, "/")) ||
        (x$acquisition == "installed" && normalizePath(path) == file.path(.Library, x$package)))
  }
  native <- length(list.files(file.path(path, "libs"),
                              pattern = "[.](so|dll|dylib)$", recursive = TRUE)) > 0L
  data.frame(compiled = x$acquisition == "source" && native,
             package = x$package, requested = records[[x$package]]$Version,
             actual = x$actual_version, method = x$acquisition, loaded = loaded,
             outcome = x$outcome, origin = x$origin)
}))
# Keep complete rows together even when the Actions log wraps wide tables.
write.csv(report, row.names = FALSE)
if (nzchar(Sys.getenv("GITHUB_STEP_SUMMARY"))) {
  cat(sprintf("\n#### %s · %s · %s (%.2f s)\n\n", basename(lock), phase, policy, elapsed),
      sprintf("%d of %d namespaces loaded. %d version differences.\n\n",
              sum(report$loaded), nrow(report), sum(report$loaded & report$requested != report$actual)),
      paste(capture.output(print(table(report$method, useNA = "ifany"))), collapse = "\n"),
      "\n", file = Sys.getenv("GITHUB_STEP_SUMMARY"), append = TRUE, sep = "")
}
with(report, cat(sprintf(
  "%s,%s,%s,%.2f,%d,%d,%d,%d,%d,%d,%d\n", basename(lock), phase, policy,
  elapsed, sum(method == "cache"), sum(method == "binary"), sum(method == "source"),
  sum(compiled),
  sum(loaded & requested != actual), sum(!loaded), length(records) - nrow(report))))
stopifnot(all(report$loaded))
if (policy == "exact") stopifnot(all(report$actual == report$requested))
if ("flowCore" %in% pkgs) {
  .libPaths(library)
  frame <- flowCore::flowFrame(matrix(as.numeric(1:6), ncol = 2,
                                      dimnames = list(NULL, c("A", "B"))))
  stopifnot(nrow(flowCore::exprs(frame)) == 3L)
}
if ("COMPASS" %in% pkgs) {
  .libPaths(library)
  stopifnot(normalizePath(find.package("COMPASS")) == normalizePath(file.path(library, "COMPASS")))
  data("COMPASS", package = "COMPASS", envir = environment())
  scores <- COMPASS::FunctionalityScore(CR)
  stopifnot(length(scores) > 1L, all(is.finite(scores)), all(scores >= 0 & scores <= 1))
  cat("COMPASS scores", length(scores), "range", range(scores), "\n")
}
if (phase == "warm") stopifnot(all(report$method %in% c("cache", "installed")))
