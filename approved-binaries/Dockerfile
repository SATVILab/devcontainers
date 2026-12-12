# No fixture source, catalogue or test overrides are copied to the final stage.
FROM docker.io/rocker/r-ver:4.5.3@sha256:f5a72ffeea7ed592b2a5990f87101beef8ef3cae0e4ff7327088e80368f0aef9 AS tooling
ENV R_LIBS_USER=/opt/tools
RUN --mount=type=bind,source=install-tools.R,target=/install-tools.R \
    mkdir -p /opt/tools && Rscript --vanilla /install-tools.R

FROM tooling AS cold
ARG RENVVV_PREWARM_RELAXED=true
ENV RENVVV_PROVIDER_PROFILE=auto \
    RENVVV_RELEASE_CATALOGUE=/inputs/releases.json \
    RENV_PATHS_ROOT=/tmp/renv
RUN --network=none --mount=type=bind,target=/inputs \
    mkdir -p /renv/cache && sh /inputs/no-build.sh /inputs/cold.R && chmod -R a+rX /renv/cache

FROM tooling AS baked
COPY --from=cold /renv/cache /renv/cache
ENV RENV_PATHS_CACHE=/tmp/cache:/renv/cache \
    RENV_PATHS_ROOT=/tmp/renv \
    RENVVV_PROVIDER_PROFILE=none
