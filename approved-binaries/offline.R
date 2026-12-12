# A new process and project with no catalogue, no release asset and no network.
stopifnot(!nzchar(Sys.getenv("RENVVV_RELEASE_CATALOGUE")), !file.exists("/inputs"))
project <- tempfile()
dir.create(project)
setwd(project)
dir.create("library")
stopifnot(file.copy("/test/renv.lock", "renv.lock"))
before <- tools::md5sum("renv.lock")
target <- normalizePath("library")
result <- renvvv::renvvv_restore(
  backend = "native", binary_policy = "exact", details = TRUE,
  args_restore = list(project = project, library = target)
)
row <- result$packages[[1L]]
print(row[c("package", "acquisition", "actual_version", "outcome")])
.libPaths(target, include.site = FALSE)
stopifnot(identical(before, tools::md5sum("renv.lock")),
          identical(row$acquisition, "cache"), identical(row$actual_version, "1.0-0"),
          identical(row$usability$loadability, "loadable"),
          startsWith(normalizePath(find.package("tinyindex")), "/renv/cache/"),
          tinyindex::double_it(3) == 6, "tinyindex" %in% names(getLoadedDLLs()))
cat("Verified locked tinyindex 1.0-0 from", find.package("tinyindex"), "\n")
