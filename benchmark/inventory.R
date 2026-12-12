root <- getwd()
lock <- renv::lockfile_read("renv.lock")
lib <- renv::paths$library(project = root)
cat("library", lib, "\n")
versions <- vapply(lock$Packages, function(x) {
  path <- file.path(lib, x$Package, "DESCRIPTION")
  if (!file.exists(path)) return(NA_character_)
  read.dcf(path, "Version")[1L, 1L]
}, "")
target <- vapply(lock$Packages, function(x) x$Version, "")
cat("Locked", length(target), "present", sum(!is.na(versions)),
    "different", sum(target != versions, na.rm = TRUE), "missing", sum(is.na(versions)), "\n")
cat("Missing", names(versions)[is.na(versions)], "\n")
cat("Different", names(versions)[which(versions != target)], "\n")
