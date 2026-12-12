ARG BASE=bioconductor/bioconductor_docker:RELEASE_3_16@sha256:97f41989b513f63605df6ee5913712288fb6722e6327faf5fb93fde2ff62ae76
FROM ${BASE}
WORKDIR /opt/cytometry
ENV OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1
ENV R_LIBS_USER=/opt/cytometry/library RENV_CONFIG_AUTOLOADER_ENABLED=FALSE CYTOMETRY_FIXTURE=/fixture
COPY library library
COPY renv.lock packages.csv validate.R reference.R ./
CMD ["R"]
