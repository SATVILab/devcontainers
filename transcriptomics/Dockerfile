ARG BASE
FROM ${BASE}
LABEL org.opencontainers.image.source="https://github.com/SATVILab/devcontainers"
ARG SERIES
ENV TRANSCRIPTOMICS_SERIES=${SERIES} OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
COPY install.R /opt/transcriptomics/install.R
RUN Rscript --vanilla /opt/transcriptomics/install.R
WORKDIR /work
CMD ["R"]
