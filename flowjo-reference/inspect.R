# No activation, installation or restore. Prefer an existing exact version
# for this project's profile when several cached builds share the same name.
pins <- read.delim("/fixture/requested.tsv", header = FALSE, colClasses = "character")
requested <- setNames(pins$V2, pins$V1)
stopifnot(!anyDuplicated(names(requested)), requested[["CytoML"]] == "2.10.0")
cat(R.version.string, R.version$platform, "Bioconductor", Sys.getenv("BIOCONDUCTOR_VERSION"), "\n")
print(.libPaths())
metadata <- system("find / -xdev -type f -path '*/Meta/package.rds' -print", intern = TRUE)
stopifnot(is.null(attr(metadata, "status")), length(metadata) > 0L)
dirs <- dirname(dirname(metadata))
dirs <- dirs[basename(dirs) %in% names(requested)]
versions <- vapply(dirs, function(path) read.dcf(file.path(path, "DESCRIPTION"), "Version")[1, 1], "")
cache <- data.frame(package = basename(dirs), version = unname(versions),
                    requested = unname(requested[basename(dirs)]), location = dirs)
cache$exact <- cache$version == cache$requested
cache <- cache[order(cache$package, !cache$exact, cache$location), ]
cache$chosen <- !duplicated(cache$package)
write.csv(cache, "/out/inventory.csv", row.names = FALSE)
print(cache[cache$package %in% c("CytoML", "flowWorkspace", "flowCore", "cytolib", "ggcyto"), ],
      row.names = FALSE)
lib <- tempfile()
stopifnot(dir.create(lib))
selected <- cache[cache$chosen, ]
cat(length(requested), "locked names,", nrow(cache), "installed directories,",
    nrow(selected), "distinct matching names,", sum(selected$exact), "matching versions.\n")
stopifnot(all(file.symlink(selected$location, file.path(lib, selected$package))))
.libPaths(c(lib, .libPaths()))
if (!length(find.package("CytoML", quiet = TRUE))) {
  cat("No installed CytoML in the image or its cache. No reference counts available.\n")
  writeLines("CytoML absent", "/out/status.txt")
  quit(status = 0)
}
loadNamespace("CytoML")
source("/fixture/gates.R")
stopifnot(length(paths) == 24L)
gates <- setNames(lapply(paths[-1], function(p) flowWorkspace::gh_pop_get_gate(gh, p)), paths[-1])
dput(gates, file = "/out/gate-geometry.R")
writeLines(capture.output(sessionInfo()), "/out/session.txt")
writeLines("Public control validated", "/out/status.txt")
