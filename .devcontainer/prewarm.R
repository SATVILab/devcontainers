# BuildKit mounts the reviewed inputs read-only. No per-package URLs.
catalogue <- Sys.getenv("RENVVV_RELEASE_CATALOGUE")
stopifnot(nzchar(catalogue), Sys.getenv("RENVVV_PROVIDER_PROFILE") != "none")
locks <- c("/inputs/renv-fixture/renv.lock", Sys.glob("/inputs/locks/*/renv.lock"))
before <- tools::md5sum(locks)
stopifnot(!anyNA(before))
report <- renvvv::renvvv_prewarm_github_release_binaries(
  lockfiles = locks, catalogue = catalogue, cache = "/renv/cache"
)
stopifnot(identical(before, tools::md5sum(locks)))
print(report$assets)
for (result in report$results) {
  for (pkg in result$packages) {
    cat(pkg$package, pkg$actual_version, pkg$acquisition, "\n")
  }
  if (!identical(result$status, "complete")) stop("Incomplete exact cache prewarm.")
}
