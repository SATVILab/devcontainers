# A single native transaction in a disposable library, independent of staged
# publication. Include the project renv pin, while the provisioner remains
# loaded from the tooling library. Fail on any missing package or wrong pin.
stopifnot(phase == "cold", policy == "exact", length(args) == 4L,
          identical(locked$R$Version, as.character(getRversion())))
bioc <- locked$Bioconductor$Version
stopifnot(identical(bioc, Sys.getenv("BIOCONDUCTOR_VERSION")))
options(timeout = 300)
install <- function() {
  version <- records$renv$Version
  url <- sprintf("https://cloud.r-project.org/src/contrib/Archive/renv/renv_%s.tar.gz", version)
  utils::install.packages(url, repos = NULL, lib = library, type = "source")
  stopifnot(file.exists(file.path(library, "renv", "DESCRIPTION")))
  dir.create("downloads")
  plan <- renvvv:::.policy_plan(locked, library, "exact", TRUE, character(),
                                 normalizePath("downloads"))
  print(plan$blocked)
  stopifnot(!length(plan$blocked))
  target <- locked
  target$Packages <- plan$records
  urls <- plan$repositories
  urls["BioCsoft"] <- paste0("https://bioconductor.org/packages/", bioc, "/bioc")
  target$R$Repositories <- as.list(urls)
  options(pkgType = "source", renv.config.install.shortcuts = FALSE,
          renv.bioconductor.repos = urls["BioCsoft"])
  print(table(plan$acquisition))
  renv::restore(project = root, library = library, lockfile = target, packages = pkgs,
                repos = urls, prompt = FALSE, strict = TRUE, retry = FALSE, transactional = FALSE)
}
elapsed <- system.time(tryCatch(install(), error = function(e) message(conditionMessage(e)),
  finally = stopifnot(all(tools::md5sum(c(lock, "renv.lock")) == unname(before)))))[["elapsed"]]
# Probe each namespace in a separate session, without the tool library.
writeLines(c(
  'a <- commandArgs(TRUE)',
  '.libPaths(a[1], include.site = FALSE)',
  'ns <- loadNamespace(a[2], lib.loc = a[1])',
  'stopifnot(normalizePath(getNamespaceInfo(ns,"path")) == normalizePath(file.path(a[1],a[2])))'
), "probe.R")
Sys.setenv(R_LIBS_USER = library, R_LIBS_SITE = library, R_LIBS = library,
           http_proxy = "http://127.0.0.1:1", https_proxy = "http://127.0.0.1:1",
           HTTP_PROXY = "http://127.0.0.1:1", HTTPS_PROXY = "http://127.0.0.1:1", NO_PROXY = "")
verify <- function(p) {
  path <- file.path(library, p, "DESCRIPTION")
  if (!file.exists(path)) return("missing")
  d <- read.dcf(path)[1, ]
  r <- records[[p]]
  if (d["Package"] != p || d["Version"] != r$Version) return("version")
  if (r$Source == "GitHub" && !identical(unname(d["RemoteSha"]), r$RemoteSha)) return("git")
  if (p == "BiocVersion" && !isTRUE(startsWith(unname(d["git_last_commit"]), r$git_last_commit)))
    return("marker")
  status <- system2(file.path(R.home("bin"),"Rscript"),
                    c("--vanilla", "probe.R", shQuote(library), p), stdout = FALSE, timeout = 90)
  if (status == 0L) "verified" else "unloadable"
}
verification <- system.time(states <- vapply(names(records), verify, ""))[["elapsed"]]
print(states[states != "verified"])
print(table(states))
cat("Archive", basename(lock), "installation", elapsed, "verification", verification, "\n")
stopifnot(all(states == "verified"))
