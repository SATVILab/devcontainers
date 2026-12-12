# Run in a disposable, empty directory on the 3.24 amd64 candidate.
options(timeout = 300, Ncpus = 2L)
stopifnot(as.character(BiocManager::version()) == "3.24")
before <- BiocManager::repositories()
print(before)
if (!requireNamespace("renv", quietly = TRUE)) {
  install.packages("renv", repos = "https://cloud.r-project.org")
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
universe <- "https://bioc-release.r-universe.dev/bin/linux/resolute-x86_64/4.6"
bins <- available.packages(repos = universe, fields = "Built")
common <- intersect(rownames(soft), intersect(rownames(index), rownames(bins)))
same <- common[startsWith(index[common, "Repository"], repos[["BioCsoft"]]) &
               bins[common, "Version"] == soft[common, "Version"] &
               !is.na(bins[common, "Built"])]
cols <- intersect(colnames(bins), colnames(index))
index[same, cols] <- bins[same, cols, drop = FALSE]
utils::install.packages("flowCore", repos = repos, available = index)
library(flowCore)
frame <- flowFrame(matrix(as.numeric(1:6), ncol = 2L, dimnames = list(NULL, c("A", "B"))))
stopifnot(nrow(exprs(frame)) == 3L, packageVersion("flowCore") == soft["flowCore", "Version"])
method <- if (startsWith(index["flowCore", "Repository"], repos[["BioCsoft"]])) "source" else "binary"
cat("RESULT,flowCore", as.character(packageVersion("flowCore")), method,
    index["flowCore", "Repository"], "\n")
