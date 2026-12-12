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
# Use the archive planner from the exact pinned tooling release, then make one
# native renv transaction. On failure discard this container, never retry the
# verified binaries as source merely because another package failed.
dir.create("downloads")
elapsed <- system.time({
  plan <- renvvv:::.policy_plan(lock, lib, "exact", TRUE, setdiff(names(records), pkgs),
                                 normalizePath("downloads"))
  target <- lock
  target$Packages <- plan$records[pkgs]
  stopifnot(!length(intersect(pkgs, plan$blocked)))
  urls <- plan$repositories
  urls["BioCsoft"] <- paste0("https://bioconductor.org/packages/", bioc, "/bioc")
  target$R$Repositories <- as.list(urls)
  options(pkgType = "source", renv.config.install.shortcuts = FALSE,
          renv.bioconductor.repos = urls["BioCsoft"])
  print(table(plan$acquisition[pkgs]))
  cat("Source candidates:", pkgs[plan$acquisition[pkgs] == "source"], "\n")
  renv::restore(project = getwd(), library = lib, lockfile = target,
                packages = pkgs, repos = urls, prompt = FALSE,
                strict = TRUE, retry = FALSE, transactional = FALSE)
})
print(elapsed)
report <- do.call(rbind, lapply(pkgs, function(p) {
  r <- records[[p]]
  desc <- read.dcf(file.path(lib, p, "DESCRIPTION"))[1, ]
  stopifnot(desc["Package"] == p, desc["Version"] == r$Version)
  if (r$Source == "GitHub") stopifnot(desc["RemoteSha"] == r$RemoteSha)
  origin <- if (r$Source == "GitHub") r$RemoteSha else plan$repo_of[[p]]
  data.frame(package = p, requested = r$Version, actual = unname(desc["Version"]),
             planned = plan$acquisition[[p]], origin = origin,
             repository = unname(desc["Repository"]), remote = unname(desc["RemoteRepos"]),
             built = unname(desc["Built"]),
             native_library = length(list.files(file.path(lib, p, "libs"), pattern = "[.]so$")) > 0L)
}))
print(report, row.names = FALSE)
write.csv(report, "/out/packages.csv", row.names = FALSE)
