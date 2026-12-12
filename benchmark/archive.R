# A single native transaction in a disposable library, independent of staged
# publication. Include the project renv pin, while the provisioner remains
# loaded from the tooling library. Fail on any missing package or wrong pin.
stopifnot(phase == "cold", policy == "exact", length(args) == 4L,
          identical(locked$R$Version, as.character(getRversion())))
bioc <- locked$Bioconductor$Version
stopifnot(identical(bioc, Sys.getenv("BIOCONDUCTOR_VERSION")))
options(timeout = 300)
install <- function() {
  dir.create("downloads")
  plan <- renvvv:::.policy_plan(locked, library, "exact", TRUE, character(),
                                 normalizePath("downloads"))
  blocked <- plan$blocked
  if (identical(blocked, "pak") && Sys.getenv("ARCHIVE_CRAN_PAK") == "1") {
    stopifnot(identical(records$pak$Version, "0.8.0"),
              identical(records$pak$Repository, "https://r-lib.github.io/p/pak/stable/source/linux-gnu/x86_64"))
    message("Explicit transport exception: building pak 0.8.0 from archived CRAN source, not the retired r-lib binary")
    path <- file.path(root, "pak_0.8.0.tar.gz")
    download.file("https://cran.r-project.org/src/contrib/Archive/pak/pak_0.8.0.tar.gz", path, mode = "wb")
    sha <- strsplit(system2("sha256sum", shQuote(path), stdout = TRUE), " ")[[1]][1]
    stopifnot(sha == "853fddebcdae528c3f6ec1ff7833b3bf368c5693b565891bb0e27de0e18c2867")
    plan$records$pak <- list(Package = "pak", Version = "0.8.0", Source = "Local", Path = path)
    plan$acquisition["pak"] <- "source"
    blocked <- character()
  }
  if (length(blocked)) stop("Unresolved repository for ", paste(blocked, collapse = ", "))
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
  'ns <- loadNamespace(a[2], lib.loc = a[3])',
  'stopifnot(normalizePath(getNamespaceInfo(ns,"path")) == normalizePath(file.path(a[3],a[2])))'
), "probe.R")
Sys.setenv(R_LIBS_USER = library, R_LIBS_SITE = library, R_LIBS = library,
           http_proxy = "http://127.0.0.1:1", https_proxy = "http://127.0.0.1:1",
           HTTP_PROXY = "http://127.0.0.1:1", HTTPS_PROXY = "http://127.0.0.1:1", NO_PROXY = "")
verify <- function(p) {
  r <- records[[p]]
  lib <- library
  if (!dir.exists(file.path(lib, p))) {
    lib <- .Library
    path <- file.path(lib, p, "DESCRIPTION")
    if (!file.exists(path)) return("missing")
    d <- read.dcf(path)[1, ]
    if (!identical(r$Repository, "CRAN") || !identical(r$Source, "Repository") ||
        !identical(unname(d["Priority"]), "recommended") ||
        !identical(unname(d["Repository"]), "CRAN")) return("origin")
  }
  d <- read.dcf(file.path(lib, p, "DESCRIPTION"))[1, ]
  if (d["Package"] != p || d["Version"] != r$Version) return("version")
  if (r$Source == "GitHub" && !identical(unname(d["RemoteSha"]), r$RemoteSha)) return("git")
  if (p == "BiocVersion" && !isTRUE(startsWith(unname(d["git_last_commit"]), r$git_last_commit)))
    return("marker")
  status <- system2(file.path(R.home("bin"),"Rscript"),
                    c("--vanilla", "probe.R", shQuote(library), p, shQuote(lib)), stdout = FALSE, timeout = 90)
  if (status == 0L) "verified" else "unloadable"
}
verification <- system.time(states <- vapply(names(records), verify, ""))[["elapsed"]]
print(states[states != "verified"])
print(table(states))
cat("Archive", basename(lock), "installation", elapsed, "verification", verification, "\n")
stopifnot(all(states == "verified"))
