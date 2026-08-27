ARG BASE_IMAGE=ghcr.io/cloudnative-pg/postgresql:17-standard-trixie@sha256:29393186b17106750e47872fece38307892af0973a09593237f8098d2d86fdd3
FROM ${BASE_IMAGE}

ARG PG_PARTMAN_PACKAGE_VERSION=5.4.3-1.pgdg13+1

USER root
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
      "postgresql-17-partman=${PG_PARTMAN_PACKAGE_VERSION}" \
    && apt-get purge -y --auto-remove -o APT::AutoRemove::RecommendsImportant=false \
    && rm -rf /var/lib/apt/lists/* /var/cache/* /var/log/*

# CloudNativePG's instance manager requires the postgres user from the operand
# image. Do not add an ENTRYPOINT or CMD; the operator supplies both.
USER 26
