# Build one exact hard-dependency closure in a new library, never a new lock.
options(timeout = 300)
lock <- renv::lockfile_read("renv.lock")
bioc <- Sys.getenv("BIOCONDUCTOR_VERSION")
stopifnot(identical(lock$R$Version, as.character(getRversion())),
          identical(lock$Bioconductor$Version, bioc),
          identical(as.character(BiocManager::version()), bioc))
records <- lock$Packages
pkgs <- "CytoML"
repeat {
  deps <- unlist(lapply(records[pkgs], function(x)
    x[c("Depends", "Imports", "LinkingTo", "Requirements")]), use.names = FALSE)
  deps <- sub("[ (].*$", "", trimws(deps))
  more <- setdiff(deps, c(pkgs, "R", rownames(installed.packages(priority = "base"))))
  if (!length(more)) break
  stopifnot(all(more %in% names(records)))
  pkgs <- c(pkgs, more)
}
stopifnot(all(c("flowCore", "flowWorkspace", "ncdfFlow", "cytolib", "ggcyto") %in% pkgs))
lib <- "/tmp/restore/library"
stopifnot(dir.create(lib))
# Earlier CRAN snapshots can retain a binary no longer in the current index.
# Offer only exact CRAN records to the resolver, never Git or Bioconductor pins.
options(renvvv.providers = function() {
  repos <- unlist(lock$R$Repositories)
  snapshot <- switch(bioc, "3.16" = "jammy/2024-12-03", "3.20" = "noble/2025-08-15")
  url <- paste0("https://packagemanager.posit.co/cran/__linux__/", snapshot)
  providers <- renvvv::renvvv_providers(c(repos, snapshot = url), bioc, profile = "none")
  i <- which(providers$providers$url == url & providers$providers$selected)
  if (length(i)) {
    name <- providers$providers$name[i]
    db <- providers$indexes[[name]]
    exact <- Filter(function(p) {
      r <- records[[p]]
      isTRUE(r$Source == "Repository" && r$Repository %in% c("RSPM", "PPM", "CRAN") &&
               p %in% rownames(db) && r$Version == db[p, "Version"])
    }, pkgs)
    providers$indexes[[name]] <- db[exact, , drop = FALSE]
    providers$providers$origin[i] <- repos[["CRAN"]]
    cat("Exact CRAN snapshot candidates:", paste(exact, collapse = " "), "\n")
  }
  print(providers$providers)
  providers
})
cat("Exact restore of", length(pkgs), "records from", length(records), "\n")
elapsed <- system.time(result <- renvvv::renvvv_restore(
  binary_policy = "exact", backend = "native", details = TRUE,
  skip = setdiff(names(records), pkgs),
  args_restore = list(project = getwd(), library = lib)
))
print(elapsed)
rows <- Filter(function(x) x$package %in% pkgs, result$packages)
report <- do.call(rbind, lapply(rows, function(x) {
  r <- records[[x$package]]
  data.frame(package = x$package, requested = r$Version, actual = x$actual_version,
             acquisition = x$acquisition, outcome = x$outcome, origin = x$origin,
             compiled = x$acquisition == "source" && identical(r$NeedsCompilation, "yes"),
             loaded = identical(x$usability$loadability, "loadable"))
}))
print(report, row.names = FALSE)
write.csv(report, "/out/packages.csv", row.names = FALSE)
stopifnot(setequal(report$package, pkgs), all(report$loaded),
          all(report$requested == report$actual))
for (p in pkgs) {
  desc <- read.dcf(file.path(lib, p, "DESCRIPTION"))[1, ]
  stopifnot(desc["Version"] == records[[p]]$Version)
  if (records[[p]]$Source == "GitHub") {
    stopifnot(desc["RemoteSha"] == records[[p]]$RemoteSha)
  }
}
