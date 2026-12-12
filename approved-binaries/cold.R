# The fixture substitutes only the Release asset transport. The consumer
# still validates the catalogue, bytes, provenance, ABI and namespace.
asset <- jsonlite::read_json("/inputs/releases.json")$assets[[1L]]
stopifnot(startsWith(asset$url, "https://github.com/example/fixture/releases/download/"))
assignInNamespace(".release_download", function(url, dest) {
  stopifnot(identical(url, asset$url))
  file.copy(file.path("/inputs", basename(url)), dest)
}, ns = "renvvv")
wrong <- asset
wrong$arch <- "aarch64"
wrong$url <- sub("x86_64", wrong$arch, wrong$url)
bad <- tempfile(fileext = ".json")
jsonlite::write_json(list(schema = 1L, assets = list(wrong)), bad, auto_unbox = TRUE, null = "null")
error <- tryCatch({
  renvvv::renvvv_install_github_release_binary("tinyindex@1.0-0", catalogue = bad, library = tempdir())
  NULL
}, error = conditionMessage)
stopifnot(is.character(error), grepl("incompatible arch", error, fixed = TRUE))
message("Correctly rejected mismatched architecture: ", error)
stopifnot(!length(list.files("/renv/cache")))
source("/inputs/prewarm.R")
row <- report$results[[1L]]$packages[[1L]]
print(row[c("package", "acquisition", "actual_version")])
stopifnot(length(report$assets) == 1L, row$package == "tinyindex",
          identical(row$acquisition, "binary"), row$actual_version == "1.0-0")
stopifnot(identical(report$results[[1L]]$status, "complete"))
# Partial prewarming is useful. Check how each outcome is reported separately.
sample <- report$results[[1L]]
sample$status <- "partial"
alternative <- missing <- sample$packages[[1L]]
alternative$actual_version <- "1.0-1"
alternative$state <- "substituted@1.0-1"
missing$state <- missing$acquisition <- "missing"
missing$actual_version <- NA_character_
sample$packages <- c(sample$packages, list(alternative, missing))
log <- capture.output(counts <- summarize_coverage(sample))
stopifnot(identical(counts, c(exact = 1L, deviations = 1L, unresolved = 1L)),
          any(grepl("requested 1.0-0 actual 1.0-1", log, fixed = TRUE)),
          any(grepl("unresolved tinyindex", log, fixed = TRUE)))
cat("Verified synthetic partial coverage reporting.\n")
