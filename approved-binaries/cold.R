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
  renvvv::renvvv_install_github_release_binary("tinyindex@1.0-0", bad, tempdir())
  NULL
}, error = conditionMessage)
stopifnot(is.character(error), grepl("No approved compatible exact release", error, fixed = TRUE))
message("Correctly rejected mismatched architecture: ", error)
stopifnot(!length(list.files("/renv/cache")))
source("/inputs/prewarm.R")
row <- report$results[[1L]]$packages[[1L]]
print(row[c("package", "acquisition", "actual_version")])
stopifnot(length(report$assets) == 1L, row$package == "tinyindex",
          identical(row$acquisition, "binary"), row$actual_version == "1.0-0")
