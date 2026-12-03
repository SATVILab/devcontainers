ARG BASE_IMAGE=rocker/r-ver:4.6.2
FROM ${BASE_IMAGE}
ARG BIOCONDUCTOR
LABEL org.opencontainers.image.source="https://github.com/SATVILab/devcontainers"
RUN if [ -n "$BIOCONDUCTOR" ]; then \
      Rscript --vanilla -e 'version <- Sys.getenv("BIOCONDUCTOR"); options(repos = c(CRAN = "https://cloud.r-project.org")); install.packages("BiocManager"); install.packages("BiocVersion", repos = paste0("https://bioconductor.org/packages/", version, "/bioc")); stopifnot(as.character(BiocManager::version()) == version)'; \
    fi
