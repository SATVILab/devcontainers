ARG BASE_IMAGE=rocker/r-ver:4.6.2
FROM ${BASE_IMAGE} AS general
LABEL org.opencontainers.image.source="https://github.com/SATVILab/devcontainers"
CMD ["R"]

FROM general AS satvi
ENV RENVVV_PROVIDER_PROFILE=satvi \
    RENVVV_PROVIDER_SATVI_URLS=https://satvilab.r-universe.dev

FROM general AS default
