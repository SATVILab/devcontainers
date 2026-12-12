FROM bioconductor/bioconductor_docker:RELEASE_3_24@sha256:4d674c1916aecfe940d95a8135fa67f2529aa431364fb3b7ff2d23a52a8ed363

RUN Rscript --vanilla -e 'stopifnot(getRversion() == "4.6.2")'
COPY renv-fixture/renv.lock /usr/local/share/renv-cache/lockfiles/restore-smoke/renv.lock
