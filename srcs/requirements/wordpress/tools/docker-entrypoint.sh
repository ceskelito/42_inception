#!/usr/bin/env bash
set -eu

: "${WORDPRESS_DB_PASS_FILE:=/run/secrets/wp_db_password}"
if [ -r "$WORDPRESS_DB_PASS_FILE" ]; then
    WORDPRESS_DB_PASS="$(< "$WORDPRESS_DB_PASS_FILE")"
fi
: "${WP_ADMIN_PASS_FILE:=/run/secrets/wp_admin_password}"
if [ -r "$WP_ADMIN_PASS_FILE" ]; then
    ADMIN_PASS="$(< "$WP_ADMIN_PASS_FILE")"
fi
: "${WORDPRESS_DB_PASS:?missing password}"
: "${ADMIN_PASS:?missing admin password}"
: "${WORDPRESS_DB_USER:?missing user}"
: "${WORDPRESS_DB_NAME:?missing database}"

HOST=${WORDPRESS_DB_HOST:-mariadb}
PORT=${WORDPRESS_DB_PORT:-3306}
TIMEOUT=${TIMEOUT:-15}

start_ts=$(date +%s)
while :; do
    if (echo > "/dev/tcp/$HOST/$PORT") >/dev/null 2>&1; then
        echo "$HOST:$PORT available after $(( $(date +%s) - start_ts ))s" >&2
        break
    fi
    if (( TIMEOUT > 0 && $(date +%s) - start_ts >= TIMEOUT )); then
        echo "timeout waiting for $HOST:$PORT" >&2
        exit 1
    fi
    sleep 1
done


if ! wp core is-installed --allow-root > /dev/null 2>&1; then
	wp core install --allow-root \
	--url="https://$DOMAIN_NAME" \
	--title="$WP_TITLE" \
	--admin_user="$WP_ADMIN" \
	--admin_password="$ADMIN_PASS" \
	--admin_email="$WP_ADMIN_EMAIL"
	echo "Success! Core install completed"
fi

if ! wp user get "$WP_USER" --allow-root > /dev/null 2>&1; then
	wp user create --allow-root "$WP_USER" "$WP_USER_EMAIL" --user_pass="$USER_PASS" --role=author
	echo "Success! User $WP_USER created"
fi

exec "$@"
