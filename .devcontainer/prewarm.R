# BuildKit mounts the reviewed inputs read-only. No per-package URLs.
catalogue <- Sys.getenv("RENVVV_RELEASE_CATALOGUE")
if (!nzchar(catalogue)) catalogue <- NULL
stopifnot(Sys.getenv("RENVVV_PROVIDER_PROFILE") != "none")
locks <- c("/inputs/renv-fixture/renv.lock", Sys.glob("/inputs/locks/*/renv.lock"))
before <- tools::md5sum(locks)
stopifnot(!anyNA(before))
summarize_coverage <- function(result) {
  counts <- c(exact = 0L, deviations = 0L, unresolved = 0L)
  for (pkg in result$packages) {
    kind <- if (identical(pkg$state, "exact")) {
      "exact"
    } else if (startsWith(pkg$state, "substituted@")) {
      "deviations"
    } else {
      "unresolved"
    }
    counts[kind] <- counts[kind] + 1L
    cat(kind, pkg$package, "requested", pkg$requested_version,
        "actual", pkg$actual_version, pkg$acquisition, "\n")
  }
  cat("Cache coverage:", paste(names(counts), counts, collapse = ", "), "\n")
  invisible(counts)
}
report <- renvvv::renvvv_prewarm_github_release_binaries(
  lockfiles = locks, catalogue = catalogue, cache = "/renv/cache"
)
stopifnot(identical(before, tools::md5sum(locks)))
print(report$assets)
stopifnot(length(report$results) == length(locks), length(report$exact) == length(locks))
for (i in seq_along(locks)) {
  cat(basename(dirname(locks[i])), "exact pass", report$exact[[i]]$status,
      "final", report$results[[i]]$status, "\n")
  summarize_coverage(report$results[[i]])
}
