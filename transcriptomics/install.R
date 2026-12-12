options(timeout=180, Ncpus=2L,
        HTTPUserAgent=paste0("R/",getRversion()," ",getOption("HTTPUserAgent")))
series <- Sys.getenv("TRANSCRIPTOMICS_SERIES")
stopifnot(series %in% c("historical","current"))
older <- series=="historical"
if (older) stopifnot(getRversion()=="4.3.3")
mirror <- "https://packagemanager.posit.co/cran/__linux__/"
os <- if (older) "jammy/" else "resolute/"
cran <- function(day) paste0(mirror,os,day)
snapshot <- cran(if (older) "2025-06-09" else "2026-12-11")
bioc <- if (older) "3.18" else "3.24"
base <- paste0("https://bioconductor.org/packages/",bioc,"/")
repos <- c(CRAN=snapshot,
  binary=if (older) paste0(base,"container-binaries/bioconductor_docker") else
    "https://bioc-release.r-universe.dev/bin/linux/resolute-x86_64/4.6/",
  BioCsoft=paste0(base,"bioc"),BioCann=paste0(base,"data/annotation"))
if (!older) repos <- c(repos,maintainer="https://bgreenwell.r-universe.dev")
packages <- scan(text="Boruta crayon fastshap plyr pROC sva caret class DALEX DALEXtra DESeq2
  doParallel dplyr e1071 edgeR effsize iml isotone leaps limma ModelMetrics randomForest
  reticulate rsample SHAPforxgboost shapviz stringr tibble tidyr vip yardstick xgboost
  ggpubr ggplot2 digest",what="",quiet=TRUE)
install_missing <- function(pkgs,repos) {
  index <- available.packages(repos=repos)
  if (!older) {
    # Keep the snapshot versions, preferring matching precompiled builds.
    bins <- available.packages(repos="https://cran.r-universe.dev/bin/linux/resolute-x86_64/4.6/")
    same <- intersect(rownames(index),rownames(bins))
    same <- same[index[same,"Version"]==bins[same,"Version"] &
                   startsWith(index[same,"Repository"],mirror)]
    common <- intersect(colnames(index),colnames(bins))
    index[same,common] <- bins[same,common,drop=FALSE]
    message("Matching binaries: ",length(same))
  }
  for (attempt in 1:3) {
    need <- setdiff(pkgs,rownames(installed.packages()))
    if (!length(need)) return(invisible(NULL))
    message("Installing ",paste(need,collapse=" "))
    install.packages(need,repos=repos,available=index)
  }
  missing <- setdiff(pkgs,rownames(installed.packages()))
  if(length(missing)) stop("Still missing ",paste(missing,collapse=" "))
}
install_missing(packages,repos)
# Keep the build orchestrator and its renv dependency outside the historical snapshot.
install_missing(c("renv","projr"),c(CRAN=cran("2026-12-11"),SATVI="https://satvilab.r-universe.dev"))
expected <- if(older) c(vip="0.4.1",yardstick="1.3.2",xgboost="1.7.11.1",fastshap="0.1.1") else
  c(vip="0.5.0",yardstick="1.5.0",xgboost="3.2.1.1",fastshap="0.3.0")
for (p in names(expected)) stopifnot(packageVersion(p)==expected[[p]])
stopifnot(packageVersion("projr") >= "0.23.3")
write.csv(installed.packages()[,c("Package","Version","Built")],
          "/opt/transcriptomics/packages.csv",row.names=FALSE)
