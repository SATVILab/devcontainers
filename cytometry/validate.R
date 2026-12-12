# Public CytoTrol control, FlowJo 9.5.2 T-cell group, sampleID 19.
# See fixture.md for the two upstream count references and tolerance.
fixture <- normalizePath(Sys.getenv("CYTOMETRY_FIXTURE", "fixture"), mustWork = TRUE)
hashes <- c(
  "manual.xml" = "b8533d6aedebb4c6f3f451810dd26c3645077128745c62871b28515bc2d12ef1",
  "CytoTrol_CytoTrol_1.fcs" = "08aeeb17ae4ae399492ffbd77bc9090934bd977cc517c8c10d7d2deb83e03fbe"
)
files <- file.path(fixture, names(hashes))
sums <- system2("sha256sum", shQuote(files), stdout = TRUE)
stopifnot(identical(substr(sums, 1L, 64L), unname(hashes)))

cd3 <- "/not debris/singlets/CD3+"
subsets <- c("38- DR+", "38+ DR+", "38+ DR-", "38- DR-",
             "CCR7- 45RA+", "CCR7+ 45RA+", "CCR7+ 45RA-", "CCR7- 45RA-")
paths <- c("root", "/not debris", "/not debris/singlets", cd3,
           paste0(cd3, "/CD4"), paste0(cd3, "/CD4/", subsets),
           paste0(cd3, "/CD8"), paste0(cd3, "/CD8/", subsets),
           paste0(cd3, c("/DNT", "/DPT")))
expected <- setNames(c(
  119531, 91720, 87033, 54737,
  34083, 1124, 1030, 14686, 17240, 733, 12109, 14762, 6476,
  14530, 1307, 1323, 4435, 7468, 3918, 6787, 1561, 2267,
  1342, 807
), paths)

raw <- flowCore::read.FCS(files[2], transformation = FALSE, truncate_max_range = FALSE)
stopifnot(nrow(raw) == expected[["root"]], ncol(raw) == 12L)
ws <- CytoML::open_flowjo_xml(files[1])
gs <- CytoML::flowjo_to_gatingset(ws, name = 4, path = fixture, execute = TRUE,
                                  subset = "CytoTrol_CytoTrol_1.fcs", additional.keys = NULL)
stopifnot(length(gs) == 1L)
gh <- gs[[1]]
nodes <- flowWorkspace::gh_get_pop_paths(gh, path = "full")
stopifnot(length(nodes) == length(paths), setequal(nodes, paths))
# Recompute counts from event membership, independent of the stored XML counts.
members <- list(root = rep(TRUE, nrow(raw)))
for (path in paths[-1]) {
  mask <- flowWorkspace::gh_pop_get_indices(gh, path)
  parent <- if (dirname(path) == "/") "root" else dirname(path)
  stopifnot(is.logical(mask), length(mask) == nrow(raw), !anyNA(mask),
            !any(mask & !members[[parent]]))
  members[[path]] <- mask
}
actual <- vapply(members, sum, numeric(1))
parent <- dirname(paths)
parent[paths == "root" | parent == "/"] <- "root"
delta <- abs(actual / actual[parent] - expected / expected[parent])
print(data.frame(gate = paths, flowjo = expected, computed = actual,
                 absolute_frequency_error = delta), row.names = FALSE)
stopifnot(actual[["/not debris"]] == expected[["/not debris"]], all(delta <= 0.003))
cat(sprintf("PASS: %d events, %d gates, max absolute parent-frequency error %.7f\n",
            nrow(raw), length(paths) - 1L, max(delta)))
