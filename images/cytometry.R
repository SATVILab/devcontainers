# Run in a disposable, empty directory on each selected amd64 candidate.
options(timeout = 300, Ncpus = 2L)
release <- Sys.getenv("BIOCONDUCTOR_VERSION")
stopifnot(release %in% c("3.18", "3.24"), as.character(BiocManager::version()) == release)
before <- BiocManager::repositories()
print(before)
if (!requireNamespace("renv", quietly = TRUE)) {
  install.packages("renv", repos = before["CRAN"])
}
libraries <- .libPaths()
renv::init(bare = TRUE, restart = FALSE)
renv::hydrate(c("BiocManager", "BiocVersion"), sources = libraries, prompt = FALSE)
after <- BiocManager::repositories()
print(after)
stopifnot(!is.null(renv::project()), identical(before["BioCsoft"], after["BioCsoft"]),
          identical(before["BioCcontainers"], after["BioCcontainers"]))

# The container repository is conditional on live index availability.
# Only take R-universe packages matching this release's source index.
repos <- after[intersect(c("BioCcontainers", "BioCsoft", "CRAN"), names(after))]
soft <- available.packages(repos = repos["BioCsoft"])
stopifnot("flowCore" %in% rownames(soft))
if ("BioCcontainers" %in% names(repos)) {
  stopifnot(nrow(available.packages(repos = repos["BioCcontainers"])) > 0)
}
index <- available.packages(repos = repos, fields = "Built")
targets <- "flowCore"
if (release == "3.24") {
  targets <- c(targets, "ggcyto", "CytoML")
  universe <- "https://bioc-release.r-universe.dev/bin/linux/resolute-x86_64/4.6"
  bins <- available.packages(repos = universe, fields = "Built")
  common <- intersect(rownames(soft), intersect(rownames(index), rownames(bins)))
  same <- common[startsWith(index[common, "Repository"], repos[["BioCsoft"]]) &
                 bins[common, "Version"] == soft[common, "Version"] &
                 !is.na(bins[common, "Built"])]
  cols <- intersect(colnames(bins), colnames(index))
  index[same, cols] <- bins[same, cols, drop = FALSE]
}
stopifnot(all(targets %in% rownames(soft)))
elapsed <- system.time(utils::install.packages(targets, repos = repos, available = index))
print(elapsed)
library(flowCore)
frame <- flowFrame(matrix(as.numeric(1:6), ncol = 2L, dimnames = list(NULL, c("A", "B"))))
stopifnot(nrow(exprs(frame)) == 3L)
for (pkg in targets) {
  loadNamespace(pkg)
  stopifnot(packageVersion(pkg) == soft[pkg, "Version"])
  source <- startsWith(index[pkg, "Repository"], repos[["BioCsoft"]])
  cat("RESULT,", pkg, " ", as.character(packageVersion(pkg)),
      if (source) " source " else " binary ", index[pkg, "Repository"], "\n", sep = "")
}
