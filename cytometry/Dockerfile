ARG BASE
FROM ${BASE}
WORKDIR /opt/cytometry
ENV R_LIBS_USER=/opt/cytometry/library RENV_CONFIG_AUTOLOADER_ENABLED=FALSE CYTOMETRY_FIXTURE=/fixture
COPY library library
COPY renv.lock packages.csv validate.R ./
CMD ["R"]
