#!/usr/bin/env bash

set -euo pipefail
umask 077   # created files are born without group/other permissions

# Obtain absolute path of working directory
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

ENV_FILE="${SCRIPT_DIR}/srcs/.env"
CERTS_DIR="${SCRIPT_DIR}/secrets"

die() { echo "error: $*" >&2; exit 1; }

[[ -f "$ENV_FILE" ]] || die ".env file not found: $ENV_FILE"

source "$ENV_FILE"

# Variable fallbacks and validation
: "${NGINX_WP_DOMAIN_NAME:=${INCEPTION_USER}.42.fr}"
: "${NGINX_WP_DOMAIN_NAME:?NGINX_WP_DOMAIN_NAME not defined in $ENV_FILE}"
: "${INCEPTION_USER:?INCEPTION_USER not defined in $ENV_FILE}"

[[ "$NGINX_WP_DOMAIN_NAME" =~ ^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?$ ]] \
    || die "invalid NGINX_WP_DOMAIN_NAME: '$NGINX_WP_DOMAIN_NAME'"

CERT_USER="${INCEPTION_USER}"
CERT_USER="${CERT_USER//[^A-Za-z0-9._-]/_}"   # no characters that break -subj

make_certs()
{
    local domain="$NGINX_WP_DOMAIN_NAME"
    local key="${CERTS_DIR}/tls_key"
    local crt="${CERTS_DIR}/tls_crt"

    if [[ -f "$key" && -f "$crt" && "${FORCE:-0}" != "1" ]]; then
        echo "certificates already present in $CERTS_DIR (use FORCE=1 to regenerate)"
        return 0
    fi

    mkdir -p "$CERTS_DIR"

    openssl req -x509 -newkey rsa:2048 -nodes -days 365 \
        -keyout "$key" \
        -out "$crt" \
        -addext "subjectAltName=DNS:${domain},DNS:www.${domain}" \
        -addext "basicConstraints=critical,CA:FALSE" \
        -addext "extendedKeyUsage=serverAuth" \
        -subj "/C=IT/ST=Rome/L=Rome/O=42Roma/OU=${CERT_USER}/CN=${domain}"

    chmod 600 "$key"
    chmod 644 "$crt"
    echo "generated: $crt, $key"
}

make_certs
