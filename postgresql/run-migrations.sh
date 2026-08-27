#!/bin/sh
set -eu

: "${DATABASE_URL:?DATABASE_URL is required}"

MIGRATIONS_DIR=${MIGRATIONS_DIR:-/migrations}
LEDGER_TABLE=chat_schema_migrations
LOCK_NAME=meloming-chat-collector-schema

export LC_ALL=C

psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 <<SQL
CREATE TABLE IF NOT EXISTS public.${LEDGER_TABLE} (
    version     TEXT PRIMARY KEY,
    checksum    TEXT NOT NULL,
    applied_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
SQL

found=false
for migration in "${MIGRATIONS_DIR}"/*.sql; do
    if [ ! -f "${migration}" ]; then
        continue
    fi
    found=true

    version=$(basename "${migration}")
    checksum=$(sha256sum "${migration}" | awk '{print $1}')
    wrapper=$(mktemp)
    trap 'rm -f "${wrapper}"' EXIT HUP INT TERM

    {
        printf '%s\n' '\set ON_ERROR_STOP on'
        printf '%s\n' 'BEGIN;'
        printf "SELECT pg_advisory_xact_lock(hashtextextended(current_database() || ':%s', 0));\n" "${LOCK_NAME}"
        printf "SELECT COALESCE((SELECT checksum = :'migration_checksum' FROM public.%s WHERE version = :'migration_version'), true) AS checksum_valid, EXISTS(SELECT 1 FROM public.%s WHERE version = :'migration_version') AS migration_applied \\gset\n" "${LEDGER_TABLE}" "${LEDGER_TABLE}"
        printf '%s\n' '\if :checksum_valid'
        printf '%s\n' '\else'
        printf '%s\n' '\echo Migration checksum mismatch; refusing to continue'
        printf '%s\n' '\quit 3'
        printf '%s\n' '\endif'
        printf '%s\n' '\if :migration_applied'
        printf '%s\n' '\echo Migration already applied with matching checksum'
        printf '%s\n' '\else'
        printf '\\ir %s\n' "${migration}"
        printf "INSERT INTO public.%s (version, checksum) VALUES (:'migration_version', :'migration_checksum');\n" "${LEDGER_TABLE}"
        printf '%s\n' '\endif'
        printf '%s\n' 'COMMIT;'
    } > "${wrapper}"

    echo "Applying ${version}"
    psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 \
        -v migration_version="${version}" \
        -v migration_checksum="${checksum}" \
        -f "${wrapper}"

    rm -f "${wrapper}"
    trap - EXIT HUP INT TERM
done

if [ "${found}" != true ]; then
    echo "No SQL migrations found in ${MIGRATIONS_DIR}" >&2
    exit 2
fi
