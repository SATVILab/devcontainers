# Verify the transported library in the saved image, independent of the builder.
pins <- read.csv("packages.csv", colClasses = "character")
for (i in seq_len(nrow(pins))) {
  pkg <- pins$package[i]
  loadNamespace(pkg)
  location <- find.package(pkg)
  stopifnot(identical(location, file.path("/opt/cytometry/library", pkg)),
            read.dcf(file.path(location, "DESCRIPTION"), "Version")[1, 1] == pins$requested[i])
}
cat(nrow(pins), "pinned package versions present in the image library.\n")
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
# Also compare to flowWorkspace's archived R results. Their exact R and
# package builds aren't recorded. Keep signed deviations from both references.
legacy <- c(119531, 91720, 87022, 54488,
            34034, 1123, 1045, 14682, 17184, 740, 12119, 14742, 6433,
            14570, 1309, 1338, 4450, 7473, 3923, 6802, 1570, 2275,
            1294, 819)
packages <- c("flowCore", "flowWorkspace", "cytolib", "CytoML")
runtime <- paste(c(R.version.string, R.version$platform, Sys.getenv("BIOCONDUCTOR_VERSION"),
                   vapply(packages, function(p) paste(p, packageVersion(p)), "")),
                 collapse = " | ")
cat(runtime, "\n")
result <- data.frame(gate = paths, flowjo = expected, historical_R = legacy, computed = actual,
                     delta_flowjo = actual - expected, delta_historical_R = actual - legacy,
                     absolute_frequency_error = delta,
                     flowjo_match = ifelse(actual == expected, "exact",
                                            ifelse(delta <= 0.003, "within tolerance", "FAIL")))
print(result, row.names = FALSE)
stopifnot(all(delta <= 0.003))

# These two scatter gates do not use fluorescence transforms. Check their
# actual vertices and recompute every membership independently from raw events.
debris <- cbind("FSC-A" = c(63488, 63488, 5120, 5120),
                "SSC-A" = c(3072, 255999.9942779541, 255999.9942779541, 3072))
singlets <- cbind("FSC-A" = c(54272, 59392, 259071.9938278198, 255999.9942779541, 62464),
                  "FSC-H" = c(43008, 70656, 234495.997428894, 169983.9973449707, 34816))
check_polygon <- function(path, vertices) {
  gate <- flowWorkspace::gh_pop_get_gate(gh, path)
  stopifnot(inherits(gate, "polygonGate"))
  observed <- gate@boundaries
  print(observed)
  stopifnot(identical(dim(observed), dim(vertices)),
            identical(colnames(observed), colnames(vertices)),
            max(abs(observed - vertices)) <= 0.02)
}
check_polygon(paths[2], debris)
check_polygon(paths[3], singlets)
events <- Biobase::exprs(raw)
x <- events[, "FSC-A"]
y <- events[, "FSC-H"]
clean <- !(x >= 5120 & x <= 63488 & events[, "SSC-A"] >= 3072 &
           events[, "SSC-A"] <= debris[2, 2])
inside <- rep(FALSE, length(x))
j <- nrow(singlets)
for (i in seq_len(nrow(singlets))) {
  a <- singlets[i, 1]
  b <- singlets[i, 2]
  c2 <- singlets[j, 1]
  d <- singlets[j, 2]
  inside <- xor(inside, (b > y) != (d > y) & x < a + (c2 - a) * (y - b) / (d - b))
  j <- i
}
stopifnot(sum(clean) == 91720, sum(clean & inside) == 87022,
          all(clean == members[[paths[2]]]), all((clean & inside) == members[[paths[3]]]))
cat("Exact scatter masks and coordinates checked for not debris and singlets.\n")

reference <- Sys.getenv("CYTOMETRY_REFERENCE")
if (nzchar(reference)) {
  previous <- read.csv(reference, stringsAsFactors = FALSE)
  stopifnot(identical(previous$gate, paths), identical(unique(previous$runtime), runtime),
            identical(as.numeric(previous$computed), unname(actual)))
  cat("All counts exactly match the same-environment reference.\n")
}
report <- Sys.getenv("CYTOMETRY_REPORT")
if (nzchar(report)) write.csv(cbind(result, runtime = runtime), report, row.names = FALSE)
cat(sprintf("PASS: %d events, %d gates, max absolute parent-frequency error %.7f\n",
            nrow(raw), length(paths) - 1L, max(delta)))
