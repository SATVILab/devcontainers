# The source lockfile is pinned by SHA-256 before this offline audit starts.
lock <- jsonlite::fromJSON("renv.lock", simplifyVector = FALSE)
stopifnot(lock$R$Version == as.character(getRversion()),
          lock$Bioconductor$Version == Sys.getenv("BIOCONDUCTOR_VERSION"))
packages <- read.csv("packages.csv", colClasses = "character")
metadata <- do.call(rbind, lapply(packages$package, function(pkg) {
  lib <- find.package(pkg)
  d <- read.dcf(file.path(lib, "DESCRIPTION"))[1, ]
  pin <- lock$Packages[[pkg]]
  stopifnot(!is.null(pin), lib == file.path("/opt/cytometry/library", pkg),
            d["Package"] == pkg, d["Version"] == pin$Version)
  if (pin$Source == "GitHub") {
    stopifnot(d["RemoteSha"] == pin$RemoteSha, d["RemoteRepo"] == pin$RemoteRepo,
              d["RemoteUsername"] == pin$RemoteUsername)
  }
  data.frame(pkg, version = unname(d["Version"]), source = pin$Source,
             repository = unname(d["Repository"]), remote = unname(d["RemoteRepos"]),
             sha = unname(d["RemoteSha"]), built = unname(d["Built"]),
             native = length(list.files(file.path(lib, "libs"), pattern = "[.]so$")) > 0L)
}))
stopifnot(identical(packages$requested, metadata$version))
write.csv(metadata, "/results/metadata.csv", row.names = FALSE)
print(metadata[packages$acquisition != "binary", ], row.names = FALSE)
print(sessionInfo())
