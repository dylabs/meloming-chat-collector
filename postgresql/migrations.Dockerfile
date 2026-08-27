ARG OPERAND_IMAGE
FROM ${OPERAND_IMAGE}

COPY --chown=26:26 shared/migrations/ /migrations/
COPY --chown=26:26 --chmod=0755 postgresql/run-migrations.sh /usr/local/bin/run-migrations

USER 26
ENTRYPOINT ["/usr/local/bin/run-migrations"]
