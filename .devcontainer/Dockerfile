FROM bioconductor/bioconductor_docker:RELEASE_3_24@sha256:4d674c1916aecfe940d95a8135fa67f2529aa431364fb3b7ff2d23a52a8ed363

LABEL io.github.miguelrodo.r-packages="1"
COPY renv-fixture/renv.lock /usr/local/share/restore-smoke/renv.lock
RUN --mount=type=bind,source=bootstrap.R,target=/bootstrap.R --mount=type=tmpfs,target=/tmp \
    Rscript --vanilla /bootstrap.R && chmod -R a+rX /renv/cache

# Release assets are opt-in.
ARG RENVVV_PROVIDER_PROFILE=satvi
ARG RENVVV_PROVIDER_URLS=
ARG RENVVV_RELEASE_CATALOGUE=
ARG RENVVV_PREWARM_RELAXED=true
ENV RENVVV_TOOL_DIR=/opt/renvvv/engines \
    RENVVV_PROVIDER_PROFILE=${RENVVV_PROVIDER_PROFILE} \
    RENVVV_PROVIDER_URLS=${RENVVV_PROVIDER_URLS} \
    RENVVV_PROVIDER_SATVI_URLS=https://satvilab.r-universe.dev
RUN --mount=type=bind,target=/inputs --mount=type=tmpfs,target=/tmp \
    set -eu; \
    export R_LIBS_USER=/tmp/tools RENV_PATHS_ROOT=/tmp/renv; \
    mkdir -p "$R_LIBS_USER"; \
    install -d -m 0755 /opt/renvvv "$RENVVV_TOOL_DIR"; \
    Rscript --vanilla /inputs/runtime-tools.R; \
    chmod -R a+rX,go-w "$RENVVV_TOOL_DIR"; \
    set -- /inputs/locks/*/renv.lock; \
    if [ "$RENVVV_PROVIDER_PROFILE" != none ] && \
       { [ -n "$RENVVV_RELEASE_CATALOGUE" ] || [ -f "$1" ]; }; then \
      mkdir -p /renv/cache; \
      Rscript --vanilla /inputs/prewarm.R; \
      chmod -R a+rX /renv/cache; \
    fi
